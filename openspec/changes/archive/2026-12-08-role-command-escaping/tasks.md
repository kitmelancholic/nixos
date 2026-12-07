# Tasks

Кожен коміт — `<type>(role-command-escaping): …` на `redesign`, файли
стейджаться явно, `git commit` окремою простою командою, перед комітом
`nix fmt` і `dangonix check --fast | tail -n 40`. Блокування — рядок
`blocked: <kind> — …` під таском (`docs/workflow.md`).

## 1. Підготовка

- [x] 1.1 Записати `base=$(git rev-parse HEAD)` до першого коміту зміни. Перевірка: значення в підсумку apply: `07a6c55`.
- [x] 1.2 Прибрати з `docs/backlog.md` пункт «Команди ролей не екрануються в Lua» («Знахідки судді c1q22») і «Команда ролі не екранується в Lua» («Need review»). Закомітити з `openspec/changes/role-command-escaping/` як `docs(role-command-escaping): propose escaping role commands in Lua`. Перевірка: `openspec validate role-command-escaping --strict --no-interactive` → valid; `scripts/lint-docs` → ok.

## 2. Код

- [x] 2.1 `home/hyprland/lua-helpers.nix`: `luaString = lib.generators.toLua { };` (D2). `home/hyprland/binds.nix`: `exec` будує `hl.dsp.exec_cmd(${luaString command})`, `null` лишається `null`. Перевірка: `nix build .#checks.x86_64-linux.binds-fixture` зелений без правки `tests/binds/`.
- [x] 2.2 `lib/checks.nix`: check `lua-escaping` (D3) — команди `notify-send "a \"b\"" 'c\d'`, `sh -c 'echo $HOME ]] [=['`, рядок з `\n`; Lua 5.4 із заглушкою `hl.dsp.exec_cmd` порівнює отримане з очікуваним з окремого файлу; додати в `checks`. Перевірка: `nix build .#checks.x86_64-linux.lua-escaping` зелений; з тимчасово поверненим старим `exec` (`"${command}"`) — червоний (повернути назад).
  - Зелений; зі старим `execCmd` (`"${command}"`) червоний: `lua: …:14: ')' expected near 'a'`. Дію будує спільний `execCmd` у `lua-helpers.nix` (D2).
- [x] 2.3 Закомітити: `fix(role-command-escaping): role commands reach Hyprland verbatim`.

## 3. Інтеграція

- [x] 3.1 `openspec validate --all --strict --no-interactive` → усе valid.
- [x] 3.2 drvPath на `<base>` і HEAD (`nix eval --raw "git+file://$PWD?rev=<rev>#<attr>.drvPath"`): хост `toplevel`, `kit-noctalia.activationPackage`, `kit-caelestia.activationPackage` — ті самі.
- [x] 3.3 Повний `dangonix check | tail -n 40`. Перевірка: `check: ok (--full)`.
