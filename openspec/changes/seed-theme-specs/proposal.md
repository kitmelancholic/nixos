# Proposal: seed-theme-specs

## Why

В `openspec/specs/` зараз є лише `agent-workflow`. Тож наступна зміна тем чи
біндів (насамперед `theme-parity`) не має бази, до якої можна писати
MODIFIED/REMOVED-дельти. Засів іде трьома змінами (design.md, D2); ця перша
описує теми й бінди: на них спирається `theme-parity`, а бінди посилаються
на ролі контракту.

## What Changes

- Дві нові capabilities зі специфікаціями **поточної** поведінки коду, не
  цільової з `docs/design.md`. Це стосується й того, що `experimental`
  послаблює ролі. Кожна вимога спирається на check у `lib/checks.nix`,
  фікстуру `tests/binds/` або явний код. Що саме перевіряє кожну вимогу,
  сказано в design.md («Карта перевірок»).
- Код не змінюється: `scripts/closure-diff --names <base>` має бути
  порожнім. Таски лише звіряють специфікації з кодом і запускають перевірки.
- `docs/backlog.md`, у коміті цієї пропозиції:
  - рядок «Засів `openspec/specs/`…» замінюють два рядки для наступних змін
    засіву: `seed-cli-spec`, потім `seed-transaction-specs`;
  - одразу за ними — зміна `theme-parity` (усі теми проходять ті самі ролі й
    перевірки, без головної);
  - новий розділ «Розбіжності design ↔ код» — 13 рядків;
  - новий розділ «Перевірки для вимог „лише код“» — по рядку з назвою
    можливої перевірки, також для двох наступних змін засіву.
- `docs/design.md` не змінюється.

### Обсяг: 14 вимог

| Capability | Вимог | Що перевіряє |
|---|---|---|
| `theme-contract` | 10 | checks `registry`, `targets`, `providers`, `executables`, `home-*`, `hyprland-*`, `host`, `noctalia-runtime-keys`; код |
| `keybindings` | 4 | `binds-fixture`, `bindings`; код |

## Capabilities

### New Capabilities
- `theme-contract`: реєстр тем (manifest, stable/experimental, home-цілі),
  ролі й провайдери (включно з послабленням для experimental),
  `dangonix.look.appearance`, збірка кожної теми, правило «тема не змінює
  хост», runtime-ключі Noctalia.
- `keybindings`: бінди ядра як дані з ролей, заморожена фікстура для кожної
  теми, унікальні ключі, описи.

### Modified Capabilities
- none (`agent-workflow` не змінюється).

## Розбіжності design ↔ код

Специфікації описують код. Усі 13 розбіжностей, знайдені під час засіву,
записуються в `docs/backlog.md` («Розбіжності design ↔ код»), по рядку на
кожну. Теми й бінди стосуються п'ять: manifest (`family`/`variant`),
`experimental` (немає `--all`, ролі послаблено), ролі з design, яких немає в
контракті, конкурент `services.cliphist`, cheatsheet `dangonix keys`. Тут
жодна з них не вирішується.

## Invariants (AGENTS.md)

- `hardware-configuration.nix`, `state.json`, `tests/binds/`: не чіпаються.
- Тема не змінює хост: тепер це вимога `theme-contract` («A theme never
  changes the host»). Код не змінюється.
- Кожна тема проходить `dangonix check`: останній таск — повний
  `dangonix check`.
- Жодна клавіша не прибирається й не перебиндовується: тепер це вимога
  `keybindings`; фікстура та сама.
- `dangonix.look` / appearance: тепер вимога `theme-contract`; код той самий.
- Experimental-теми й роль-warnings: описуються як є, нових тем немає.
  Прибрати послаблення — справа `theme-parity`.
- Noctalia `settings.toml`: тепер вимога `theme-contract` (лише іменовані
  ключі); код той самий.
- `.claude/settings.json` і `.codex/rules/dangonix.rules`: не зачеплені.

## User-visible changes

- none: клавіші, команди, застосунки, вигляд і сервіси ті самі. Нове лише
  в `openspec/specs/` (дві специфікації після архівації) і в
  `docs/backlog.md`.

## Impact

- `openspec/changes/seed-theme-specs/` (артефакти), після archive —
  `openspec/specs/{theme-contract,keybindings}/`.
- `docs/backlog.md`: заміна рядка засіву, `theme-parity`, два нові розділи.
- Nix-код, скрипти, CI: без змін; closure не змінюється.
