# Proposal: firmware-refresh-stamp

## Why

`dangonix firmware` оновлює метадані fwupd, лише коли stamp
`$XDG_STATE_HOME/dangonix/firmware-refresh` старший за 24 год. Але
`cmd_firmware` (`lib/dangonix/dangonix.sh`) робить `touch "$stamp"` і ставить
`refreshed=true` навіть після збою `fwupdmgr refresh` (лише warning). Тож
після одного збою (немає мережі) метадані добу не оновлюються, а вивід
каже «metadata refreshed». Знахідка судді c1q22 у `docs/backlog.md`.

## What Changes

- `cmd_firmware`: stamp оновлюється і `refreshed` стає `true`, лише коли
  `fwupdmgr refresh --force` вийшов з 0 або 2 (метадані вже свіжі). Після
  збою stamp не чіпається, warning `fwupdmgr refresh failed` лишається, а
  `data.refreshFailed` = `true`; текст — `metadata refresh failed (retried
  next run)`.
- `data` отримує поле `refreshFailed` (bool); `refreshed`, `devices`,
  `updates` — як були. Exit 0, як і зараз (пристрої й оновлення
  показуються).
- Специфікація `dangonix-cli`: нова вимога про stamp firmware (ADDED).
- `docs/backlog.md`: прибирається рядок знахідки.

## Capabilities

### New Capabilities
- none

### Modified Capabilities
- `dangonix-cli`: «firmware refreshes its metadata at most daily, and again
  after a failure».

## Invariants (AGENTS.md)

- «Every theme passes the checks»: остання задача — `dangonix check`;
  shellcheck іде в ньому.
- Хост, теми, бінди, `dangonix.look`, experimental, Noctalia
  `settings.toml`, hardware-configuration, `state.json`: none — змінюється
  лише read-команда CLI.

## User-visible changes

- `dangonix firmware` після збою refresh пише `metadata refresh failed
  (retried next run)` замість `metadata refreshed` і спробує знову при
  наступному запуску; `--json` має `data.refreshFailed`.

## Impact

- `lib/dangonix/dangonix.sh` (`cmd_firmware`); `docs/backlog.md`.
- Таблиця команд, хост, home: без змін (CLI пакується в хост — його
  closure зміниться лише текстом скрипта).
