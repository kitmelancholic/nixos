# Tasks

Кожен коміт — `<type>(cli-output-style): …` на `redesign`, файли стейджаться
явно, `git commit -m … -m "Co-Authored-By: …"` окремою простою командою
(без `cd`, `&&`, `;` і без слів, які блокує `git-guard`), перед комітом
`nix fmt` і `dangonix check --fast 2>&1 | tail -n 40`. Блокування — рядок
`blocked: <kind> — …` під таском (`docs/workflow.md`). Пакет для проб:
`out=$(nix build --no-link --print-out-paths .#dangonix)`; TTY —
`script -qc '<команда>' /dev/null`.

## 1. Підготовка

- [x] 1.1 Записати `base=$(git rev-parse HEAD)` до першого коміту зміни. Перевірка: значення в підсумку apply: `c07796d`.
- [x] 1.2 Прибрати з `docs/backlog.md` рядок «Вивід CLI, зміна `cli-output-style`…»; розбіжність «Вивід CLI» звузити до прогресу nom, рамки підсумку й української мови. Закомітити з `openspec/changes/cli-output-style/` як `docs(cli-output-style): propose the styled CLI output`. Перевірка: `openspec validate cli-output-style --strict --no-interactive` → valid; `scripts/lint-docs` → ok.

## 2. `ui.sh`

- [x] 2.1 Створити `lib/dangonix/ui.sh`: `ui_init` (D2), `ui_step`, `ui_ok`, `ui_warn`, `ui_hint`, `ui_ask`, `ui_err` (D5), `ui_path`, `ui_verb` (D4), `ui_jq` (D3), експорт для дочірніх (D7); `git add`. `default.nix` склеює `ui.sh` перед `dangonix.sh` (D1). Перевірка: `nix build .#dangonix` (shellcheck пакета) проходить.
- [x] 2.2 Проба режимів на зібраному пакеті з тимчасовим викликом `ui_*` через `dangonix help`: пайп, `--json`, `CLAUDECODE=1` і `DANGONIX_AGENT=1` під `script`, `TERM=dumb` під `script` → 0 байтів `\e`; `script` без змінних → є `\e[3`; `NO_COLOR=1` під `script` → є `\e[1m`, немає `\e[3`/`\e[9`; `CLICOLOR_FORCE=1 … | cat` → є `\e`. Перевірка: висновок під таском.
  - Зібраний пакет, копія з `ui_warn`/`ui_step`/кодами stdout після `ui_init`, `TERM=xterm-256color`, без `CLAUDECODE` середовища агента: пайп, `--json`, `CLAUDECODE=1`, `DANGONIX_AGENT=1 CLICOLOR_FORCE=1`, `TERM=dumb` → 0 рядків з escape; TTY → 3 з кольором; `NO_COLOR=1` → 3 з жирним, 0 кольорів; `CLICOLOR_FORCE=1 | cat` → 3, `CLICOLOR_FORCE=0` → 0; stdout TTY + stderr у пайп → stderr без escape.
- [x] 2.3 Закомітити: `feat(cli-output-style): add ui.sh with the styling rules`.

## 3. Вивід команд

- [x] 3.1 `warn`, `log`, `fail`, `usage`, `confirm`, `step_builds` через `ui_*`: `! warning: <text>`, `✗ <message>` + рядок стану + `manual` з номерами + `log:` + `help:` (D5), питання з `?`; `data.error` і конверт без змін. Перевірка: `dangonix --json version extra` дає той самий конверт, що на base (`diff` двох виводів); stderr — `✗ version takes no arguments (see: dangonix help version)` і `nothing changed · exit 2`.
  - `--json version extra` дорівнює base байт-у-байт; stderr `✗ version takes no arguments (see: dangonix help version)` і `nothing changed · exit 2`, на TTY червоний заголовок.
- [x] 3.2 `planned` (плашка `DRY`, кроки з номером і дієсловом), `run_step` (рядок `ui_step` перед кроком), результат мутації (`✓ <команда>`, кроки `✓`/`–`), `recover`/`restore_files` (Restoring, Reverting), `tx_end` (`git -c color.ui=…`), `step_diff` (`nvd --color …`). Перевірка: `$out/bin/dangonix --dry theme noctalia` (з `--flake` на checkout) — перший рядок `DRY dangonix --dry: would`, кроки вирівняні; `--json` того ж виклику дорівнює base.
  - `--dry theme noctalia`: перший рядок `DRY dangonix --dry: would`, дієслова в 10 колонках, на TTY плашка в інверсії; `--json` дорівнює base. Результат мутації (рендер `steps_text` у копії скрипта): `✓ theme: x -> y`, `✓ snapshot  – activate-host`.
- [x] 3.3 Read-команди через `ui_jq`: `status` (мітка, значення, стан, `●`/`○`/`!`, `help: dangonix switch`), `doctor` (`✓`/`!`/`✗`), `history` (`✓`/`✗`), `check` (етапи `Checking <step>`, `✓ check: ok (…)`), `version`, `theme`, `foundry list|status` (`●`/`○`), `firmware` (`↑` для оновлень), `update` (результат), `help`/`commands` (мітки dim). Перевірка: `$out/bin/dangonix status` під `script` має кольори; `| cat` — 0 `\e`; `--json status` дорівнює base.
  - `status`: рядки мітка/значення/стан, `help: dangonix switch`; пайп → 0 `\e`, TTY → 5 рядків з кольором; `--json status` дорівнює base.
- [x] 3.4 Форма eval: `ui_build` для `nix eval` у `--dry switch`, `themes_json` і `nix build` у `step_build` (D6). Перевірка: проба в scratch-копії `.worktrees/eval-probe` з навмисною помилкою в одному `home/*.nix`: `dangonix --flake … --dry switch` → `✗ switch: cannot evaluate the host`, `home/…:L:C`, рядок з `^^^`, `help: dangonix check --fast`; копію видалено, `git status` без змін.
  - Scratch-копія в `$TMPDIR` (`git archive` stash), `dangonix.packag` у `home/dangonix.nix`: `--dry switch --home` → `✗ cannot evaluate the home`, `nothing changed · exit 1`, `error: attribute 'packag' missing`, `home/dangonix.nix:22:21`, рядок з `^^^`, `help: dangonix check --fast`; копію видалено.
- [x] 3.5 Закомітити: `feat(cli-output-style): style every command's output`.

## 4. Check і документи

- [x] 4.1 Check `cli-plain` у `lib/checks.nix` (D8): заглушки, fixture-checkout, таблиця `invocations` на кожен id, три режими без `\e`, контроль `CLICOLOR_FORCE=1`, помилка `<id>: no invocation in cli-plain`. Перевірка: `nix build .#checks.x86_64-linux.cli-plain` проходить; тимчасово прибраний запис `invocations` дає `<id>: no invocation in cli-plain`; тимчасовий `printf '\e[31m'` у `cmd_version` валить check з назвою команди й режиму (обидві правки відкочено).
  - `nix build .#checks.x86_64-linux.cli-plain` проходить; транскрипт виводу (тимчасово) показав статус, DRY, форму eval, `! warning`, `↑` і `\e` у контролі `CLICOLOR_FORCE=1`. Прибраний `history` → `history: no invocation in cli-plain`; `printf '\e[31m'` у `cmd_version` → `cli-plain: version (dangonix version) in pipe|--json|CLAUDECODE=1 on a TTY`; без `CLAUDECODE=1` під `script` check падає на кольорах (TTY справжній). Усі правки відкочено. Форму коду 3 (`the system is half-way · exit 3`, потім `recovery failed, finish by hand:`) записано в дельту й D5.
- [x] 4.2 `docs/design.md` §5 «Вивід», рядок «Перевірка»: назвати check `cli-plain`. Перевірка: `scripts/lint-docs` → ok.
  - `scripts/lint-docs` → ok.
- [x] 4.3 Закомітити: `test(cli-output-style): check that agents and pipes get no escape byte`.

## 5. Інтеграція

- [x] 5.1 drvPath на `$base` і HEAD (`nix eval --raw "git+file://$PWD?rev=<rev>#<attr>.drvPath"`): `nixosConfigurations.nixos.config.system.build.toplevel` однаковий; `homeConfigurations.kit-noctalia.activationPackage` і `kit-caelestia` різні, а списки drvPath `config.home.packages` відрізняються лише пакетом `dangonix`. Перевірка: висновок під таском.
  - `c07796d` → `e08091e`: toplevel `hgj3zh00…-nixos-system-nixos-26.05.20261205.3c1b4ae.drv` однаковий; `kit-noctalia` `v21hgz76…` → `c5xqmpwa…`, `kit-caelestia` `pwz0216f…` → `v96q7a2m…`; `home.packages` (82 і 85 drvPath) відрізняються лише `dangonix.drv` (`mvx2mrnz…` → `y8igfhhf…`).
- [x] 5.2 `openspec validate --all --strict --no-interactive` → усе valid.
  - 6 passed, 0 failed.
- [x] 5.3 `dangonix check --vm 2>&1 | tail -n 40` → `check: ok (--vm)`.
  - `check: ok (--vm)`. VM-тест коду 3 не проходить (лише відновлений збій, exit 1), тому форму коду 3 перевірено прямим викликом `ui_err 3` з модуля: `✗ …`, `the system is half-way · exit 3`, `recovery failed, finish by hand:`, команди з 1, `log:`, `help: dangonix history`.
- [x] 5.4 Повний `dangonix check 2>&1 | tail -n 40` → `check: ok (--full)`.
  - `check: ok (--full)`.

## Workflow follow-up

- Ручна перевірка GM (агент не запускає, після archive не блокує): `dangonix switch --home`, потім у Ghostty `dangonix`, `dangonix --dry switch`, `dangonix theme <інша>` і назад — кольори з теми терміналу, шляхи клікабельні; `CLAUDECODE=1 dangonix status` — без кольорів.
- Archive: дельти злити в `openspec/specs/dangonix-cli/` і `openspec/specs/dangonix-transactions/`; `git mv openspec/changes/cli-output-style openspec/changes/archive/<YYYY-MM-DD>-cli-output-style`; `openspec validate --specs --strict`; коміт `docs(cli-output-style): archive the change`.
- Далі — proposal `cli-build-progress`.
