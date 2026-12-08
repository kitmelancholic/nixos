## MODIFIED Requirements

### Requirement: An irreversible step needs a confirmation
Before a transaction with an irreversible step runs (`foundry import`, the ZIP import inside `foundry add` and `foundry upgrade`, `firmware update`), it SHALL ask `? <what> is irreversible. Go on? [y/N]` on a TTY, or need `--yes` without one. Any answer but `y` or `yes` SHALL exit 4 before any step. Planning a ZIP import without a TTY and without `--yes`, also under `--dry`, SHALL warn `the import is irreversible: without a TTY it needs --yes`.

#### Scenario: No TTY and no --yes
- **WHEN** an agent runs `dangonix foundry import <zip>` without a TTY and without `--yes`
- **THEN** it exits 4 with `foundry import: importing <file> is irreversible: without a TTY it needs --yes` and the store is unchanged

#### Scenario: The user says no
- **WHEN** the user answers anything but `y` or `yes`
- **THEN** the command exits 4 with `<command>: cancelled` and no step has run

