## MODIFIED Requirements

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

## ADDED Requirements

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
