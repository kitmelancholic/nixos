# dangonix-cli Specification

## Purpose

`dangonix`, the one CLI of dangoNix: the command table it is generated from,
how it is called, the one result every command prints (text or a JSON
envelope) and its exit codes, `--dry` planning, the agent permissions taken
from the table, and the modes of `dangonix check`. Transactions are in
`dangonix-transactions`.

## Requirements

### Requirement: The command table defines every command
Every command SHALL be a row of `lib/dangonix/commands.nix` with a unique `id`, its command words `name`, an `effect` (`read`, `runtime`, `state` or `host`), an `agent` (`allow` or `ask`, by default `allow` for read rows and `ask` otherwise) and `reversible` (default true). `dangonix.sh` SHALL have a function `cmd_<id>` (dashes as underscores) for every row.

#### Scenario: A row without its function
- **WHEN** a row `foundry-share` is added and `dangonix.sh` has no `cmd_foundry_share`
- **THEN** the `commands` check fails with `foundry-share: dangonix.sh has no cmd_foundry_share`

#### Scenario: Duplicate or unknown values
- **WHEN** two rows share an id, or a row has an effect outside the four
- **THEN** evaluation fails with `dangonix: duplicate command ids` or `dangonix: <id>: unknown effect <effect>`

### Requirement: Help, completions and the command list come from the table
`dangonix help [<command>]`, `dangonix commands` and the fish completions SHALL be generated from the command table, so a row is the only place a command is described. `<command> ... --help` (or `-h`) SHALL show `help <command>`. `dangonix commands --json` SHALL list every row with its fields, as the API for agents and shells.

#### Scenario: Help for one command
- **WHEN** the user runs `dangonix foundry stop --help`
- **THEN** it prints the usage line, the summary and `effect runtime, agent ask` of the `foundry-stop` row

#### Scenario: Help for an unknown command
- **WHEN** the user runs `dangonix help frobnicate`
- **THEN** it exits 2 with `unknown command: frobnicate`

### Requirement: Global flags precede the command
The global flags `--json`, `--dry`, `--yes`, `--metered-ok` and `--flake <path>` SHALL come before the command words; a flag starting with `-` there that is not one of them SHALL be a usage error. `dangonix` without a command SHALL run `status`. The checkout SHALL be `--flake`, else `$DANGONIX_FLAKE`, else the dangoNix checkout around the working directory, else the configured `repo`.

#### Scenario: Flag after the command word
- **WHEN** the user runs `dangonix --frob status`
- **THEN** it exits 2 with `unknown global flag --frob (global flags go before the command)`

#### Scenario: Unknown command
- **WHEN** the user runs `dangonix frobnicate`
- **THEN** it exits 2 with `unknown command 'frobnicate'`

#### Scenario: No checkout
- **WHEN** a command needs the flake and the resolved path has no `flake.nix`
- **THEN** it exits 4 with `no dangoNix checkout at <path> (pass --flake <path>)`

### Requirement: Every command prints one result
A command SHALL print one result on stdout: text, or with `--json` one JSON envelope `{command, ok, exit, data, warnings}`; a command whose effect is not `read` SHALL add `steps`, `failedStep`, `recovered` and `reversible`. Progress and logs SHALL go to stderr, and every warning SHALL be both in `warnings` and on stderr as `dangonix: warning: <text>`. On failure `data` SHALL be `{error, manual}`.

#### Scenario: A read command with --json
- **WHEN** the user runs `dangonix --json version`
- **THEN** stdout is one envelope with `command` `version`, `ok` true, `exit` 0 and the version in `data`, without `steps`

#### Scenario: A failed mutation with --json
- **WHEN** a mutation fails at a step
- **THEN** the envelope has `ok` false, the exit code, `failedStep` naming the step and `data.error` with the message

### Requirement: Exit codes
Every command SHALL exit 0 on success, 1 when it failed (inside a transaction: after the state was restored), 2 on a usage error, 3 when a failed transaction could not be recovered, and 4 when it refused before changing anything. The envelope's `exit` SHALL equal the exit code and `ok` SHALL be true only for 0.

#### Scenario: Usage error
- **WHEN** a command gets arguments it does not take (e.g. `dangonix version extra`)
- **THEN** it exits 2 with `version takes no arguments (see: dangonix help version)`

#### Scenario: Refused before any change
- **WHEN** a mutation starts while another `dangonix` run holds the lock
- **THEN** it exits 4 and nothing has changed

### Requirement: Every mutating command plans under --dry
A command whose effect is not `read` SHALL first plan its steps; with `--dry` it SHALL print the plan (`dangonix --dry: would` and the numbered steps, or the envelope with every step `planned`), exit 0 and change nothing. Read commands SHALL ignore `--dry`. A step SHALL not run before the plan is made.

#### Scenario: Planning a switch
- **WHEN** the user runs `dangonix --dry switch`
- **THEN** it prints `dangonix --dry: would` and the steps, exits 0, and no file, profile or service has changed

#### Scenario: A mutation without planning
- **WHEN** a non-read row's `cmd_<id>`, and every `cmd_` function it calls, never calls `planned`
- **THEN** the `commands` check fails with `<id>: cmd_<id> does not implement --dry (it never calls planned)`

### Requirement: Agent permissions follow the table
A row SHALL be `agent = allow` only when its effect is `read`. The `dangonix` rules of `.claude/settings.json` SHALL be exactly allow `Bash(dangonix --dry *)`, `Bash(dangonix check)`, `Bash(dangonix check *)` and ask `Bash(dangonix <name>*)` for each `ask` row; the `dangonix` rules of `.codex/rules/dangonix.rules` SHALL be exactly allow `dangonix --dry`, allow `dangonix check` and a prompt rule for each `ask` row.

#### Scenario: A new mutating command without rules
- **WHEN** a row with effect `host` is added and neither rules file gets a rule for it
- **THEN** the `commands` check fails, naming `.claude/settings.json` and `.codex/rules/dangonix.rules` with the rules it found

#### Scenario: A mutation marked allow
- **WHEN** a row with effect `state` sets `agent = "allow"`
- **THEN** evaluation fails with `dangonix: <id>: only read commands may be agent = allow`

### Requirement: check has four modes
`dangonix check [--docs|--fast|--full|--vm]` (default `--full`) SHALL run the steps `docs` (`scripts/lint-docs`) and `shellcheck` (every bash script under `scripts/`), then: `--fast` evaluates every check and the host (`eval`, `host`); `--full` runs `nix flake check` (`flake`); `--vm` builds `dangonix-vm` (`vm`); `--docs` nothing more. A failed step SHALL print the last 40 log lines to stderr and exit 1 with `check: <step> failed`.

#### Scenario: Success
- **WHEN** every step of `dangonix check --fast` passes
- **THEN** it prints `check: ok (--fast)` and exits 0, passing on each theme contract warning as a `dangonix` warning

#### Scenario: Unknown mode
- **WHEN** the user runs `dangonix check --slow`
- **THEN** it exits 2 with `unknown mode --slow (see: dangonix help check)`

### Requirement: firmware refreshes its metadata at most daily, and again after a failure
`dangonix firmware` SHALL run `fwupdmgr refresh --force` when `--refresh` is given or the stamp `$XDG_STATE_HOME/dangonix/firmware-refresh` is missing or older than 24 hours. It SHALL touch the stamp and report `refreshed` true only when the refresh exits 0 or 2 (metadata already current). After any other exit it SHALL leave the stamp as it was, warn `fwupdmgr refresh failed`, report `refreshFailed` true, and still list devices and updates with exit 0.

#### Scenario: Refresh fails
- **WHEN** the stamp is older than 24 hours and `fwupdmgr refresh` exits 1
- **THEN** the stamp keeps its old time, the output says `metadata refresh failed (retried next run)`, `data.refreshFailed` is true, and the next `dangonix firmware` tries the refresh again

#### Scenario: Metadata already current
- **WHEN** the stamp is missing and `fwupdmgr refresh` exits 2
- **THEN** the stamp is touched and `data.refreshed` is true
