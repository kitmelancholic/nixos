# Spec Delta

## MODIFIED Requirements

### Requirement: Role commands are executable
The first word of every role command (`launcher`, `session`, `osd`, `screenshot`, `windowSwitcher`, `controlCenter`, `settings`) SHALL be an executable file in the theme's `home-path/bin`, or an absolute store path to an executable file that the command depends on through Nix string context (for example `${pkgs.foo}/bin/foo`).

#### Scenario: Command not installed
- **WHEN** a theme's launcher command starts with a program that is not in its home path
- **THEN** the `executables` check fails with `theme <id>: role command <word> is not in home-path/bin`

#### Scenario: Store path that is not an executable
- **WHEN** a role command starts with a store path that is not an executable file, or is written as a literal `/nix/store/…` string without a dependency
- **THEN** the `executables` check fails with `theme <id>: role command <word> is not an executable store path`
