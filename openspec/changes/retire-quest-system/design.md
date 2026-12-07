# Design: retire-quest-system

## Context

Мотивація — proposal.md «Why». Стан, що визначає підхід:

- `dangonix check` (`lib/dangonix/dangonix.sh`, `cmd_check`) у кожному режимі
  запускає `check_step docs scripts/lint-docs`; `lint-docs` крім посилань
  вимагає неперервні `## c1qNN` у `docs/tasks.md` з `meta:` і `**Commit.**`.
  Тож `docs/tasks.md` не можна видалити раніше за переписування `lint-docs`.
- `scripts/context-watch` читає `.agents/models.md`; `scripts/agent`
  (єдиний, хто ставить `DANGONIX_TIER` і `CLAUDE_CODE_AUTO_COMPACT_WINDOW`)
  теж. Видалення таблиці без зміни скрипта мовчки вимкне хук.
- Stop-хук `scripts/quest-stop` прописаний у `.claude/settings.json` (агентові
  недоступний: sandbox RO) і `.codex/hooks.json` (доступний). Якщо видалити
  скрипт раніше, ніж GM прибере хук у Claude, кожна зупинка сесії дасть
  помилку хука.
- `.claude/skills/` теж RO: симлінк `.claude/skills/quest` прибирає GM.
  `scripts/hooks/**` заборонений правилом `Edit(**/scripts/hooks/**)`.
- `openspec` є лише в `home/packages.nix` (2.2.0 з unstable); CI-раннер
  Ubuntu має Node і `npx`, а Nix-пісочниця checks — без мережі.
- `scripts/hooks/ref-guard` усередині агента дозволяє лише `redesign`,
  `v*`, `c<N>r<N>`, `redesign-baseline`, `last-multi-theme`: тег
  `campaign-I-archive` агент поставити не може.
- `git worktree add` у sandbox Claude падає (`.git/worktrees` RO), тож
  правило «тимчасовий worktree» з `docs/tasks.md` у нинішній пісочниці не
  виконується.
- `lint-commits` уже приймає scope `[a-z0-9-]+`, тобто ім'я зміни.

## Goals / Non-Goals

**Goals:**
- Жоден крок gate, хук чи CI не залежить від квест-файлів.
- Живі правила з `docs/tasks.md` не губляться (`docs/workflow.md`).
- Кожен коміт окремо проходить `dangonix check --fast`.
- Закриття хоста й тем не змінюється, крім очікуваного `~dangonix`
  (див. Risks).

**Non-Goals:**
- Засів `openspec/specs/` базовими специфікаціями (окрема зміна; тут лише
  рядок у backlog).
- Чистка застарілих правил `.codex/rules` поза квестами (`scripts/check`,
  `just`, `kit-profile`, `kit-theme`, `foundry*`) — рядок у backlog.
- Зміни в `.campaign/` (локальні дані GM), `state.json`, `tests/binds/`,
  `hardware-configuration.nix`.
- Переписування історії чи тегів (`c1r*` лишаються).

## Decisions

### D1. Історичні документи кампанії
- **A (обрано): тег, потім видалити** `docs/{tasks,progress,remake,need-review,pre-historic-state}.md`.
  Тег `campaign-I-archive` ставиться на останній коміт, де документи ще є
  (батьківський коміту, що їх видаляє). Ref-guard не пускає агента, тож
  агент записує SHA цього коміту, а тег ставить GM:
  `git tag -a campaign-I-archive <sha> -m 'Campaign I documents'` — той самий
  коміт, хоч тег і з'являється після видалення. README отримує рядок
  «Кампанія I (квести, журнал, точка відліку): тег `campaign-I-archive`, напр.
  `git show campaign-I-archive:docs/remake.md`». Посилання в `design.md`,
  `vision.md`, `backlog.md` замінюються тим самим вказівником (текстом, не
  Markdown-посиланням, щоб `lint-docs` не шукав файл).
- B: перенести в `docs/archive/`. Мінус: 1900+ рядків, які `lint-docs`
  мусить перевіряти на посилання (`progress.md` і `tasks.md` посилаються на
  видалені скрипти й файли), і які агенти знаходять grep'ом і плутають з
  чинними правилами.
- `docs/progress.md` як журнал: **видалити**. Журнал змін тепер — архів
  OpenSpec (`openspec/changes/archive/<дата>-<ім'я>/`) плюс git log. Правило
  AGENTS.md «Add to docs/progress.md with Edit» зникає.
- `docs/workflow.md` (англ., для агентів) отримує прозою: цикл OpenSpec і
  backlog, gate (`dangonix check`, CI jobs `commits` і `openspec`), хуки
  агентів (`context-watch`, без Stop-хука), scratch-копію, «lock only drops»,
  захищені файли → ручний крок GM, читання поза checkout через
  `nix eval --raw …outPath`, фікстури як Nix check, wrapper-імена
  `closure-diff --names`, формат `blocked:`. У spec лишаються тільки правила,
  які можна перевірити. Опис `diff`-режимів, tiers і `meta:` не переноситься.

### D2. Як агент повідомляє про блокування
- **A (рекомендовано):** рядок під поточним таском у `tasks.md` зміни:
  `  - blocked: permission|decision|network|context — <рядок помилки або питання>`;
  таск лишається `[ ]`, нічого не комітиться (часткова робота не пройде
  gate), агент зупиняється й повторює рядок у фінальному повідомленні.
  Наступна сесія бачить блок у `openspec status`/`tasks.md`.
- B: окремий розділ `## Blocked` наприкінці `tasks.md`. Мінус: відірваний від
  таску контекст.
- C: тільки повідомлення в чаті. Мінус: губиться між сесіями і між Claude і
  Codex.
- Правило AGENTS.md про sandbox-помилку `nix` лишається по суті («не
  повторювати, не обходити»), але пише `blocked: permission — …`.

### D3. Scope комітів
- **Рекомендовано:** `<type>(<change-name>)[!]: …` для комітів зміни
  (`feat(retire-quest-system): …`); поза зміною — звичайний scope (`docs: …`,
  `fix(scripts): …`). `lint-commits`: змінюється лише коментар-джерело
  правила (`docs/tasks.md` → `AGENTS.md`, розділ Git).
- Відкинуто: перевіряти, що scope — ім'я існуючої зміни (`openspec/changes/`
  чи архів). Ускладнює хук `commit-msg` (недоступний агенту) заради малої
  користі.

### D4. `context-watch`
- **A (обрано): лишити, загальний, один поріг.** `warn=${DANGONIX_CTX_WARN:-150000}`,
  `hard=${DANGONIX_CTX_HARD:-200000}` для будь-якої моделі; модель більше не
  визначається, таблиць немає. Нечислове значення — хук мовчить (exit 0).
  Тексти: warn — «stop exploring, finish the current task»; hard — «finish if
  `dangonix check` is one step away, otherwise record `blocked: context` under
  the task and stop». `.claude/settings.json` не змінюється (PostToolUse-хук
  той самий).
- Відкинуто: пороги за сімейством моделі (зайва таблиця для однієї людини);
  прибрати хук разом з `models.md` (ручний крок GM, і зникає корисне
  попередження в довгих apply-сесіях).
- Колонка `compact` зникає разом зі `scripts/agent`; інтерактивні сесії її
  не використовували.

### D5. Gate для документів і специфікацій
- `scripts/lint-docs` → лише перевірка відносних посилань; до списку файлів
  додається `openspec/**/*.md` (крім `openspec/changes/archive/`, де шляхи
  відносні до старого місця). OpenSpec не валідує.
- **Обрано:** окремий CI job `openspec` (без `needs`, без Nix):
  `actions/checkout`, далі `npx --yes @fission-ai/openspec@2.2.0 validate --all --strict --no-interactive`
  з `OPENSPEC_TELEMETRY=0`. Версія закріплена під ту, що в `home/packages.nix`,
  щоб CI і локальний `openspec` поводились однаково; `--all` і
  `--no-interactive` — бо без імені елемента CLI інакше питає. Локально те
  саме — `openspec validate --all --strict` (рядок у `docs/workflow.md`).
- Відкинуто: flake check (Nix-пісочниця без мережі, нова залежність
  `checks.nix` від `pkgsUnstable`) і крок у `dangonix check`.

### D6. CI
- **Рекомендовано:** job `oracle` → job `commits`: той самий розрахунок
  `BEFORE`/`AFTER`, далі `scripts/lint-commits "$BEFORE..$AFTER"`. Commit-lint
  зараз робить лише локальний хук `commit-msg`, а він мовчить поза агентом.
- B: просто прибрати `oracle`. Простіше, але CI тоді не бачить комітів GM.
- Коментар у шапці `ci.yml` (`docs/remake.md`) → нейтральний.

### D7. Тестові копії замість `.campaign/wt-*`
- **Рекомендовано:** `.worktrees/<name>/` (gitignored) як експорт дерева:
  `rev=$(git stash create); git archive "${rev:-HEAD}" | tar -x -C .worktrees/<name>`,
  оцінка через `path:./.worktrees/<name>#…`; прибирання — `rm -r
  .worktrees/<name>`. Не потребує запису в `.git/worktrees`, тож працює в
  sandbox Claude і Codex. `git worktree add` лишається допустимим там, де
  дозволений. Опис — у `docs/workflow.md`, AGENTS.md посилається.
- `.gitignore`: додати `/.worktrees/`; `/.campaign/` лишити з коментарем
  «legacy: campaign I logs, kept until the GM moves them» — інакше 13 МБ
  логів стануть untracked і ризикують потрапити в `git add`.

### D8. `.campaign/` (локальні дані GM)
- Не видаляється й не комітиться. **Рекомендовано:** GM переносить каталог
  поза checkout (`mv .campaign ~/archive/dangonix-campaign-I`), після чого
  наступна дрібна зміна прибирає рядок `/.campaign/` з `.gitignore`.
  `.campaign/wt-c1q22` — залишок worktree, git про нього вже не знає.
- `lessons.md` (11 рядків): загальні уроки вже в AGENTS.md (стоп на sandbox-
  помилці, `tail -n 40`, greeter-vm лише для SDDM/PAM/thyx); решта про
  `leaves=`/`meta:`/квест-розділи — неактуальні. Переносити нічого.
- Альтернатива: `tar --zstd -cf ~/archive/campaign-I.tar.zst .campaign`.

### D9. Тексти «campaign II» у коді
- `themes/contract.nix`: warning «tolerated until campaign II» → «tolerated
  while the theme is experimental (docs/backlog.md)»; коментар у шапці так
  само. Логіка не змінюється.
- `lib/settings.nix`, `dangonix.sh:1284`: «several instances arrive in
  campaign II» → «several instances are not supported yet (docs/backlog.md)».
- Коментарі `dangonix.sh:20,269`, `default.nix:73`, `commands.nix:7` →
  «until … (docs/backlog.md)» без кампанії.

### D10. Ручні кроки GM (RO для агента)
Збираються в розділ 1 `tasks.md` з точними командами; агент перевіряє їх
перед кроками, що від них залежать, і пише `blocked: permission`, якщо ні:
- `.claude/settings.json`: прибрати блок `"Stop"` (вирізати `"Stop": [ … ]`
  разом з комою перед ним).
- `git rm .claude/skills/quest`.
- `scripts/hooks/ref-guard` (рекомендовано, не обов'язково): коментар без
  кампанії і без `refs/tags/c[0-9]*r[0-9]*` у дозволених refs (агент більше
  не ставить `c1rN`). Якщо хуки в `.git/hooks` — копії, а не симлінки,
  перевстановити.
- Тег `campaign-I-archive` на SHA, який агент наводить у підсумку (D1).
- Зроблені GM зміни (1.2, 1.3) агент комітить разом із групою 5,
  явно називаючи `.claude/settings.json` і `.claude/skills/quest`.

### D11. `claude-statusline`
- Прибрати запис `~/.cache/dangonix/claude-usage.json` (його читав лише
  `campaign-tui`); скрипт лише друкує модель і квоти 5h/7d. Наявний файл кешу
  в `$HOME` агент не чіпає (поза checkout) — GM може видалити його вручну.

## Risks / Trade-offs

- [`~dangonix` у closure] Зміна коментарів і тексту помилки в `dangonix.sh`
  змінює пакет `dangonix` (і похідні файли home). → Очікувано; у підсумку
  apply `closure-diff --names` має показати лише `dangonix`-листки. Якщо
  треба нуль змін — лишити коментарі `dangonix.sh` (але текст помилки 1284
  видимий, його варто змінити).
- [CI job `openspec` не перевірити локально] Агент не пушить, а npm registry
  поза allowlist sandbox. → Локально той самий набір перевіряє
  `openspec validate --all --strict` (2.2.0); job перевіряється на першому
  push GM. Якщо пакет на npm зветься інакше, job впаде одразу й помітно.
- [Тег після видалення] Тег ставить GM, тож між комітом і тегом README
  вказує на тег, якого ще немає. → SHA і команда — у підсумку apply;
  `git show <sha>:docs/remake.md` працює і до тегу.
- [`path:` flake у підкаталозі] `nix eval path:./.worktrees/x#…` має
  ігнорувати зовнішній git. → Таск перевіряє на `nix eval … .#checks` до
  запису правила; інакше правило лишає `git worktree add` і позначає, що в
  sandbox Claude він недоступний.
- [Порядок] `lint-docs` вимагає `docs/tasks.md`, Stop-хук Claude вимагає
  `scripts/quest-stop`. → Gate переписується першим, скрипт видаляється лише
  після ручного кроку GM.
- [Втрата знань] Видалені документи містять обґрунтування. → Тег
  `campaign-I-archive` і вказівник у README; `design.md` лишається цільовою
  архітектурою.

## Migration Plan

Коміти на `redesign` у порядку tasks.md, кожен — `dangonix check --fast`.
Відкат — `git revert` відповідних комітів (історія не переписується).
Після apply — `openspec archive retire-quest-system`, що створить
`openspec/specs/agent-workflow/spec.md`.
