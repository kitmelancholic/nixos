# Design: seed-theme-specs

## Context

Мотивація — proposal.md, «Why». Що визначає підхід:

- `openspec/specs/` має лише `agent-workflow` (англ., вимоги з SHALL,
  сценарії WHEN/THEN). Нові специфікації пишуться в тому ж форматі.
- Що вже перевіряється автоматично:
  - checks у `lib/checks.nix`: `registry`, `targets`, `binds-fixture`,
    `providers`, `bindings`, `executables`, `noctalia-runtime-keys`, `host`,
    `home-<id>`, `hyprland-<id>`;
  - assertions і warnings теми (`themes/contract.nix:219`, `:231`).
- Caelestia — experimental: зараз не заповнює жодної з 20 обов'язкових
  ролей (`nix eval .#homeConfigurations.kit-caelestia.config.dangonix.rolesMissing`)
  і вимикає бінди ядра (`coreBinds = false`). Специфікації описують це як є.
- `docs/design.md` подекуди розходиться з кодом (backlog, «Розбіжності
  design ↔ код»). Специфікації фіксують код.
- `scripts/closure-diff` у sandbox не працює (`git worktree add` →
  `.git/worktrees` RO), тож звірку closure робить GM.
- `scripts/lint-docs` перевіряє відносні посилання також в
  `openspec/**/*.md`. Специфікації не містять Markdown-посилань.

## Goals / Non-Goals

**Goals:**
- Для кожної вимоги вказано, що її перевіряє (нижче, «Карта перевірок»).
  Вимоги, які спираються лише на код, винесені в backlog з назвою можливої
  перевірки, а не прикриті вигаданим тестом.
- `openspec validate --all --strict` проходить; closure не змінюється.

**Non-Goals:**
- `dangonix-cli` і `dangonix-transactions`: наступні зміни засіву (D2).
- Паритет тем (Caelestia за контрактом, `experimental` без послаблень): зміна
  `theme-parity` з backlog.
- Вирішувати розбіжності design ↔ код або правити `docs/design.md`.
- Нові тести чи checks.
- Hyprland-налаштування поза біндами, `dangonix doctor`, хост (`hosts/`).

## Decisions

### D1. Специфікації описують поточний код
Вимога пишеться з того, що код робить і що перевіряється, з повідомленнями
помилок дослівно (їх можна шукати grep'ом). Тому вимога «Required roles
depend on the theme status» фіксує послаблення для experimental, хоча GM
вирішив його прибрати: зміна `theme-parity` зробить це дельтою MODIFIED над
цією базою. Відкинуто: одразу писати цільову поведінку. Тоді check для
Caelestia впав би, і засів мусив би міняти код.

### D2. Засів трьома змінами
Порахована кількість: `theme-contract` 10, `keybindings` 4, `dangonix-cli` 8,
`dangonix-transactions` 10, разом 32. GM обрав три зміни, кожна з окремими
validate, рев'ю, apply і archive:
1. `seed-theme-specs` (ця): `theme-contract` + `keybindings` (14). Статичні
   вимоги, їх перевіряють лише checks; бінди посилаються на ролі
   контракту; від цієї бази залежить `theme-parity`.
2. `seed-cli-spec`: `dangonix-cli` (8). Задає JSON-конверт і коди виходу, на
   які спирається наступна.
3. `seed-transaction-specs`: `dangonix-transactions` (10). Єдина, що
   спирається на VM-тест; її звірка — `dangonix check --vm`.

Чернетки 2 і 3 є з першої версії цієї пропозиції. Кожна наступна зміна
звіряє їх з кодом заново, бо код може змінитися.

### D3. Межі capabilities
- `theme-contract` об'єднує реєстр, ролі, look і «тема не змінює хост»: усе
  це відповідь на питання «що мусить тема». Окремий `theme-registry` вийшов
  би з двох вимог і без власної поведінки.
- `keybindings` окремо від контракту: у біндів своє правило (фікстура, «жодна
  клавіша не зникає») і свій інваріант в AGENTS.md, і Caelestia живе з ним
  поза контрактом (`coreBinds = false`).
- Runtime-ключі Noctalia — у `theme-contract`: одна вимога, і вона про те, як
  тема співіснує з декларацією.
- Жодна тема не є еталоном. Вимоги говорять про «кожну тему реєстру».
  Конкретні теми з'являються лише там, де код чинить по-різному
  (experimental, `coreBinds = false`, runtime-ключі Noctalia).
- Назви — плоскі kebab-case, як `agent-workflow`.

### D4. Мова і форма
Специфікації англійською, як `agent-workflow` і код; proposal, design і
tasks — українською. Опис кожної вимоги до 500 символів, одна поведінка на
вимогу; приклади — у сценаріях.

### D5. Види опори
- **check** — derivation чи assertion, яку запускає `dangonix check`
  (`--fast` ловить assertions і помилки evaluation, повний — збірки).
- **фікстура** — `tests/binds/<id>.json` через `binds-fixture`.
- **код** — поведінка явно в коді, але жоден тест її не ламає. Такі вимоги
  йдуть у backlog («Перевірки для вимог „лише код“»).

## Карта перевірок

### theme-contract

| Вимога | Що перевіряє |
|---|---|
| Registry entries are valid | check `registry` (`lib/checks.nix:67`) |
| Every theme has a home target | check `targets` (`lib/checks.nix:90`) |
| Required roles depend on the theme status | assertions і warning теми (`themes/contract.nix:219`, `:231`); ловить `dangonix check --fast` (eval `home-<id>`); warning Caelestia видно в кожному `check` |
| An exclusive role has exactly one provider | check `providers` (`lib/checks.nix:174`) + assertions теми з тим самим текстом |
| Role commands are executable | check `executables` (`lib/checks.nix:230`) |
| Every theme declares its appearance | опція без default (`home/look.nix:8`): eval `home-<id>` у `check --fast` |
| A fixed appearance is written for apps | **код** (`home/look.nix:66`, `:72`) → backlog, check `look` |
| A theme never changes the host | **код**: хост бере з `state.json` лише `foundry` (`lib/settings.nix:8`), не імпортує `themes/`; `nixosConfiguration` у `flake.nix` не отримує `profileRegistry` → backlog, check `host-theme-independent` |
| Every theme builds and its Hyprland config verifies | checks `home-<id>`, `hyprland-<id>` (`lib/checks.nix:375`), `host` (`:479`) |
| Noctalia runtime settings change only named keys | check `noctalia-runtime-keys` (`lib/checks.nix:414`) |

### keybindings

| Вимога | Що перевіряє |
|---|---|
| Core binds call the theme's roles | фікстура кожної теми, що вмикає бінди ядра (дії ролей у `tests/binds/<id>.json`); частина «role key is bound» — check `bindings`; `coreBinds = false` — код (`home/hyprland/binds.nix:123`). Сценарій «Optional role left empty» — **код** (`home/hyprland/binds.nix:113`): жодна тема з біндами ядра зараз не лишає опційну роль порожньою → backlog, check `binds-empty-role` |
| The bind fixture is frozen | check `binds-fixture` (`lib/checks.nix:148`) для кожної теми реєстру |
| Resolved keys are unique | check `bindings` (`lib/checks.nix:203`) |
| Core binds are described and present | check `bindings` |

## Risks / Trade-offs

- [Специфікація розходиться з кодом у деталі, яку я неправильно прочитав] →
  Розділи 2–3 tasks звіряють кожну вимогу з кодом і перевіркою з карти; при
  розбіжності правиться специфікація, не код.
- [Повідомлення помилок дослівно в сценаріях застаріють, коли текст у коді
  зміниться] → Це навмисно: зміна тексту стає видимою зміною поведінки, яку
  наступна зміна оформлює дельтою MODIFIED.
- [Специфікація закріплює послаблення experimental, яке GM хоче прибрати] →
  `theme-parity` стоїть у backlog одразу за засівом і змінить цю вимогу
  дельтою.
- [closure-diff агент не запускає (sandbox)] → Ручний крок GM у tasks; код не
  змінюється, тож очікуваний результат — порожній список.

## Migration Plan

Немає: код не змінюється. Після archive специфікації переходять в
`openspec/specs/<capability>/spec.md`; відкат — `git revert` комітів зміни.
