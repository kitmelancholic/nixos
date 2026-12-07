# keybindings Specification

## Purpose

The Hyprland key bindings as data: the core list that calls the theme's
roles, the frozen per-theme fixture that keeps every existing bind in place,
and the rules that keep keys unique and described.

## Requirements

### Requirement: Core binds call the theme's roles
The core bind list SHALL bind role keys to the theme's role commands (for example SUPER+R to `launcher`, SUPER+Escape and SUPER+SHIFT+W to `session`, Print to `screenshot.region`) and SHALL leave out a bind whose role the theme leaves empty. A theme that sets `dangonix.hyprland.coreBinds = false` SHALL get none of the core binds and provide its own list.

#### Scenario: Optional role left empty
- **WHEN** a theme leaves `dangonix.roles.controlCenter` empty
- **THEN** its Hyprland config has no SUPER+S bind from the core list

#### Scenario: Theme with its own list
- **WHEN** a theme sets `dangonix.hyprland.coreBinds = false`
- **THEN** its binds are only the ones it declares, and the role-key part of the `bindings` check is skipped for it

#### Scenario: Theme binds the key of an empty optional role
- **WHEN** a theme with core binds leaves `dangonix.roles.windowSwitcher` empty and binds ALT+Tab itself (e.g. to `hl.dsp.window.cycle_next()`)
- **THEN** ALT+Tab is bound once, to the theme's action, and the `bindings` and `binds-fixture` checks pass

### Requirement: The bind fixture is frozen
For every registry theme, the resolved binds (key, action, flags, in order) SHALL equal `tests/binds/<id>.json`. Keys SHALL resolve with `mod` as `SUPER`, modifiers ordered SUPER, CTRL, ALT, SHIFT and joined by ` + `. The fixture SHALL change only with a declared behavior change, so no existing bind disappears or is rebound silently.

#### Scenario: A bind is removed or rebound
- **WHEN** a change drops a bind, or gives an existing key another action or flags
- **THEN** the `binds-fixture` check fails with a diff against `tests/binds/<id>.json`

#### Scenario: A theme without a fixture
- **WHEN** a theme is added to the registry without `tests/binds/<id>.json`
- **THEN** the `binds-fixture` check fails

### Requirement: Resolved keys are unique
No two binds of a theme SHALL share a resolved key.

#### Scenario: Same key twice
- **WHEN** a theme binds `SUPER + R` and `mod .. " + R"` to different actions
- **THEN** the `bindings` check fails with `theme <id>: key SUPER + R is bound twice`

### Requirement: Core binds are described and present
When a theme emits the core binds, every core bind SHALL have a non-empty description, and the key of every core bind SHALL be bound in the theme's Hyprland settings.

#### Scenario: Bind without a description
- **WHEN** a core bind record has an empty description
- **THEN** the `bindings` check fails with `theme <id>: the bind <key> has no description`

### Requirement: Role commands reach Hyprland verbatim
The core binds SHALL pass a role command to `hl.dsp.exec_cmd` as a Lua string literal that evaluates to exactly the command, whatever quotes, backslashes, `$` or newlines it holds, so no role command can break `hyprland.lua`. A command without such characters SHALL keep the same action text it has now.

#### Scenario: Command with quotes and backslashes
- **WHEN** a role command is `notify-send "a \"b\"" 'c\d'`
- **THEN** the generated action, run by Lua with `hl.dsp.exec_cmd` stubbed, receives exactly that command, and the `lua-escaping` check passes

#### Scenario: Plain command
- **WHEN** a role command is `noctalia msg panel-toggle launcher`
- **THEN** the action is `hl.dsp.exec_cmd("noctalia msg panel-toggle launcher")` and the `binds-fixture` check passes with the fixtures unchanged
