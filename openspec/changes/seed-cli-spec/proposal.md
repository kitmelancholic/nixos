# Proposal: seed-cli-spec

## Why

Друга зміна засіву `openspec/specs/` (archive `2026-12-07-seed-theme-specs`,
design.md, D2). `dangonix` — єдиний CLI, через який агенти й GM міняють
систему, а `seed-transaction-specs` спиратиметься на його JSON-конверт і коди
виходу. Поки цього немає в специфікаціях, кожна зміна CLI не має бази для
MODIFIED-дельт.

## What Changes

- Нова capability `dangonix-cli` зі специфікацією **поточної** поведінки
  `lib/dangonix/` (таблиця команд, глобальні прапорці, `--dry`, JSON-конверт,
  коди виходу, дозволи агентів, режими `check`), не цільової з
  `docs/design.md`. Що перевіряє кожну вимогу — design.md, «Карта перевірок».
- Транзакції (lock, scope, snapshot, відновлення, журнал, підтвердження
  незворотних кроків, `theme`, `update`, preflight) сюди не входять: це
  `seed-transaction-specs`. Тут лише їхній зовнішній бік — поля конверта
  мутацій і код виходу 3.
- Код не змінюється: `scripts/closure-diff --names <base>` має бути
  порожнім. Таски лише звіряють специфікацію з кодом і запускають перевірки.
- `docs/backlog.md`, у коміті цієї пропозиції: рядок «Засів … `seed-cli-spec`»
  виходить з «Інфраструктури» (пропозиція забирає свій рядок). Рядки
  `dangonix-cli` у «Перевірки для вимог „лише код“» лишаються й уточнюються
  за картою; нові розбіжності design ↔ код, якщо звірка їх знайде,
  дописуються в той самий розділ.
- `docs/design.md` не змінюється.

### Обсяг: 8 вимог

| Capability | Вимог | Що перевіряє |
|---|---|---|
| `dangonix-cli` | 8 | check `commands`, assertions `lib/dangonix/default.nix`, VM-тест `dangonix-vm`, збірка completions у `home-<id>`; код |

## Capabilities

### New Capabilities
- `dangonix-cli`: таблиця команд як джерело help/completions/`commands`,
  граматика виклику (глобальні прапорці перед командою, `--help`, голий
  `dangonix`), один результат на команду й JSON-конверт, коди виходу 0–4,
  `--dry` для кожної мутації, дозволи агентів з таблиці, чотири режими
  `check`.

### Modified Capabilities
- none (`agent-workflow`, `theme-contract`, `keybindings` не змінюються).

## Invariants (AGENTS.md)

- `hardware-configuration.nix`, `state.json`, `tests/binds/`: не чіпаються.
- Тема не змінює хост; кожна тема проходить `dangonix check`; бінди;
  `dangonix.look`; experimental; Noctalia `settings.toml`: не зачеплені, код
  той самий. Останній таск — повний `dangonix check`.
- Дозволи (`.claude/settings.json` і `.codex/rules/dangonix.rules`
  разом): тепер вимога `dangonix-cli` («Agent permissions follow the
  table»); файли не змінюються.
- `dangonix` — один CLI, `--dry` планує будь-яку команду: тепер вимоги
  `dangonix-cli`; код той самий.

## User-visible changes

- none: команди, вивід, клавіші, застосунки, вигляд і сервіси ті самі. Нове
  лише в `openspec/specs/` (після архівації) і в `docs/backlog.md`.

## Impact

- `openspec/changes/seed-cli-spec/` (артефакти), після archive —
  `openspec/specs/dangonix-cli/`.
- `docs/backlog.md`: рядок засіву `seed-cli-spec` прибрано, рядки
  «лише код» уточнено.
- Nix-код, скрипти, CI: без змін; closure не змінюється.
