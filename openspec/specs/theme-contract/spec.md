# theme-contract Specification

## Purpose

What makes a theme a theme: its entry in the registry (`themes/`), the roles
it fills for the core (`themes/contract.nix`), the look it declares
(`dangonix.look`), and the rule that a theme lives in the home configuration
only and never changes the host.

## Requirements

### Requirement: Registry entries are valid
Every theme in the registry SHALL have an id matching `[a-z0-9][a-z0-9-]*`, exactly the fields `name`, `description`, `module` and `status`, a non-empty name and description, an existing module path, a status of `stable` or `experimental`, and a home configuration whose `dangonix.theme.id` equals its id. Names, modules and theme ids SHALL be unique, and the theme in `state.json` SHALL be in the registry.

#### Scenario: Manifest with an extra field
- **WHEN** a registry entry carries a field besides `name`, `description`, `module` and `status`
- **THEN** the `registry` check fails with `<id>: manifest fields must be exactly name, description, module, status`

#### Scenario: Unknown theme in state.json
- **WHEN** `state.json` names a theme the registry does not have
- **THEN** the `registry` check fails with `state.json theme <id> is not in the registry`

### Requirement: Every theme has a home target
The flake SHALL expose `homeConfigurations.<user>-<id>` for every registry theme, built from that theme, and `homeConfigurations.<user>` as the theme `state.json` selects.

#### Scenario: A theme without a target
- **WHEN** a registry theme has no `homeConfigurations.<user>-<id>`, or it is built from another theme
- **THEN** the `targets` check fails and names the missing or mismatched target

### Requirement: Required roles depend on the theme status
A stable theme SHALL fill every required role (`launcher`, `session`, the eight `osd` keys, `screenshot.region`, `screenshot.full`, `lock`, `idle`, `bar`, `notifications`, `polkit`, `wallpaper`, `palette`, `toolkit`); a missing one SHALL be an evaluation error `theme <id>: role <role> has no provider`. An experimental theme SHALL instead produce one warning listing the missing roles.

#### Scenario: Stable theme without a launcher
- **WHEN** a stable theme leaves `dangonix.roles.launcher` empty
- **THEN** evaluating its home fails with `theme <id>: role launcher has no provider`, so `dangonix check --fast` fails

#### Scenario: Experimental theme without roles
- **WHEN** an experimental theme leaves required roles empty
- **THEN** its home still evaluates, and `dangonix check` passes on the warning `theme <id> (experimental): roles without a provider, tolerated while experimental: …`

### Requirement: An exclusive role has exactly one provider
For each exclusive role a theme fills (`lock`, `idle`, `bar`, `notifications`, `polkit`, `wallpaper`), the declared provider's user unit SHALL be wanted by a target, and no other known program of the same job (the competitor table in `themes/contract.nix`) SHALL be enabled. This SHALL hold for stable and experimental themes alike.

#### Scenario: A second notification daemon
- **WHEN** a theme declares a notifications provider and also enables `services.dunst` under another name
- **THEN** the theme's assertion and the `providers` check fail with `theme <id>: role notifications: a second provider is enabled: services.dunst`

#### Scenario: Provider unit not enabled
- **WHEN** the declared provider's unit has no `WantedBy`
- **THEN** the `providers` check fails with `… is not enabled (no user unit wanted by a target)`

### Requirement: Role commands are executable
The first word of every role command (`launcher`, `session`, `osd`, `screenshot`, `windowSwitcher`, `controlCenter`, `settings`) SHALL be an executable file in the theme's `home-path/bin`, or an absolute store path to an executable file that the command depends on through Nix string context (for example `${pkgs.foo}/bin/foo`).

#### Scenario: Command not installed
- **WHEN** a theme's launcher command starts with a program that is not in its home path
- **THEN** the `executables` check fails with `theme <id>: role command <word> is not in home-path/bin`

#### Scenario: Store path that is not an executable
- **WHEN** a role command starts with a store path that is not an executable file, or is written as a literal `/nix/store/…` string without a dependency
- **THEN** the `executables` check fails with `theme <id>: role command <word> is not an executable store path`

### Requirement: Every theme declares its appearance
Every theme SHALL set `dangonix.look.appearance` to `shell`, `dark` or `light`; the option SHALL have no default.

#### Scenario: Theme without appearance
- **WHEN** a theme module does not set `dangonix.look.appearance`
- **THEN** evaluating its home fails, so `dangonix check --fast` fails

### Requirement: A fixed appearance is written for apps
When `dangonix.look.appearance` is `dark` or `light`, the home configuration SHALL set `org/gnome/desktop/interface` `color-scheme` to `prefer-<appearance>`; with `shell` it SHALL NOT set it. Every theme SHALL write `~/.config/dangonix/look.json` with the appearance and the theme id.

#### Scenario: Dark theme
- **WHEN** the active theme declares `appearance = "dark"`
- **THEN** its activation writes `color-scheme = 'prefer-dark'`, and `look.json` holds `{"appearance":"dark","theme":"<id>"}`

#### Scenario: Shell decides
- **WHEN** the active theme declares `appearance = "shell"`
- **THEN** its home configuration sets no `color-scheme`

### Requirement: A theme never changes the host
The host configuration SHALL NOT depend on the theme: it SHALL read no theme module and no `state.json` field but `foundry`, so the host derivation is the same whichever theme `state.json` selects.

#### Scenario: Theme selection changes
- **WHEN** `state.json` selects another registry theme
- **THEN** `nixosConfigurations.nixos.config.system.build.toplevel` evaluates to the same derivation

### Requirement: Every theme builds and its Hyprland config verifies
For every registry theme the full check SHALL build its home activation package and SHALL accept its generated `hyprland.lua` with `luac -p` and `Hyprland --verify-config`; it SHALL also build the host.

#### Scenario: Broken Hyprland config
- **WHEN** a theme generates a `hyprland.lua` that Hyprland rejects
- **THEN** the `hyprland-<id>` check fails and `dangonix check` fails

### Requirement: Noctalia runtime settings change only named keys
Noctalia's `settings.toml` SHALL win over declarations: activation SHALL change only the keys named in `themes/noctalia/runtime-keys.nix`, keep every other line and comment, create the file and its directories when missing, and leave the file byte for byte unchanged when run again.

#### Scenario: Saved settings with other keys
- **WHEN** activation runs on a `settings.toml` that Noctalia saved with other keys and comments
- **THEN** only the named keys change, everything else stays, and a second run changes nothing (check `noctalia-runtime-keys`)
