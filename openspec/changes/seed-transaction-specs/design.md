# Design: seed-transaction-specs

## Context

Мотивація — proposal.md, «Why». Що визначає підхід:

- Форма й правила базових специфікацій ті самі, що в archive `2026-12-07-seed-theme-specs`
  (D1 «специфікації описують поточний код», D4 мова й форма, D5 види опори)
  і `2026-12-07-seed-cli-spec`. Тут вони не повторюються.
- Чернетки цієї специфікації з першої версії `seed-theme-specs` у git немає
  (не комітилась), тож вимоги написано з коду заново; кількість, 10, та сама.
- Код: `lib/dangonix/dangonix.sh`, розділ «transactions» (`execute`,
  `tx_begin`, `tx_end`, `journal_write`, `restore_files`, `recover`,
  `on_exit`, `step_*`), `enter_scope`, `confirm`, `confirm_plan`, і команди
  `cmd_switch`, `cmd_update`, `cmd_theme_set`, `cmd_foundry_*`,
  `cmd_firmware_update`.
- Хто транзакція: `execute` викликають рядки з effect `state` або `host`
  (`switch`, `update`, `theme-set`, `foundry-import|upgrade|add|remove`,
  `firmware-update`). `runtime` (`foundry start|stop|restart|open`) викликає
  `run_step` напряму: без lock, scope і журналу.
  `foundry import` і `firmware update` — транзакції без кроку `snapshot`,
  тож їхній збій не відновлюється (`recovered` null), але lock і журнал є.
- Що вже перевіряється автоматично: VM-тест `dangonix-vm`
  (`tests/dangonix-vm/default.nix`, `dangonix check --vm`), фікстура — малий
  хост і home на тому ж nixpkgs, варіанти ламають активацію навмисно:
  - «Install the fixture» і subtest 1: хост раніше за home, новий хост
    активний;
  - 2: збій `activate-host` у `foundry remove` → exit 1, `recovered`, світ
    (`world()`: система, профіль, home, sha256 `state.json` і `flake.lock`)
    той самий, рядок журналу;
  - 3: збій `activate-home` після зміненого хоста → хост назад, файлів нової
    home немає;
  - 4: друга мутація під час повільного build → exit 4 `another dangonix run
    holds`;
  - 5: зупинка unit'а, з якого запущено `theme` → транзакція доходить у
    scope, журнал `ok`, scope прибрано.
  Фікстура має ZIP Foundry в store, тож preflight щоразу проходить —
  успішний шлях, не відмову.
- Розбіжності design ↔ код щодо транзакцій, уже відомі: клас «проста
  мутація» і `rollback` (backlog, «Команди з design, яких немає»),
  `--metered-ok`. Design §5 snapshot'ить `flake.lock` «для update», код —
  у кожній транзакції: код ширший і гарантію design виконує, тому це не
  розбіжність.

## Goals / Non-Goals

**Goals:**
- Для кожної вимоги вказано, що її перевіряє (нижче, «Карта перевірок»);
  вимоги «лише код» мають рядок у backlog з назвою можливої перевірки.
- `openspec validate --all --strict` проходить; closure не змінюється;
  `dangonix check --vm` зелений (звірка вимог з VM-опорою).

**Non-Goals:**
- Конверт, коди виходу як контракт, `--dry`, дозволи агентів —
  `dangonix-cli`.
- Поведінка read-команд (`history` — лише те, що читає журнал), поля
  `data` мутацій поза названими в сценаріях, аргументи `foundry add|upgrade`
  (`--port`, `--backed-up`, major-версія).
- Side effects, яких відновлення не обіцяє (перезапущені сервіси, записані
  файли, runtime-ключі Noctalia): design §5 «Best effort»; специфікація
  обіцяє лише профілі й два файли.
- Вирішувати розбіжності, нові тести чи VM subtests.

## Decisions

### D1. Одна capability `dangonix-transactions`, 10 вимог
Межа: усе, що робить `execute` і кроки, плюс дві команди, чиї гарантії
стоять в інваріантах (`theme` не чіпає хост, `update` не switch'ить), і
preflight, бо він крос-командний. Окремі команди Foundry не мають вимог:
їхня транзакційна частина — preflight, підтвердження й загальний порядок.
Відкинуто: окрема `foundry-lifecycle` — без `foundry share` і кількох
інстансів вона вийшла б з половини вимоги.

### D2. Відновлення й exit 3 — дві вимоги
«Recovered» — гарантія, яку перевіряє VM (subtests 2, 3); exit 3 — шлях, якого
жоден тест не бачить, і його зміна (наприклад, `rollback`) буде окремою
дельтою. Разом вони перевищили б 500 символів опису.

### D3. Аварійний вихід описано як «exits unexpectedly»
`on_exit` повертає лише файли, не generations, і без журналу. Вимога каже,
що файли повертаються й тоді; про generations при аварійному виході не
обіцяє нічого — так працює код.

### D4. Повідомлення без хвоста `(log: <path>)`
Усередині транзакції `fail` дописує ` (log: ~/.local/state/dangonix/last.log)`.
Сценарії цитують повідомлення без нього, як `dangonix-cli` без
` (see: dangonix help …)`.

## Карта перевірок

| Вимога | Що перевіряє |
|---|---|
| State and host commands run as one locked transaction | VM subtest 4 (lock); чужий користувач і `runtime` без lock — **код** (`tx_begin`, `cmd_foundry_runtime`) → backlog (рядок про preflight/чужого користувача вже є) |
| A transaction outlives its caller | VM subtest 5; без user manager — **код** (`enter_scope`) → backlog, новий рядок |
| A failed transaction is recovered from its snapshot | VM subtests 2, 3 (`world()` до й після); `recovered` null до snapshot і аварійний вихід — **код** (`fail`, `on_exit`) |
| A failed recovery exits 3 with the commands to finish by hand | **код** (`recover`, `fail`) → backlog (рядок уже є) |
| Transaction steps run in a fixed order | VM «Install» і subtest 1 (хост раніше за home); `skipped` і збій build — **код** → backlog (рядки вже є) |
| Every transaction writes one journal line | VM subtests 2, 5 (останній рядок журналу); збій запису — **код** (`tx_end`) |
| An irreversible step needs a confirmation | **код** (`confirm`, `confirm_plan`) → backlog, новий рядок (VM subtest: `foundry import` без TTY і `--yes` → exit 4) |
| theme touches only home | VM subtests 4, 5 (`theme` успішний); «хост той самий» — **код** → backlog (рядок уже є) |
| update checks and never switches | **код** (`cmd_update`, `step_check`) → backlog (рядок уже є) |
| The Foundry preflight runs wherever the host is built | VM: успішний preflight у кожному `switch`/`foundry remove`; відмова — **код** → backlog (рядок уже є) |

## Risks / Trade-offs

- [Сценарій описує те, чого VM не перевіряє (exit 3, підтвердження), і
  може бути неточним] → Таски звіряють кожен текст `git grep -nF` у
  `dangonix.sh`, а гілки — читанням коду; при розбіжності правиться
  специфікація.
- [`dangonix check --vm` повільний і в sandbox може не запуститися] → Якщо
  падає на sandbox, це `blocked: permission` під таском (AGENTS.md); GM
  запускає вручну.
- [closure-diff агент не запускає (sandbox)] → Ручний крок GM у tasks; код
  не змінюється, очікуваний результат — порожній список.

## Migration Plan

Немає: код не змінюється. Після archive специфікація переходить в
`openspec/specs/dangonix-transactions/spec.md`; відкат — `git revert`
комітів зміни.
