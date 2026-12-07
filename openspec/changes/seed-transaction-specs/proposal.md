# Proposal: seed-transaction-specs

## Why

Третя й остання зміна базових специфікацій `openspec/specs/` (archive
`2026-12-07-seed-theme-specs`, design.md, D2). Транзакції — найризикованіша
частина `dangonix`: вони активують хост і home, і їхні гарантії (lock,
відновлення байт-у-байт, хост раніше за home, `theme` не чіпає хост) зараз
записані лише в `docs/design.md` §5 і коментарях `dangonix.sh`. Без бази в
специфікаціях `theme-parity`, «проста мутація», `rollback` і `--metered-ok`
не мають над чим писати MODIFIED-дельти.

## What Changes

- Нова capability `dangonix-transactions` зі специфікацією **поточної**
  поведінки транзакцій `lib/dangonix/dangonix.sh` (lock і користувач, власний
  scope, snapshot і відновлення, exit 3, порядок кроків, журнал,
  підтвердження незворотних кроків, `theme`, `update`, preflight), не
  цільової з `docs/design.md`. Що перевіряє кожну вимогу — design.md, «Карта
  перевірок».
- Зовнішній бік (конверт, поля `steps`/`failedStep`/`recovered`/`reversible`,
  коди виходу, `--dry`) уже в `dangonix-cli` і тут не повторюється.
- Код не змінюється: `scripts/closure-diff --names <base>` має бути
  порожнім. Таски лише звіряють специфікацію з кодом і запускають
  перевірки, зокрема `dangonix check --vm` (єдина опора частини вимог).
- `docs/backlog.md`, у коміті цієї пропозиції: рядок «Засів … зміна
  `seed-transaction-specs`» виходить з «Інфраструктури». Рядки
  `dangonix-transactions` у «Перевірки для вимог „лише код“» звіряються з
  картою; додаються рядки для підтвердження незворотних кроків і запуску без
  systemd user manager. Нові розбіжності design ↔ код, якщо звірка їх
  знайде, дописуються в той самий розділ.
- `docs/design.md` не змінюється.

### Обсяг: 10 вимог

| Capability | Вимог | Що перевіряє |
|---|---|---|
| `dangonix-transactions` | 10 | VM-тест `dangonix-vm` (5 subtests, `dangonix check --vm`); решта — код |

## Capabilities

### New Capabilities
- `dangonix-transactions`: транзакція state- і host-команд під одним lock'ом
  користувача, у власному user scope; snapshot `state.json` і `flake.lock` з
  відновленням байт-у-байт і повторною активацією замінених generations;
  exit 3 з командами для ручного доведення; порядок кроків (preflight,
  state, один build, diff, хост раніше за home, незмінений хост
  пропускається); рядок журналу на кожну транзакцію; y/N або `--yes` перед
  незворотним кроком; `theme` лише home; `update` перевіряє й ніколи не
  активує; preflight ZIP Foundry.

### Modified Capabilities
- none (`dangonix-cli`, `agent-workflow`, `theme-contract`, `keybindings`
  не змінюються).

## Invariants (AGENTS.md)

- `hardware-configuration.nix`, `state.json`, `tests/binds/`: не чіпаються.
- «A theme never changes the host»: на боці CLI тепер вимога
  `dangonix-transactions` («theme touches only home»); код той самий. Боку
  Nix (`theme-contract`) зміна не торкається.
- Кожна тема проходить `dangonix check`; бінди; `dangonix.look`;
  experimental; Noctalia `settings.toml`; дозволи: не зачеплені, код той
  самий. Останній таск — повний `dangonix check`, перед ним
  `dangonix check --vm`.

## User-visible changes

- none: команди, вивід, клавіші, застосунки, вигляд і сервіси ті самі. Нове
  лише в `openspec/specs/` (після архівації) і в `docs/backlog.md`.

## Impact

- `openspec/changes/seed-transaction-specs/` (артефакти), після archive —
  `openspec/specs/dangonix-transactions/`.
- `docs/backlog.md`: рядок про цю зміну прибрано, рядки «лише код» звірено й
  доповнено.
- Nix-код, скрипти, VM-тест, CI: без змін; closure не змінюється.
