# Proposal: role-command-escaping

## Why

Бінди ядра підставляють команду ролі в Lua-рядок як є:
`hl.dsp.exec_cmd("${command}")` (`home/hyprland/binds.nix`). Команда з `"`
або `\` дає зламаний `hyprland.lua`, і Hyprland не завантажує конфіг — уся
сесія без клавіш. Зараз таких команд немає (Noctalia — `noctalia msg …`,
Caelestia — `caelestia …`, `wpctl`, `brightnessctl` з одинарними лапками), але
контракт тем (`themes/contract.nix`) приймає будь-який рядок, і перша така
роль зламає тему. Пункт стоїть у backlog двічі: «Знахідки судді c1q22» і
«Need review».

## What Changes

- `home/hyprland/lua-helpers.nix`: helper `luaString` — Lua-літерал рядка
  через `lib.generators.toLua { }` (екранує `"`, `\`, переводи рядка).
- `home/hyprland/binds.nix`: `exec` будує `hl.dsp.exec_cmd(<luaString command>)`;
  для нинішніх команд текст дії той самий, байт у байт.
- Новий check `lua-escaping` (`lib/checks.nix`): команди з `"`, `\`, `'`,
  `$`, `]]` і переводом рядка проходять через `exec`, а Lua 5.4 із заглушкою
  `hl.dsp.exec_cmd` віддає назад рівно ту саму команду.
- Специфікація `keybindings`: команда ролі доходить до Hyprland дослівно
  (ADDED).
- `docs/backlog.md`: прибираються обидва рядки про екранування.

## Capabilities

### New Capabilities
- none

### Modified Capabilities
- `keybindings`: нова вимога «Role commands reach Hyprland verbatim».

## Invariants (AGENTS.md)

- «Every theme passes the checks»: новий check іде в `dangonix check`;
  `hyprland-<id>` і далі робить `luac -p` і `Hyprland --verify-config`.
- «Never remove or rebind an existing key binding»: дії нинішніх біндів не
  змінюються — `binds-fixture` проходить без правки `tests/binds/`.
- «A theme never changes the host»: хост не чіпається; home-конфігурації теж
  ті самі (той самий `hyprland.lua`), що звіряє порівняння drvPath.
- Решта (hardware-configuration, `dangonix.look`, experimental, Noctalia
  `settings.toml`): none.

## User-visible changes

- none: клавіші, дії й `hyprland.lua` ті самі. Тема, що колись дасть команду
  ролі з лапками чи `\`, більше не зламає конфіг.

## Impact

- `home/hyprland/lua-helpers.nix`, `home/hyprland/binds.nix`, `lib/checks.nix`.
- `docs/backlog.md` (два рядки).
- Хост, CLI, теми, фікстури, VM-тест: без змін.
