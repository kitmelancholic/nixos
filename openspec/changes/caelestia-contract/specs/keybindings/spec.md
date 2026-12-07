# Spec Delta

## MODIFIED Requirements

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
