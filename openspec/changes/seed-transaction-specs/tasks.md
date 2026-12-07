# Tasks

Код не змінюється: таски лише звіряють специфікацію з кодом і перевірками
(design.md, «Карта перевірок»). Якщо вимога не збігається з кодом, правиться
дельта-специфікація, не код. Кожен коміт — `<type>(seed-transaction-specs): …`
на `redesign`, файли стейджаться явно, `git commit` окремою простою командою,
перед комітом `dangonix check --fast | tail -n 40`. Блокування — рядок
`blocked: <kind> — …` під таском (`docs/workflow.md`).

## 1. Підготовка

- [x] 1.1 Записати `base=$(git rev-parse HEAD)` до першого коміту зміни (для closure-diff у 3.4). Перевірка: значення наведене в підсумку apply: `80c6122`.
- [x] 1.2 Прибрати з `docs/backlog.md` («Інфраструктура») рядок «Засів `openspec/specs/`, зміна `seed-transaction-specs`…» і закомітити разом з `openspec/changes/seed-transaction-specs/` як `docs(seed-transaction-specs): propose the transaction spec`. Перевірка: `git grep -c 'seed-transaction-specs' docs/backlog.md` → 0; `openspec validate seed-transaction-specs --strict --no-interactive` → valid; `scripts/lint-docs` → ok; `dangonix check --fast` зелений.

## 2. Звірка `dangonix-transactions`

- [x] 2.1 Lock і користувач: `execute` викликають лише рядки з effect `state`/`host` (`git grep -n 'execute$' lib/dangonix/dangonix.sh` проти effect у `commands.nix`); `cmd_foundry_runtime` не викликає `execute`; шлях lock'а й тексти `another dangonix run holds`, `runs as` (`tx_begin`). Перевірка: `git grep -nF` кожного тексту; список команд з `execute` = рядки `state`/`host`.
  - Lock знімається (`flock -u 9` у `tx_end`) одразу після рядка журналу, до `git diff` і результату: у вимозі «until the command exits» → «until the journal line is written».
- [x] 2.2 Scope: `enter_scope` до `confirm` і `tx_begin`, unit `dangonix-<pid>`, `trap '' HUP`, `last.log`, текст `no systemd user manager: the transaction runs in the caller's cgroup`. Перевірка: читання коду, `git grep -nF` тексту.
- [x] 2.3 Відновлення: `step_snapshot` (файли, `host_before`, `home_before`, `tx_open`), `fail` → `recover` (файли, хост, home), `on_exit`, `recovered` null до snapshot. Перевірка: читання коду; сценарії збігаються з asserts VM subtests 2, 3.
  - Повторна активація generations — лише після збою кроку; аварійний вихід (`on_exit`) повертає тільки файли, без журналу: виніс у сценарій «An unexpected exit», щоб опис вклався в 500 символів; `recovered` null також у транзакціях без snapshot (`foundry import`, `firmware update`).
- [x] 2.4 Exit 3: гілки `recover`, що дописують `manual`; тексти `recovery failed, finish by hand:` і `there was no home generation to go back to: fix the error, then dangonix switch --home`; `keep_snapshot`. Перевірка: `git grep -nF` текстів.
- [x] 2.5 Порядок кроків: `plan_*` у `cmd_switch`, `cmd_theme_set`, `cmd_update`, `cmd_foundry_upgrade|add|remove`, `plan_host_switch`; `step_build` один `nix build`; `step_diff` завжди 0; `step_activate_host` `skipped`. Перевірка: `nix run . -- --json --dry switch | jq -r '.steps[].name'` дає порядок зі сценарію; `--dry theme noctalia` без `preflight` і `activate-host`.
  - `foundry add|upgrade` ставлять `import` і `gc-root` між `snapshot` і `preflight`: дописано в порядок.
- [x] 2.6 Журнал: поля `journal_write`, запис на успіх (`tx_end`) і на збій (`fail`), `failedStep` `journal`, `git diff` після успіху; `cmd_history` читає той самий файл. Перевірка: ключі в jq-фільтрі `journal_write` = перелік у вимозі.
  - Після успіху друкується `git diff --stat` обох файлів і повний diff лише `state.json`: вимогу уточнено.
- [x] 2.7 Підтвердження: `confirm` у `cmd_foundry_import|upgrade|add` і `cmd_firmware_update`; тексти `is irreversible. Go on? [y/N]`, `is irreversible: without a TTY it needs --yes`, `cancelled`; `confirm_plan` warning під `--dry`. Перевірка: `git grep -nF` текстів; у кожній з чотирьох команд `confirm` іде після `planned` і перед `execute` (тож `--dry` не питає, а відмова — до першого кроку).
  - `confirm_plan` попереджає при плануванні імпорту без TTY і `--yes` завжди, не лише під `--dry`: вимогу уточнено.
- [x] 2.8 `theme`, `update`, preflight: `cmd_theme_set` (кроки, `unknown theme`), `cmd_update` (held, `-<input>`, `builds`, `check`, без `activate-*`), `step_preflight` (два тексти), `plan_preflight` у кожній транзакції, що будує хост. Перевірка: `git grep -nF` текстів; `nix run . -- --json --dry update | jq -r '.steps[].name'` без `activate-*`.
  - Помилку кроку `run_step` друкує з префіксом `<command>: `: дописано в сценарії `update` і preflight. `--dry` порядок: `switch` — snapshot preflight build diff activate-host activate-home; `update` — snapshot preflight update builds check; `theme` — без preflight і хоста.
- [x] 2.9 Backlog: рядки `dangonix-transactions` у «Перевірки для вимог „лише код“» відповідають карті design.md (назви вимог); додано рядки «A transaction outlives its caller» без user manager і «An irreversible step needs a confirmation» (VM subtest: `foundry import` без TTY і `--yes` → exit 4); нові розбіжності design ↔ код, якщо знайдені, — у «Розбіжності design ↔ код». Перевірка: `git grep -n 'dangonix-transactions' docs/backlog.md` покриває кожну вимогу з позначкою «код» у карті.
  - Шість рядків замінено вісьмома, по рядку на кожну вимогу з «код → backlog» у карті, назви — як у специфікації; додано чужого користувача й `runtime` без lock, запуск без user manager, підтвердження. Нових розбіжностей design ↔ код немає (design §5 snapshot'ить `flake.lock` лише «для update», код — завжди: ширше, гарантію виконує).
- [x] 2.10 Закомітити звірку: `docs(seed-transaction-specs): align the spec with the code`, якщо специфікація чи карта змінилися, інакше `docs(seed-transaction-specs): record the spec check against the code`. Перевірка: `openspec validate seed-transaction-specs --strict --no-interactive` → valid; `dangonix check --fast` зелений.

## 3. Інтеграція

- [x] 3.1 `openspec validate --all --strict --no-interactive` → усе valid. Перевірка: вивід без помилок.
- [x] 3.2 Код не змінено: `git diff --stat <base>..HEAD -- . ':!openspec' ':!docs/backlog.md'` порожній. Перевірка: порожній вивід.
- [x] 3.3 `dangonix check --vm | tail -n 40` (опора вимог з VM). Перевірка: `check: ok (--vm)`.
- [ ] 3.4 GM (ручний крок: у sandbox `git worktree add` падає на RO `.git/worktrees`): `scripts/closure-diff --names <base>` з `base` з 1.1. Перевірка: список змінених derivations порожній.
- [x] 3.5 Повний `dangonix check | tail -n 40`. Перевірка: `check: ok (--full)`.

## Workflow follow-up

- Archive після рев'ю GM: дельта переходить в `openspec/specs/dangonix-transactions/`.
- Базові специфікації готові; далі за backlog — `theme-parity`.
