# Spec Delta

## ADDED Requirements

### Requirement: Role commands reach Hyprland verbatim
The core binds SHALL pass a role command to `hl.dsp.exec_cmd` as a Lua string literal that evaluates to exactly the command, whatever quotes, backslashes, `$` or newlines it holds, so no role command can break `hyprland.lua`. A command without such characters SHALL keep the same action text it has now.

#### Scenario: Command with quotes and backslashes
- **WHEN** a role command is `notify-send "a \"b\"" 'c\d'`
- **THEN** the generated action, run by Lua with `hl.dsp.exec_cmd` stubbed, receives exactly that command, and the `lua-escaping` check passes

#### Scenario: Plain command
- **WHEN** a role command is `noctalia msg panel-toggle launcher`
- **THEN** the action is `hl.dsp.exec_cmd("noctalia msg panel-toggle launcher")` and the `binds-fixture` check passes with the fixtures unchanged
