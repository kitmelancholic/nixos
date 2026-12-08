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
A command SHALL print one result on stdout: text, or with `--json` one JSON envelope `{command, ok, exit, data, warnings}`; a command whose effect is not `read` SHALL add `steps`, `failedStep`, `recovered` and `reversible`. Progress and logs SHALL go to stderr, and every warning SHALL be both in `warnings` and on stderr as `! warning: <text>`; an error SHALL be on stderr as `✗ <message>`. On failure `data` SHALL be `{error, manual}`.

#### Scenario: A read command with --json
- **WHEN** the user runs `dangonix --json version`
- **THEN** stdout is one envelope with `command` `version`, `ok` true, `exit` 0 and the version in `data`, without `steps`

#### Scenario: A failed mutation with --json
- **WHEN** a mutation fails at a step
- **THEN** the envelope has `ok` false, the exit code, `failedStep` naming the step and `data.error` with the message

#### Scenario: A warning on stderr
- **WHEN** `dangonix update` leaves held inputs out
- **THEN** stderr has `! warning: held, name them to update: <inputs>` and `warnings` has the same text without the prefix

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

### Requirement: Styling is decided per stream
Colors, bold and dim, OSC 8 links and the `DRY` badge's inverse SHALL be decided for stdout and stderr separately. A stream gets no escape sequence with `--json`, when `CLAUDECODE` or `DANGONIX_AGENT` is set, when it is not a TTY or when `TERM` is `dumb`; `CLICOLOR_FORCE` (set, not `0`) overrides only the last two. `NO_COLOR` (set, not empty) drops colors but keeps bold. Colors SHALL be the terminal's 16 ANSI colors only.

#### Scenario: A pipe
- **WHEN** the user runs `dangonix status | cat` without `CLICOLOR_FORCE`
- **THEN** stdout has no escape byte, and the icons and columns are as on a TTY

#### Scenario: An agent on a TTY
- **WHEN** `dangonix status` runs on a TTY with `CLAUDECODE=1`
- **THEN** neither stream has an escape byte, also with `CLICOLOR_FORCE=1`

#### Scenario: NO_COLOR
- **WHEN** `dangonix status` runs on a TTY with `NO_COLOR=1`
- **THEN** values are bold and no color sequence (30–37, 90–97) is written

#### Scenario: Forced colors in a pipe
- **WHEN** the user runs `CLICOLOR_FORCE=1 dangonix status | less -R`
- **THEN** stdout has the role colors, and stderr follows its own stream

### Requirement: Programs dangonix runs follow its stderr styling
When stderr gets no escape sequence, the programs whose output dangonix passes on (`nix`, `nvd`, `git`, `systemctl`, `journalctl`, `fwupdmgr`) SHALL be run so they write none either; when it is styled, `nvd` and `git diff` SHALL keep their colors.

#### Scenario: nvd for an agent
- **WHEN** an agent's `dangonix switch` reaches the `diff` step on a TTY
- **THEN** the nvd output on stderr has no escape byte

### Requirement: Output has fixed forms
A status row SHALL be a label, a value and a state; a running step SHALL be its verb right-aligned in 10 columns, then the detail; `--dry` text SHALL start with the `DRY` badge before `dangonix --dry: would`, each planned step numbered and in the step form; a finished mutation SHALL print `✓` with the command, then each step with `✓` (done) or `–` (skipped). Icons SHALL be plain Unicode from `✓ ! ✗ – ● ○ ↑ + − ?`.

#### Scenario: A step runs
- **WHEN** `dangonix theme beta` reaches the `activate-home` step
- **THEN** stderr has a line whose first 10 columns are `Activating` and whose detail names the home it activates

#### Scenario: A plan
- **WHEN** the user runs `dangonix --dry switch`
- **THEN** the first stdout line starts with `DRY` and has `dangonix --dry: would`, and each step line is its number, its verb in 10 columns and its detail

#### Scenario: The host is unchanged
- **WHEN** `dangonix switch` finishes with `activate-host` skipped
- **THEN** the result shows `– activate-host` and `✓` for the other steps

### Requirement: An error says what state the system is in
An error on stderr SHALL be the line `✗ <message>`, then a line saying the state of the system with the exit code: `nothing changed` for 2 and 4 and before a transaction's snapshot, `the system is as before` for a recovered failure, `the system is half-way` for 3; for 3 the next line SHALL be `recovery failed, finish by hand:` followed by the commands of `data.manual` numbered; then the log path when there is one, and `help: <command>` when a command fixes or explains it.

#### Scenario: A failed recovery
- **WHEN** `dangonix switch` fails at `activate-home` and re-activating the previous home fails
- **THEN** stderr has `✗ switch: …`, a line `the system is half-way · exit 3`, then a line `recovery failed, finish by hand:`, the commands numbered from 1, the log path and `help: dangonix history`

#### Scenario: Refused before any change
- **WHEN** a mutation starts while another run holds the lock
- **THEN** stderr has `✗ another dangonix run holds <lock>` and `nothing changed · exit 4`

### Requirement: An evaluation error points at its source
When a `nix eval` or `nix build` that dangonix runs fails with an error that has a source position, the error SHALL show nix's last error message, the position as `<file>:<line>:<column>` relative to the checkout when the file is in it, the source line with `^^^` under the column, and `help: dangonix check --fast`.

#### Scenario: A typo in a module
- **WHEN** `dangonix --dry switch` cannot evaluate the host because `home/x.nix` line 42 sets a missing attribute
- **THEN** stderr has `✗ switch: cannot evaluate the host`, `nothing changed · exit 1`, nix's `error:` line, `home/x.nix:42:<column>`, line 42 with `^^^` under the column and `help: dangonix check --fast`

### Requirement: Output for agents and pipes has no escape byte
The `cli-plain` check SHALL run every row of the command table (mutations with `--dry`) against a fixture checkout in a pipe, with `--json`, and with `CLAUDECODE=1` on a TTY, and fail when any output has the byte `\e`; it SHALL also fail when the same commands with `CLICOLOR_FORCE=1` in a pipe write none, and when a row has no invocation in the check.

#### Scenario: A command writes a color for an agent
- **WHEN** a command prints a color code without going through the styling rules
- **THEN** `dangonix check` fails at `cli-plain`, naming the command and the mode

#### Scenario: A new row
- **WHEN** a row is added to the command table and the check has no invocation for it
- **THEN** `cli-plain` fails with `<id>: no invocation in cli-plain`
