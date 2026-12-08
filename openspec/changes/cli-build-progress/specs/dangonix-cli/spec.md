## MODIFIED Requirements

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
- **THEN** the result shows `– activate-host` and `✓` for the other steps, a home generation line and no host generation line

## ADDED Requirements

### Requirement: A finished mutation shows its generations and how to undo them
After the step lines, the result of a finished mutation SHALL have, for each side it activated whose generation changed (host, home), a line with the generation before and after, and the commands that put that side's previous generation back: the same commands recovery lists in `data.manual` for that side. The JSON envelope SHALL not change.

#### Scenario: A theme switch
- **WHEN** `dangonix theme beta` finishes and the home profile went from generation 41 to 42
- **THEN** one result line has `home`, `41` and `42`, and the result has the commands that set the home profile back to generation 41 and activate it

### Requirement: The result of a mutation has a left bar only with colors
When stdout is styled with colors, each line of a finished mutation's result SHALL start with a left bar `│`, with no right border and no fixed width. Otherwise (a pipe, an agent, `NO_COLOR`) the lines SHALL be the same without the bar.

#### Scenario: In a terminal
- **WHEN** `dangonix theme beta` finishes on a TTY
- **THEN** every result line starts with `│`

#### Scenario: For an agent
- **WHEN** an agent runs `dangonix theme beta` and it finishes
- **THEN** the result has the same lines with no `│` and no escape byte

### Requirement: A build shows its progress only on a terminal
When a step builds with nix and stderr is a TTY that gets styling (not `--json`, not an agent, `TERM` not `dumb`; `NO_COLOR` keeps it), dangonix SHALL show the build through nix-output-monitor, which the package brings; otherwise stderr SHALL get nix's own output. `CLICOLOR_FORCE` SHALL not turn the progress on. The `diff` step after the build SHALL show nvd's diff as before.

#### Scenario: A switch in a terminal
- **WHEN** the user runs `dangonix switch` on a TTY
- **THEN** the `build` step shows nix-output-monitor's progress, and the `diff` step after it shows nvd's diff

#### Scenario: An agent builds
- **WHEN** `dangonix switch` runs on a TTY with `CLAUDECODE=1`
- **THEN** nix-output-monitor does not run and stderr has no escape byte

### Requirement: A build with progress keeps the error form and the log
When a build shown with progress fails, the error SHALL have the evaluation error form when nix's error has a source position, and the transaction log SHALL have nix's error text and no progress display.

#### Scenario: A typo with progress
- **WHEN** `dangonix theme beta` runs on a TTY and the home build fails with an error at `home/x.nix` line 42
- **THEN** stderr has `home/x.nix:42:<column>`, the `^^^` line and `help: dangonix check --fast`, and the log has nix's `error:` line
