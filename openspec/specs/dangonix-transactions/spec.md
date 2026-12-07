# dangonix-transactions Specification

## Purpose

How `dangonix` changes the system: every `state` or `host` command runs its
plan as one transaction under a per-user lock, in its own scope, with a
snapshot it recovers from, steps in a fixed order and a journal line, and
what `theme`, `update` and the Foundry preflight guarantee. The envelope,
exit codes and `--dry` are in `dangonix-cli`.

## Requirements

### Requirement: State and host commands run as one locked transaction
A command whose effect is `state` or `host` SHALL run its planned steps in plan order as one transaction. Before the first step it SHALL refuse with exit 4 unless it runs as the configured user and takes the per-user lock (`$XDG_RUNTIME_DIR/dangonix.lock`, else `~/.local/state/dangonix/dangonix.lock`) without waiting. The lock SHALL be held until the journal line is written. `runtime` commands SHALL run their steps without the lock and the journal.

#### Scenario: A second mutation while one runs
- **WHEN** `dangonix theme beta` is building and the user runs `dangonix theme alpha` or `dangonix foundry remove main`
- **THEN** the second command exits 4 with `another dangonix run holds <lock>`, and the first one finishes with exit 0

#### Scenario: The wrong user
- **WHEN** a user other than the configured one runs `dangonix switch`
- **THEN** it exits 4 with `switch runs as <user>, not as <them>` before any step

### Requirement: A transaction outlives its caller
A transaction SHALL re-run itself in its own systemd user scope `dangonix-<pid>` before it asks anything or takes the lock, so stopping the terminal or user unit that started it does not stop it. It SHALL ignore SIGHUP and copy its stderr to `~/.local/state/dangonix/last.log`. Without a systemd user manager it SHALL run in the caller's cgroup with a warning.

#### Scenario: The calling unit is stopped
- **WHEN** `dangonix theme alpha` runs from a user unit and that unit is stopped while the transaction runs
- **THEN** the transaction finishes in its scope, writes a successful journal line and activates the new home, and the scope is gone afterwards

#### Scenario: No user manager
- **WHEN** `systemd-run --user --scope` is not available
- **THEN** the transaction runs anyway with the warning `no systemd user manager: the transaction runs in the caller's cgroup`

### Requirement: A failed transaction is recovered from its snapshot
The `snapshot` step SHALL keep `state.json`, `flake.lock` and the current host and home generations. When a later step fails, `state.json` and `flake.lock` SHALL be put back byte for byte and a host or home activation the transaction started SHALL be undone by activating the generation it replaced; then it SHALL exit 1 with `recovered` true. A failure without a snapshot (before it, or in a transaction without one) SHALL leave `recovered` null.

#### Scenario: A failing host activation
- **WHEN** `dangonix foundry remove main` fails at `activate-host`
- **THEN** it exits 1 with `failedStep` `activate-host` and `recovered` true, and the running system, the system profile, home, `state.json` and `flake.lock` are as before

#### Scenario: A failing home activation takes the host back too
- **WHEN** `dangonix switch` activates a changed host and then fails at `activate-home`
- **THEN** it exits 1 with `recovered` true, the previous host is active again and no file of the new home generation is left

#### Scenario: An unexpected exit
- **WHEN** the command exits after the snapshot without going through its failure path
- **THEN** `state.json` and `flake.lock` are still put back byte for byte; generations are not re-activated and no journal line is written

### Requirement: A failed recovery exits 3 with the commands to finish by hand
When recovery cannot finish (a file cannot be put back, a re-activation fails, or the first home activation fails with no earlier generation), the command SHALL exit 3 with `recovered` false, list the remaining commands in `data.manual` and in the message after `recovery failed, finish by hand:`, and keep the snapshot files that a `cp` in that list needs.

#### Scenario: First home activation fails
- **WHEN** `dangonix switch` fails at `activate-home` on a machine without a home generation
- **THEN** it exits 3, the new profile generation is removed, and `data.manual` has `there was no home generation to go back to: fix the error, then dangonix switch --home`

### Requirement: Transaction steps run in a fixed order
A transaction SHALL order the steps it has as `snapshot`, `import` and `gc-root` (a Foundry ZIP), `preflight`, `state` (one atomic edit of `state.json`), `build` (every side it touches in one `nix build`), `diff` (never fails), `activate-host`, `activate-home`. A build failure SHALL activate nothing. `activate-host` SHALL be `skipped` when the built host is the running one; otherwise it SHALL set the system profile and run `switch-to-configuration switch`.

#### Scenario: Host before home
- **WHEN** `dangonix switch` runs with a changed host
- **THEN** `activate-host` comes before `activate-home` in `steps`, and the new host is active

#### Scenario: Unchanged host
- **WHEN** `dangonix switch` builds the host that `/run/current-system` already is
- **THEN** the `activate-host` step has status `skipped` and the system profile gets no new generation

#### Scenario: Build failure
- **WHEN** the `build` step fails
- **THEN** no profile is set, nothing is activated, `state.json` is put back and the command exits 1 with `failedStep` `build`

### Requirement: Every transaction writes one journal line
A transaction that took the lock SHALL append one JSON line to `~/.local/state/dangonix/journal.jsonl`, on success and on failure: `time`, `command`, `args`, `ok`, `exit`, `failedStep`, `recovered`, `flake`, and `host` and `home` each with `before`, `after` and `generation`. `dangonix history` SHALL read it. On success it SHALL then print on stderr the `git diff --stat` of `state.json` and `flake.lock` and the diff of `state.json`.

#### Scenario: A recovered failure is journaled
- **WHEN** a transaction fails at `activate-host` and is recovered
- **THEN** the last journal line has `ok` false, `failedStep` `activate-host` and `recovered` true

#### Scenario: The journal cannot be written
- **WHEN** every step succeeds but the journal line cannot be appended
- **THEN** the transaction fails at step `journal` with `<command>: cannot write the journal <path>` and is recovered

### Requirement: An irreversible step needs a confirmation
Before a transaction with an irreversible step runs (`foundry import`, the ZIP import inside `foundry add` and `foundry upgrade`, `firmware update`), it SHALL ask `dangonix: <what> is irreversible. Go on? [y/N]` on a TTY, or need `--yes` without one. Any answer but `y` or `yes` SHALL exit 4 before any step. Planning a ZIP import without a TTY and without `--yes`, also under `--dry`, SHALL warn `the import is irreversible: without a TTY it needs --yes`.

#### Scenario: No TTY and no --yes
- **WHEN** an agent runs `dangonix foundry import <zip>` without a TTY and without `--yes`
- **THEN** it exits 4 with `foundry import: importing <file> is irreversible: without a TTY it needs --yes` and the store is unchanged

#### Scenario: The user says no
- **WHEN** the user answers anything but `y` or `yes`
- **THEN** the command exits 4 with `<command>: cancelled` and no step has run

### Requirement: theme touches only home
`dangonix theme <id>` SHALL take an id from the theme registry, plan `snapshot`, `state` (`.theme` in `state.json`), `build` of the theme's home only, `diff` and `activate-home`, and SHALL neither build nor activate the host nor run the Foundry preflight, so a missing release ZIP never blocks a theme switch.

#### Scenario: Switching themes
- **WHEN** the user runs `dangonix theme beta`
- **THEN** `state.json` has theme `beta`, home is the `beta` generation, `/run/current-system` is unchanged and `steps` has no `preflight`, `activate-host` or host build

#### Scenario: Unknown theme
- **WHEN** the user runs `dangonix theme frobnicate`
- **THEN** it exits 2 with `unknown theme 'frobnicate' (themes: <ids>)`

### Requirement: update checks and never switches
`dangonix update` SHALL update the flake inputs (the named ones; otherwise every input but the held ones and those given as `-<input>`), list the packages the check would build locally (asking Y/n on a TTY), then run `dangonix check`. It SHALL never build for activation or activate anything. When the check or any later step fails, `flake.lock` SHALL be put back byte for byte.

#### Scenario: The check fails
- **WHEN** `dangonix update` updates `flake.lock` and the check step fails
- **THEN** it exits 1 with `failedStep` `check`, `flake.lock` is byte for byte as before and no profile changed

#### Scenario: Declining local builds
- **WHEN** on a TTY the user answers `n` to `build them here? [Y/n]`
- **THEN** it exits 1 with `update: cancelled before the check; leave an input out with: dangonix update -<input>` and `flake.lock` is put back

### Requirement: The Foundry preflight runs wherever the host is built
Every transaction that builds the host (`switch` without `--home`, `update`, `foundry add|upgrade|remove`) SHALL run the step `preflight` before `state`: for every Foundry instance in `state.json`, as the transaction leaves it, the version SHALL be in nix-foundryvtt's version table and its release ZIP in the store. Otherwise the step SHALL fail, naming the instance and the command that fixes it.

#### Scenario: The ZIP is missing
- **WHEN** `state.json` has instance `main` at a version whose ZIP is not in the store, and the user runs `dangonix switch`
- **THEN** it fails at `preflight` with `switch: foundry main: the release ZIP of <version> is not in the store: dangonix foundry import <file>`, before anything is built

#### Scenario: Unknown version
- **WHEN** an instance's version is not in the version table
- **THEN** `preflight` fails with `<command>: foundry <name>: version <version> is not in nix-foundryvtt's version table`
