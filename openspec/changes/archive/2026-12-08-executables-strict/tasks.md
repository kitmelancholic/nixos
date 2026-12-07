# Tasks

Кожен коміт — `<type>(executables-strict): …` на `redesign`, файли
стейджаться явно, `git commit` окремою простою командою, перед комітом
`nix fmt` і `dangonix check --fast | tail -n 40`. Блокування — рядок
`blocked: <kind> — …` під таском (`docs/workflow.md`).

## 1. Підготовка

- [x] 1.1 Записати `base=$(git rev-parse HEAD)` до першого коміту зміни. Перевірка: значення в підсумку apply: `b5230e6`.
- [x] 1.2 Прибрати з `docs/backlog.md` рядок «Перевірка 5 (`executables`) не робить `test -x` і приймає будь-який store path.». Закомітити з `openspec/changes/executables-strict/` як `docs(executables-strict): propose a strict executables check`. Перевірка: `openspec validate executables-strict --strict --no-interactive` → valid; `scripts/lint-docs` → ok.

## 2. Код

- [x] 2.1 `lib/checks.nix`, `executables`: `-x` для `home-path/bin/<word>`; для `/nix/store/*` — `[ -x "$word" ]` з повідомленням `theme <id>: role command <word> is not an executable store path` (D1, D2). Перевірка: `nix build .#checks.x86_64-linux.executables` зелений.
- [x] 2.2 Негативні проби тимчасовою правкою `themes/caelestia/roles.nix` (повернути після кожної, `git diff` порожній): `launcher = "${pkgs.hello}/bin/hello"` → зелений; `"${pkgs.hello}/share/info/hello.info"` → червоний з новим повідомленням; `"/nix/store/0000000000000000000000000000000-x/bin/x"` → червоний; `"no-such-program"` → червоний зі старим повідомленням. Перевірка: висновок під таском.
  - `${pkgs.hello}/bin/hello` → зелений; `hello.info` → `role command /nix/store/…-hello-2.12.3/share/info/hello.info is not an executable store path`; літерал `/nix/store/000…-x/bin/x` → те саме повідомлення; `no-such-program` → `role command no-such-program is not in home-path/bin`. `roles.nix` відновлено, `git diff` порожній.
- [x] 2.3 Закомітити: `fix(executables-strict): role commands must be executable`.

## 3. Тексти

- [x] 3.1 `docs/design.md` (перевірка 5) і `docs/themes.md`: виконуваний файл у `home-path/bin` або store path із залежністю (`${pkg}/bin/…`). Перевірка: `scripts/lint-docs` → ok.
- [x] 3.2 Закомітити: `docs(executables-strict): describe the strict executables check`.

## 4. Інтеграція

- [x] 4.1 `openspec validate --all --strict --no-interactive` → усе valid.
- [x] 4.2 drvPath на `<base>` і HEAD: хост `toplevel`, `kit-noctalia.activationPackage`, `kit-caelestia.activationPackage` — ті самі.
- [x] 4.3 Повний `dangonix check | tail -n 40`. Перевірка: `check: ok (--full)`.
