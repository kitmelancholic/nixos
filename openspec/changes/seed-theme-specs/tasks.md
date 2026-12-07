# Tasks

Код не змінюється: таски лише звіряють специфікації з кодом і перевірками
(design.md, «Карта перевірок»). Якщо вимога не збігається з кодом, правиться
дельта-специфікація, не код. Кожен коміт — `<type>(seed-theme-specs): …` на
`redesign`, файли стейджаться явно, `git commit` окремою простою командою,
перед комітом `dangonix check --fast | tail -n 40`. Блокування — рядок
`blocked: <kind> — …` під таском (`docs/workflow.md`).

## 1. Підготовка

- [x] 1.1 Записати `base=$(git rev-parse HEAD)` до першого коміту зміни (для closure-diff у 4.3): `0b95732`. Перевірка: значення наведене в підсумку apply.
- [x] 1.2 Закомітити `openspec/changes/seed-theme-specs/` разом з `docs/backlog.md` як `docs(seed-theme-specs): propose theme and keybinding specs`. Зміни в backlog (вже в робочому дереві, proposal «What Changes»): замість рядка «Засів…» два рядки `seed-cli-spec` і `seed-transaction-specs`, за ними `theme-parity`; розділи «Розбіжності design ↔ код» (13 рядків) і «Перевірки для вимог „лише код“». Перевірка: `git grep -c 'seed-cli-spec\|seed-transaction-specs\|theme-parity' docs/backlog.md` ≥ 3; `openspec validate seed-theme-specs --strict --no-interactive` → valid; `scripts/lint-docs` → ok; `dangonix check --fast` зелений.

## 2. Звірка `theme-contract`

- [x] 2.1 Checks з карти існують. Перевірка: `nix eval --json .#checks.x86_64-linux --apply builtins.attrNames` містить `registry`, `targets`, `providers`, `executables`, `noctalia-runtime-keys`, `host`, а також `home-<id>` і `hyprland-<id>` для кожного id з `nix eval --json .#lib.themes.themes --apply builtins.attrNames`.
- [x] 2.2 Тексти помилок і списки в сценаріях збігаються з кодом дослівно: поля manifest, regex id і `state.json theme … is not in the registry` (`lib/checks.nix`); список обов'язкових ролей, exclusive-ролей, `has no provider`, `a second provider is enabled`, `is not enabled (no user unit wanted by a target)`, текст warning (`themes/contract.nix`); `is not in home-path/bin` (`lib/checks.nix`). Перевірка: `git grep -nF` кожного рядка зі сценаріїв знаходить його в названому файлі.
- [x] 2.3 Послаблення experimental описане так, як працює: `dangonix check --fast 2>&1 | grep 'tolerated while experimental'` друкує рядок кожної experimental-теми з відсутніми ролями, і check зелений. Перевірка: рядки є для тих і лише тих тем, у яких `status = "experimental"` і `rolesMissing` непорожній.
- [x] 2.4 «A theme never changes the host» тримається: `hosts/` і `lib/settings.nix` не читають `themes/`, `profileRegistry` чи `state.theme`. Перевірка: `git grep -nE 'profileRegistry|themes/|state\.theme' -- hosts lib/settings.nix` порожній; у `flake.nix` `nixosConfiguration` має `specialArgs` лише `inputs` і `settings`.
  - Примітка: grep знаходить лише `hosts/nixos/desktop.nix:53` (`share/sddm/themes/thyx`, тема SDDM-грітера, не dangonix): хибний збіг, вимога тримається.
- [x] 2.5 Appearance для кожної теми реєстру: `look.json` (`nix eval --raw .#homeConfigurations.kit-<id>.config.xdg.configFile.\"dangonix/look.json\".text`) має `appearance` теми, а `dconf.settings` має `org/gnome/desktop/interface` тоді й лише тоді, коли appearance не `shell`. Перевірка: для кожного id значення як у сценаріях; інакше виправити специфікацію.
- [x] 2.6 Runtime-ключі Noctalia: поведінка (лише іменовані ключі, створює файл і теки, ідемпотентний, коментарі лишаються) збігається з фікстурами check `noctalia-runtime-keys`. Перевірка: читання `themes/noctalia/runtime-keys.nix` і `lib/checks.nix:414`; розбіжність виправлена в специфікації.

## 3. Звірка `keybindings`

- [x] 3.1 Нормалізація ключів (`mod` → `SUPER`, порядок SUPER, CTRL, ALT, SHIFT, роздільник ` + `) і повідомлення `is bound twice`, `has no description`, `is not bound` збігаються з `lib/checks.nix`. Перевірка: `git grep -nF` кожного тексту.
- [x] 3.2 Фікстура описує те, що генерується, для кожної теми реєстру: `nix eval --raw .#checks.x86_64-linux.binds-fixture.bindsJson | jq -S '.<id>' | diff - <(jq -S . tests/binds/<id>.json)` порожній. Перевірка: diff порожній для кожного id; `git status --porcelain tests/binds` порожній.
- [x] 3.3 Ролі в біндах ядра: для кожної теми з `coreBinds = true` кожна заповнена роль-команда (`dangonix.roles`) має свій бінд у фікстурі, а незаповнена опційна роль — ні; для теми з `coreBinds = false` частина «role key is bound» check `bindings` пропускається (`lib.optionals config.dangonix.hyprland.coreBinds`). Перевірка: читання коду й фікстур; сценарії «Optional role left empty» і «Theme with its own list» відповідають.
  - Примітка: Noctalia (єдина тема з `coreBinds = true`) заповнює всі опційні ролі, тож «Optional role left empty» тримає лише код (`home/hyprland/binds.nix:113`); карта в design.md і backlog («Перевірки для вимог „лише код“») оновлені.
- [x] 3.4 Якщо в розділах 2–3 специфікації змінилися: закомітити `docs(seed-theme-specs): align specs with the code`. Перевірка: `openspec validate seed-theme-specs --strict --no-interactive` → valid; `dangonix check --fast` зелений. Без змін — таск позначити з поміткою «без змін».
  - Специфікації без змін; закомічено звірку (позначки tasks, рядок карти в design.md, рядок backlog) як `docs(seed-theme-specs): record the spec check against the code`.

## 4. Інтеграція

- [x] 4.1 `openspec validate --all --strict --no-interactive` → усе valid (і `agent-workflow`). Перевірка: вивід без помилок.
- [x] 4.2 Код не змінено: `git diff --stat <base>..HEAD -- . ':!openspec' ':!docs/backlog.md'` порожній. Перевірка: порожній вивід.
- [x] 4.3 GM (ручний крок: у sandbox `git worktree add` падає на RO `.git/worktrees`): `scripts/closure-diff --names <base>` з `base` з 1.1. Перевірка: список змінених derivations порожній.
  - GM: `scripts/closure-diff --names 0b95732` — порожній список (лише warning Caelestia).
- [x] 4.4 Повний `dangonix check | tail -n 40`. Перевірка: `check: ok (--full)`.

## Workflow follow-up

- Archive після рев'ю GM: дельти переходять в
  `openspec/specs/{theme-contract,keybindings}/`.
- Далі `seed-cli-spec` (рядок у backlog), потім `seed-transaction-specs`.
