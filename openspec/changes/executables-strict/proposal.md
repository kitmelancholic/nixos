# Proposal: executables-strict

## Why

Check 5 (`executables`, `lib/checks.nix`) пропускає більше, ніж обіцяє:
для `home-path/bin/<word>` він робить `[ -e … ]`, а не `-x`, а будь-яке
слово, що починається з `/nix/store/`, приймає без перевірки — навіть шлях
до неіснуючого чи невиконуваного файлу. Знахідка судді c1q22 у
`docs/backlog.md`.

## What Changes

- Check `executables`:
  - слово без `/` — `[ -x <home-path>/bin/<word> ]` (як зараз, але `-x`);
  - абсолютний store path — `[ -x <word> ]` у sandbox збірки check'а; шлях
    потрапляє туди лише через string context Nix (`${pkg}/bin/x`), тож
    рядок-літерал `/nix/store/…` без залежності теж падає. Повідомлення:
    `theme <id>: role command <word> is not an executable store path`.
  - Повідомлення для `home-path/bin` те саме, що зараз.
- Специфікація `theme-contract`, вимога «Role commands are executable»
  (MODIFIED): виконуваний файл, store path — із залежністю; новий сценарій.
- `docs/design.md` (перевірка 5) і `docs/themes.md` — те саме формулювання.
- `docs/backlog.md`: прибирається рядок знахідки.

## Capabilities

### New Capabilities
- none

### Modified Capabilities
- `theme-contract`: «Role commands are executable» — виконуваний файл і
  store path із залежністю.

## Invariants (AGENTS.md)

- «Every theme passes the checks»: Noctalia й Caelestia не мають store
  path у командах ролей, а їхні програми в `home-path/bin` виконувані —
  check лишається зеленим; останній таск — `dangonix check`.
- «A theme never changes the host», бінди, `dangonix.look`, experimental,
  Noctalia `settings.toml`, hardware-configuration: none — змінюється лише
  check і тексти.

## User-visible changes

- none: тільки строгіший `dangonix check` для майбутніх тем.

## Impact

- `lib/checks.nix`; `openspec/specs/theme-contract` (через delta);
  `docs/design.md`, `docs/themes.md`, `docs/backlog.md`.
- Хост, home, теми, CLI: без змін.
