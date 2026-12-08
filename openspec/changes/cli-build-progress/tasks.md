# Tasks

Кожен коміт — `<type>(cli-build-progress): …` на `redesign`, файли стейджаться
явно, `git commit -m … -m "Co-Authored-By: …"` окремою простою командою
(без `cd`, `&&`, `;` і без слів, які блокує `git-guard`), перед комітом
`nix fmt` і `dangonix check --fast 2>&1 | tail -n 40`. Блокування — рядок
`blocked: <kind> — …` під таском (`docs/workflow.md`). Пакет для проб:
`out=$(nix build --no-link --print-out-paths .#dangonix)`; TTY —
`script -qec '<команда>' /dev/null`; кольори — `env -u CLAUDECODE TERM=xterm-256color …`.

## 1. Підготовка

- [x] 1.1 Записати `base=$(git rev-parse HEAD)` до першого коміту зміни. Перевірка: значення в підсумку apply.
  - `96f1ec7`.
- [x] 1.2 `docs/backlog.md`: розбіжність «Вивід CLI» звузити до української мови (`cli-ukrainian`). Закомітити з `openspec/changes/cli-build-progress/` як `docs(cli-build-progress): propose the build progress and the result frame`. Перевірка: `openspec validate cli-build-progress --strict --no-interactive` → valid; `scripts/lint-docs` → ok.
  - validate → valid; `lint-docs: ok`.

## 2. Прогрес

- [x] 2.1 `default.nix`: `nix-output-monitor` у `runtimeInputs` (D4). `ui_init`: `ui_progress` і `exec 8>&2` (D1, D2). `ui_build`: з прогресом — `--log-format internal-json -v`, `tee` у `$ui_nix_raw`, `nom --json >&8`, статус nix із `PIPESTATUS`, при збою текст `msg` рівня 0 без escape — у `$ui_nix_log` і stderr (D3). Перевірка: `nix build .#dangonix` (shellcheck) проходить.
  - `nix build .#dangonix` (shellcheck) проходить. Статус nix береться без `PIPESTATUS`: stderr nix іде в process substitution (`2> >(tee … | nom …)`), як у старому `ui_build`, тож `$?` — це статус nix, а не nom.
- [x] 2.2 Проба на зібраному пакеті з тимчасовим викликом `ui_build nix build --no-link <копія>#homeConfigurations.kit-<тема>.activationPackage` через `dangonix help`, на scratch-копії в `$TMPDIR` (`git stash create`, потім `git archive <rev> | tar -x -C …`): під `script` без `CLAUDECODE` — є вивід nom; з `CLAUDECODE=1` — nom немає, 0 `\e`; з навмисною помилкою в `home/dangonix.nix` — форма eval з `home/dangonix.nix:L:C` і `^^^`, у stderr є рядок `error:` nix. Копію й тимчасовий виклик прибрати. Перевірка: висновок під таском.
  - TTY без `CLAUDECODE`: кадри nom (`Dependency Graph`, `∑ … Finished`), `EXIT=0`. `CLAUDECODE=1` під `script`: nom немає, 0 `\e`. Помилка `++ probeTypo` у `home/dangonix.nix` з прогресом і `exec 2> >(tee log)`, як у `tx_begin`: на stderr `error: undefined variable` і `--> home/dangonix.nix:22:43`, `^^^^^^^^^`, `help: dangonix check --fast`; у лозі є рядок nix `error:`, кадрів nom немає (escape-коди лише від форми `ui_err`, як і до зміни). Знахідка: у bash 5.3 `$!` не задається, коли `2> >(…)` стоїть на зовнішній команді, тож `wait "$!"` падав (`set -u`); обидві гілки `ui_build` тепер `{ "$@"; } 2> >(…)`. Копію й тимчасовий виклик прибрано.
- [x] 2.3 Закомітити: `feat(cli-build-progress): show nix-output-monitor while building on a terminal`.

## 3. Рамка підсумку

- [x] 3.1 `undo_commands <side>` (команди повернення боку, D5) — і `recover` бере їх звідти, текст `manual` байт-у-байт той самий. Перевірка: `dangonix check --vm 2>&1 | tail -n 40` → `check: ok (--vm)`.
  - `check: ok (--vm)` на коді 3.1. `recover` бере команди з `undo_commands host|home` (`mapfile`), текст той самий.
- [x] 3.2 `steps_text` і `finish`: `$result` із `sides` (generation до й після, `undo`), рядки generations і `undo:`, смуга `│ ` лише при `ui_out = color` (D5). Перевірка: рендер `steps_text` у копії скрипта з `sides` для home `41 → 42`: TTY — кожен рядок з `│`, рядок `home  generation 41 → 42`, `undo:` і дві команди; пайп і `CLAUDECODE=1` під `script` — ті самі рядки без `│` і 0 `\e`; `--json` реального `--dry theme <id>` дорівнює base.
  - Копія скрипта, у `cmd_version` профіль `home-manager-42-link`, `home_gen_before=41`, `home_activated=1` і `finish` (через `result_sides`). TTY: 6 рядків, кожен з `│ ` (dim), `home  generation 41 → 42`, `undo:` і дві команди. Пайп, `CLAUDECODE=1` під `script` і `NO_COLOR` на TTY: ті самі рядки без `│`; пайп і агент — 0 `\e`. `--json --dry theme caelestia|noctalia` байт-у-байт як у base `96f1ec7`. Бік без generation до транзакції (перша активація home) рядків не має: відкочувати нема до чого.
- [x] 3.3 `nix build .#checks.x86_64-linux.cli-plain` проходить. Закомітити: `feat(cli-build-progress): frame the result of a mutation`.
  - `cli-plain` проходить; `check: ok (--fast)`.

## 4. Інтеграція

- [x] 4.1 drvPath на `$base` і HEAD (`nix eval --raw "git+file://$PWD?rev=<rev>#<attr>.drvPath"`): toplevel хоста однаковий; `kit-noctalia` і `kit-caelestia` різні, а списки drvPath `config.home.packages` відрізняються лише пакетом `dangonix`. Перевірка: висновок під таском.
  - base `96f1ec7`, HEAD `b74d144`: toplevel хоста однаковий; `kit-noctalia` і `kit-caelestia` різні; у списках `home.packages` обох змінився лише `dangonix.drv`.
- [x] 4.2 `openspec validate --all --strict --no-interactive` → усе valid.
  - 6 passed, 0 failed.
- [x] 4.3 `dangonix check --vm 2>&1 | tail -n 40` → `check: ok (--vm)`.
  - `check: ok (--vm)` на коді `b74d144`.
- [x] 4.4 Повний `dangonix check 2>&1 | tail -n 40` → `check: ok (--full)`.
  - `check: ok (--full)`.

## Workflow follow-up

- Ручна перевірка GM (після archive не блокує): `dangonix switch --home`, потім у Ghostty `dangonix theme <інша>` і назад — прогрес nom під час `build`, nvd після нього, рамка зі смугою, generations і `undo:`; `CLAUDECODE=1 dangonix theme <id>` — без nom і смуги.
- Archive: дельту злити в `openspec/specs/dangonix-cli/`; `git mv openspec/changes/cli-build-progress openspec/changes/archive/<YYYY-MM-DD>-cli-build-progress`; `openspec validate --specs --strict`; коміт `docs(cli-build-progress): archive the change`.
- Далі — proposal `cli-ukrainian`.
