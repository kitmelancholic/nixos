# Design: seed-cli-spec

## Context

Мотивація — proposal.md, «Why». Що визначає підхід:

- Форма й правила засіву ті самі, що в archive `2026-12-07-seed-theme-specs`
  (D1 «специфікації описують поточний код», D4 мова й форма, D5 види опори).
  Тут вони не повторюються.
- CLI: `lib/dangonix/commands.nix` (таблиця, 24 рядки),
  `lib/dangonix/default.nix` (assertions таблиці, конфіг, completions),
  `lib/dangonix/dangonix.sh` (диспетчер, конверт, `--dry`, транзакції),
  `lib/dangonix/completions.nix` (fish).
- Що вже перевіряється автоматично:
  - check `commands` (`lib/checks.nix:246`–`373`): поля рядків, `cmd_<id>`,
    `--dry` через `planned`, правила агентів в обох файлах;
  - assertions `lib/dangonix/default.nix:23`–`33`: відомий effect, `allow`
    лише для read, унікальні id;
  - VM-тест `dangonix-vm` (`tests/dangonix-vm/default.nix`, через
    `dangonix check --vm`): конверт (`ok`, `steps`, `failedStep`,
    `recovered`), коди 0, 1, 4;
  - completions збираються з `fish --no-execute` і входять у home кожної
    теми (`home/dangonix.nix:24`), тож ламаються в `home-<id>`.
- Кожне повідомлення в сценаріях звірене з виводом `dangonix` під час
  пропозиції (usage-помилки, `help`, `--json version`). `usage` дописує до
  повідомлення ` (see: dangonix help[ <command>])`; сценарії цитують
  повідомлення без цього хвоста, де він не важливий.
- Розбіжності design ↔ код щодо CLI вже в backlog (check 7, режими `check`,
  вивід, відсутні команди, `--metered-ok`, `foundry upgrade`).

## Goals / Non-Goals

**Goals:**
- Для кожної вимоги вказано, що її перевіряє (нижче, «Карта перевірок»);
  вимоги «лише код» мають рядок у backlog з назвою можливої перевірки.
- `openspec validate --all --strict` проходить; closure не змінюється.

**Non-Goals:**
- Транзакції: lock, scope, snapshot, відновлення, журнал, `confirm`
  (y/N / `--yes`) незворотних кроків, порядок хост → home, `theme`,
  `update`, preflight — `seed-transaction-specs`.
- Поведінка окремих read-команд (`status`, `doctor`, `version`, `history`,
  `foundry *`, `firmware`): їхні поля `data` не фіксуються. Специфікація
  описує спільний контракт, а не кожну команду.
- Вирішувати розбіжності design ↔ код, нові тести чи checks.

## Decisions

### D1. Одна capability `dangonix-cli`, 8 вимог
Межа: усе, що однакове для кожної команди (таблиця, граматика, результат,
коди, `--dry`, дозволи), плюс `check`, бо це hard gate кожної зміни й
дозволена агентам команда. Транзакції окремо: їхня опора — VM-тест і
власні інваріанти. Відкинуто: окрема `agent-permissions` — одна вимога, яка
виводиться з поля `agent` таблиці.

### D2. Код виходу 3 і поля мутацій — тут, механіка — у транзакціях
Вимога «Exit codes» перелічує 0–4, а «Every command prints one result» —
поля `steps`, `failedStep`, `recovered`, `reversible`, бо це контракт
виводу, на який спираються агенти. Коли 3 виникає і що таке «recovered»,
описує `seed-transaction-specs`.

### D3. `check --docs` описується, хоча design його не має
Режим є в коді, у таблиці (`flags`) і в completions; розбіжність уже в
backlog. За D1 засіву специфікація фіксує код.

### D4. `--dry` на read-командах ігнорується
Так працює код (read-команди не викликають `planned`): `dangonix --dry
check` справді запускає check. Дозвіл `Bash(dangonix --dry *)` від цього
безпечний, бо всі read-команди агентам і так дозволені. Вимога фіксує це
явно, щоб зміна поведінки стала дельтою.

## Карта перевірок

| Вимога | Що перевіряє |
|---|---|
| The command table defines every command | check `commands` (`cmd_<id>`, поля) + assertions `lib/dangonix/default.nix` (id, effect) |
| Help, completions and the command list come from the table | completions: збірка в `home-<id>` (`fish --no-execute`); help і `commands` — **код** (`dangonix.sh` `cmd_help`, `cmd_commands`) → backlog, check `cli-usage` |
| Global flags precede the command | **код** (`dangonix.sh`, main, `need_flake`) → backlog, check `cli-usage` (рядок уже є) |
| Every command prints one result | VM-тест `dangonix-vm` (конверт мутацій: `ok`, `steps`, `failedStep`, `recovered`); конверт read-команд і stderr — **код** → backlog, check `cli-usage` |
| Exit codes | VM-тест: 0, 1, 4; 2 і 3 — **код** → backlog (рядок уже є: `cli-usage`; 3 — VM subtest у `seed-transaction-specs`) |
| Every mutating command plans under --dry | check `commands` (`implementsDry`); «змінює нічого» — **код** → backlog, check `cli-dry` (рядок уже є) |
| Agent permissions follow the table | check `commands` (обидва файли правил) + assertion `default.nix` (`allow` лише read) |
| check has four modes | щоденне використання (`check --fast`, `check`, `check --vm` у Loop); падіння кроку — **код** → backlog, негативний тест (рядок уже є) |

## Risks / Trade-offs

- [Повідомлення в сценаріях застаріють, коли текст у коді зміниться] →
  Навмисно (як у `seed-theme-specs`): зміна тексту — зміна поведінки, яку
  наступна зміна оформлює дельтою.
- [Встановлений `dangonix`, яким звірено повідомлення, може відставати від
  коду в репо] → Таски звіряють тексти `git grep -nF` з
  `lib/dangonix/dangonix.sh`, а виклики — через `nix run . --`.
- [closure-diff агент не запускає (sandbox)] → Ручний крок GM у tasks; код не
  змінюється, очікуваний результат — порожній список.

## Migration Plan

Немає: код не змінюється. Після archive специфікація переходить в
`openspec/specs/dangonix-cli/spec.md`; відкат — `git revert` комітів зміни.
