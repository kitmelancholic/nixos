# Tasks

Код не змінюється: таски лише звіряють специфікацію з кодом і перевірками
(design.md, «Карта перевірок»). Якщо вимога не збігається з кодом, правиться
дельта-специфікація, не код. Кожен коміт — `<type>(seed-cli-spec): …` на
`redesign`, файли стейджаться явно, `git commit` окремою простою командою,
перед комітом `dangonix check --fast | tail -n 40`. Виклики CLI — через
`nix run . --` (код з робочого дерева). Блокування — рядок
`blocked: <kind> — …` під таском (`docs/workflow.md`).

## 1. Підготовка

- [x] 1.1 Записати `base=$(git rev-parse HEAD)` до першого коміту зміни (для closure-diff у 3.3): `5a8519e`. Перевірка: значення наведене в підсумку apply.
- [x] 1.2 Прибрати з `docs/backlog.md` («Інфраструктура») рядок «Засів `openspec/specs/`, зміна `seed-cli-spec`…» і закомітити разом з `openspec/changes/seed-cli-spec/` як `docs(seed-cli-spec): propose the dangonix CLI spec`. Перевірка: `git grep -c 'зміна .seed-cli-spec.' docs/backlog.md` → 0; `openspec validate seed-cli-spec --strict --no-interactive` → valid; `scripts/lint-docs` → ok; `dangonix check --fast` зелений.

## 2. Звірка `dangonix-cli`

- [x] 2.1 Таблиця: поля й значення за замовчуванням (`row` у `commands.nix`), чотири effect, `cmd_<id>` для кожного рядка; тексти `dangonix: duplicate command ids`, `unknown effect`, `only read commands may be agent = allow` (`lib/dangonix/default.nix`), `dangonix.sh has no`, `does not implement --dry` (`lib/checks.nix`). Перевірка: `git grep -nF` кожного тексту в названому файлі.
- [x] 2.2 Help і completions: `nix run . -- foundry stop --help`, `nix run . -- help frobnicate` (exit 2), `nix run . -- --json commands | jq length` = кількість рядків таблиці; `home/dangonix.nix` ставить completions з таблиці. Перевірка: вивід як у сценаріях.
- [x] 2.3 Граматика: `nix run . -- --frob status`, `nix run . -- frobnicate` (exit 2, тексти зі сценаріїв); голий виклик іде в `status` (main, `bare=1`); порядок вибору checkout у `need_flake`; `nix run . -- --flake /nonexistent version` → exit 4 з `no dangoNix checkout at`. Перевірка: коди й тексти як у сценаріях.
- [x] 2.4 Результат і коди: `nix run . -- --json version` — ключі рівно `command, data, exit, ok, warnings`; `envelope` додає поля мутацій лише при effect ≠ read; `fail` дає `data` `{error, manual}`; `warn` пише в `warnings` і `dangonix: warning:` на stderr; `nix run . -- version extra` → exit 2. Коди 0–4 збігаються з коментарем у шапці `dangonix.sh` і викликами `fail`. Перевірка: читання коду й вивід.
- [x] 2.5 `--dry`: `nix run . -- --dry switch` і `nix run . -- --json --dry theme noctalia` друкують план (усі кроки `planned`), exit 0; `git status --porcelain`, `state.json`, `readlink` профілів host і home до й після однакові; `run_step` відмовляє до `planned`. Перевірка: порівняння до/після порожнє.
  - Примітка: `--dry switch` збирає host і home (`nix build`), щоб показати крок `diff`; у store з'являються шляхи, але файли репо, `state.json`, `flake.lock` і профілі ті самі.
- [x] 2.6 Дозволи: правила `dangonix` у `.claude/settings.json` і `.codex/rules/dangonix.rules` відповідають вимозі (allow/ask/prompt за таблицею). Перевірка: читання обох файлів і `lib/checks.nix` (`commandProblems`).
- [x] 2.7 Режими `check`: кроки кожного режиму, `--full` за замовчуванням, `tail -n 40` і `check: <step> failed`, warnings тем; `nix run . -- check --slow` → exit 2. Перевірка: читання `cmd_check`; вивід `dangonix check --fast` містить `== docs`, `== shellcheck`, `== eval`, `== host` і `check: ok (--fast)`.
- [x] 2.8 Карта й backlog: рядки `dangonix-cli` у «Перевірки для вимог „лише код“» відповідають карті design.md (назви вимог, check `cli-usage` також для help/конверта read-команд); нові розбіжності design ↔ код, якщо знайдені, дописані в «Розбіжності design ↔ код». Перевірка: `git grep -n 'dangonix-cli' docs/backlog.md` покриває кожну вимогу з позначкою «код» у карті.
  - Рядок `cli-usage` розширено на help/`commands`, конверт read-команд і exit 2; нова розбіжність про `--dry` на read-командах — у коміті пропозиції (правка GM).
- [x] 2.9 Якщо в розділі 2 специфікація, карта чи backlog змінилися: закомітити `docs(seed-cli-spec): align the spec with the code`. Перевірка: `openspec validate seed-cli-spec --strict --no-interactive` → valid; `dangonix check --fast` зелений. Без змін — таск позначити з поміткою «без змін».
  - Специфікація й карта без змін; закомічено звірку (позначки tasks, рядок backlog) як `docs(seed-cli-spec): record the spec check against the code`.

## 3. Інтеграція

- [ ] 3.1 `openspec validate --all --strict --no-interactive` → усе valid (`agent-workflow`, `theme-contract`, `keybindings`, зміна). Перевірка: вивід без помилок.
- [ ] 3.2 Код не змінено: `git diff --stat <base>..HEAD -- . ':!openspec' ':!docs/backlog.md'` порожній. Перевірка: порожній вивід.
- [ ] 3.3 GM (ручний крок: у sandbox `git worktree add` падає на RO `.git/worktrees`): `scripts/closure-diff --names <base>` з `base` з 1.1. Перевірка: список змінених derivations порожній.
- [ ] 3.4 Повний `dangonix check | tail -n 40`. Перевірка: `check: ok (--full)`.

## Workflow follow-up

- Archive після рев'ю GM: дельта переходить в `openspec/specs/dangonix-cli/`.
- Далі `seed-transaction-specs` (рядок у backlog).
