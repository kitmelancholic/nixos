# Proposal: retire-quest-system

## Why

Квест-система (кампанія I, `docs/tasks.md`, `/quest`, `scripts/campaign`,
`quest-verify`, журнал `docs/progress.md`) закрита на `v2.0.0`, кампанії II не
буде: її цілі вже лежать у `docs/backlog.md`, а робота йде через OpenSpec.
Але квест-інфраструктура досі в gate і агентах: `dangonix check` падає без
квест-заголовків у `docs/tasks.md` (`scripts/lint-docs`), Stop-хук вимагає
запису в журналі, `AGENTS.md` посилає агента до `quest-verify`, `.campaign/` і
«провалений кидок», CI шукає `cNqNN` у комітах, а видимий warning теми каже
«tolerated until campaign II». Поки це так, кожна OpenSpec-зміна мусить
підтримувати мертву систему.

## What Changes

- **BREAKING (для агентів і GM, не для системи)** Прибрати квест-інструменти:
  `.agents/skills/quest/`, симлінк `.claude/skills/quest`, `.agents/models.md`,
  `scripts/{agent,campaign,campaign-tui,campaign_tui.py,quest-stop,quest-verify,review,trace,trace.jq}`,
  `tests/trace/`; у Nix — checks `trace` і `campaign-tui`
  (`lib/checks.nix`), `campaignTui` (`lib/repo-apps.nix`), пакет
  `campaign-tui` (`flake.nix`).
- Прибрати Stop-хук `scripts/quest-stop` (`.claude/settings.json` — ручний
  крок GM, `.codex/hooks.json`). `scripts/context-watch` лишається, але стає
  загальним: один поріг warn/hard для всіх моделей зі змінних середовища
  (дефолти 150000/200000), тексти без квестів.
- Gate: `scripts/lint-docs` перевіряє лише відносні посилання (+ `openspec/**/*.md`).
- CI: job `oracle` замінюється job `commits` (`scripts/lint-commits` на
  діапазоні push/PR); новий job `openspec`
  (`npx @fission-ai/openspec validate --all --strict`).
- Документи: тег `campaign-I-archive` на останній коміт, де вони ще є, далі
  видалити `docs/{tasks,progress,remake,need-review,pre-historic-state}.md`.
  Живі правила з `docs/tasks.md` (тимчасова копія дерева, «lock only drops»,
  захищені файли, фікстури в Nix checks) і правила процесу, що не
  перевіряються автоматично (цикл OpenSpec, gate, хуки агентів), — прозою в
  новому `docs/workflow.md`. Оновити посилання в `README.md`,
  `docs/design.md`, `docs/vision.md`, `docs/backlog.md`.
- `scripts/claude-statusline`: прибрати кеш квоти (його читав лише
  `campaign-tui`), лишити тільки рядок статусу.
- `AGENTS.md`: Loop без `.campaign/`/`quest-verify`/«провалений кидок»; новий
  спосіб повідомити про блокування (`blocked: <kind>` під таском у `tasks.md`
  зміни + зупинка); scope комітів — ім'я OpenSpec-зміни; Permissions і Layout
  без квестів.
- Тексти «campaign II» у коді (`themes/contract.nix`, `lib/settings.nix`,
  `lib/dangonix/{dangonix.sh,default.nix,commands.nix}`) → нейтральні.
- `.codex/rules/dangonix.rules`: прибрати правила видалених скриптів і
  `.campaign/wt-*`.
- `.gitignore`: `/.worktrees/` для тимчасових копій; `/.campaign/` лишається з
  позначкою «legacy», поки GM не винесе каталог.
- `docs/backlog.md`: рядок про засів `openspec/specs/` базовими специфікаціями
  (окремою зміною).

### Рішення (варіанти — у design.md)

| Питання | Рекомендація |
|---|---|
| Історичні документи | Тег `campaign-I-archive` на останній коміт з ними, потім видалити; README вказує на тег (`git show campaign-I-archive:docs/remake.md`). Живі правила — у `docs/workflow.md`. |
| `docs/progress.md` як журнал | Видалити; журнал = архів OpenSpec (`openspec/changes/archive/`) + git log. |
| «провалений кидок / запит: permission» | Рядок `blocked: permission\|decision\|network\|context — <рядок помилки>` під таском у `tasks.md` зміни, таск лишається `[ ]`, без коміту, стоп, той самий рядок у фінальному повідомленні. |
| Scope комітів | `<type>(<change-name>)[!]: …` у межах зміни; поза зміною — звичайний scope. `lint-commits` уже приймає kebab-case: міняється тільки коментар. |
| `context-watch` | Лишити загальним: один поріг для всіх моделей, `DANGONIX_CTX_WARN`/`DANGONIX_CTX_HARD` з дефолтами 150000/200000; `.agents/models.md` видалити. |
| Валідація OpenSpec | Окремий CI job `openspec` (`npx @fission-ai/openspec`), не flake check і не крок `dangonix check`. |
| Засів `openspec/specs/` | Так, окремою зміною після цієї (рядок у backlog). |
| `.campaign/` (локальні дані GM) | Не видаляти. GM виносить його поза checkout (напр. `~/archive/dangonix-campaign-I/`); `lessons.md` — вже враховані в `AGENTS.md` або квест-специфічні, переносити нічого. |

## Capabilities

### New Capabilities
- `agent-workflow`: правила роботи агента, які можна перевірити: scope
  комітів, `lint-commits` у CI, рядок `blocked:` при блокуванні, тимчасова
  копія для тестів зі зміною стану. Решта процесу описана прозою в
  `docs/workflow.md`.

### Modified Capabilities
- none (`openspec/specs/` порожній).

## Invariants (AGENTS.md)

- `hardware-configuration.nix` — не чіпається.
- Тема не змінює хост — не зачеплено; змінюється лише текст warning у
  `themes/contract.nix`, логіка ролей та сама.
- Кожна тема проходить `dangonix check` — gate лишається, у ньому міняється
  тільки крок `docs` (лише посилання); останній таск — повний `dangonix check`.
- Жодна клавіша не прибирається й не перебиндовується — `tests/binds/` не
  чіпається, `scripts/closure-diff --names HEAD` має показати відсутність змін
  у closure хоста й тем (крім можливого тексту warning — він не в closure).
- `dangonix.look` / appearance — не зачеплено.
- Experimental-теми й роль-warnings — правило лишається, змінюється лише
  формулювання («until Caelestia meets the contract»).
- Noctalia `settings.toml` — не зачеплено.
- `state.json`, `tests/binds/` — не чіпаються.
- `.claude/settings.json` і `.codex/rules/dangonix.rules` «лише разом»: Bash-
  правила Claude не змінюються (там `allow: Bash`), у Codex прибираються allow-
  правила для видалених скриптів — еквівалента в Claude немає; Stop-хук
  прибирається в обох (`settings.json` — ручний крок GM).

## User-visible changes

- Клавіші, застосунки, вигляд, сервіси: none.
- `dangonix`: none у командах; `dangonix check` більше не читає
  `docs/tasks.md` (OpenSpec валідує CI); warning Caelestia інакше
  сформульований.
- Статуслайн Claude Code той самий, але більше не пише
  `~/.cache/dangonix/claude-usage.json`.
- Новий тег `campaign-I-archive`.
- Зникає пакет `.#campaign-tui` і скрипти `scripts/campaign*`, `quest-*`,
  `agent`, `review`, `trace`.
- Агент більше не блокується Stop-хуком без запису в журналі.

## Impact

- Код: `lib/checks.nix`, `lib/repo-apps.nix`, `flake.nix`, `lib/settings.nix`,
  `lib/dangonix/*`, `themes/contract.nix`, `scripts/*`, `tests/trace/`.
- Агенти: `AGENTS.md`, `.agents/`, `.claude/` (ручні кроки), `.codex/`.
- CI: `.github/workflows/ci.yml`; новий job тягне `@fission-ai/openspec` з
  npm registry на раннері.
- Документи: `README.md`, `docs/*`.
