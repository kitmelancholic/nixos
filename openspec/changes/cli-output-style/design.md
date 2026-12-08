# Design: cli-output-style

## Context

- `lib/dangonix/dangonix.sh` пише все через кілька функцій: `log`/`warn`
  (stderr), `say`, `finish` (jq-шаблон тексту над `data`), `fail`/`usage`
  (stderr + конверт), `planned` (план `--dry`), `run_step` (вивід кроку йде в
  stderr), `confirm`, `step_builds` (`read -p`). Escape-кодів немає ніде.
- `lib/dangonix/default.nix`: `writeShellApplication` з текстом
  `DANGONIX_CONFIG=…` + `dangonix.sh`; `runtimeInputs` ідуть у `PATH` першими
  (рядок 6 скрипта).
- Пакет `dangonix` стоїть у `home.packages` (`home/dangonix.nix`), не в хості.
- Дочірні програми фарбують самі: nix (TTY, поважає `NO_COLOR`), `nvd`
  (`--color auto`), `git diff` (`color.ui=auto`), `systemctl`/`journalctl`
  (`SYSTEMD_COLORS`).
- Перевірено: `script -qec … /dev/null` у пісочниці збірки nix дає TTY
  (проба 2026-12-08), тож check може пустити команду на TTY.
- Вигляд погоджено в чаті 2026-12-08 на зразках `status`, `--dry switch`,
  кроків, помилки з кодом 3 і помилки eval; префікси stderr `!`, `✗`.

## Goals / Non-Goals

**Goals:**
- Одне місце для escape-кодів і правил вмикання (`ui.sh`).
- Вивід агентові, у пайп і з `--json` без жодного `\e`, з check.
- Форми design §5 для статусу, кроків, `--dry`, помилки, eval.

**Non-Goals:**
- Прогрес nix-output-monitor, рамка підсумку мутації (`cli-build-progress`).
- Українські тексти (`cli-ukrainian`); тут текст англійський, як був.
- JSON-конверт: поля й `data.error` байт-у-байт як зараз.
- Нові флаги (design: «Нового флага немає»).

## Decisions

### D1. `ui.sh` склеюється перед `dangonix.sh`
`default.nix`: `text = "DANGONIX_CONFIG=…" + readFile ./ui.sh + readFile
./dangonix.sh`. Один файл у store, shellcheck `writeShellApplication`
перевіряє обидва разом. Відкинуто: `source` окремого файлу з store — ще один
шлях, який треба інжектити, без користі.

### D2. Режим на потік: `none | bold | color`
`ui_init` (після розбору глобальних флагів) рахує `ui_out` і `ui_err`:
1. `--json`, `CLAUDECODE`, `DANGONIX_AGENT` (непорожні) → `none`;
2. інакше `CLICOLOR_FORCE` (непорожній, не `0`) → `color`;
3. інакше не TTY (`-t 1` / `-t 2`) або `TERM=dumb` → `none`;
4. інакше `color`;
5. `NO_COLOR` (непорожній) знижує `color` до `bold`.
OSC 8 — лише коли потік TTY і режим не `none` (у пайп із `CLICOLOR_FORCE`
посилання не йдуть: `less -R` їх не розуміє). Для коду 3 й інших шляхів у
`bold` — лише жирний, без dim. Відкинуто: один режим на обидва потоки —
design прямо каже «stdout і stderr окремо» (`dangonix status 2>log`).

### D3. Функції `ui.sh`
- `ui_step <verb> <detail>` → stderr: дієслово cyan, `printf '%10s'`.
- `ui_ok <text>` → `✓` green; `ui_warn <text>` → `! warning: <text>`
  yellow `!`; `ui_hint <cmd>` → `help: <cmd>` cyan; `ui_ask <text>` → `?`
  yellow для `read -p`.
- `ui_err <code> <message> [<help>]` → форма помилки (D5); `fail` збирає
  `message` як зараз (для `data.error`), а `ui_err` лише малює.
- `ui_path <path>` → OSC 8 `file://<host><path>` або сам шлях.
- `ui_build <cmd…>` → запускає nix, копіюючи stderr у тимчасовий файл; при
  збою, якщо в ньому є позиція, малює форму eval (D6). У `cli-build-progress`
  тут з'явиться nom.
- `ui_verb <step>` → дієслово кроку (D4).
- `ui_jq` → jq-прелюдія: `$ui` (об'єкт кодів для stdout, порожні рядки в
  режимі `none`) і `def label/value/ok/warn/bad/dim/cmd/up/link/pad(n)`.
  `finish` передає її в кожен шаблон, тож шаблони команд ніколи не мають
  escape-кодів; вирівнювання — `pad` до фарбування.

### D4. Дієслова кроків (≤ 10 символів)
snapshot→Saving, import→Importing, gc-root→Rooting, preflight→Checking,
state→Editing, build→Building, diff→Comparing, activate-host і
activate-home→Activating (деталь починається з `host`/`home`),
update→Updating, builds→Listing, check→Checking, firmware-update→Flashing,
start/stop/restart/open→Starting/Stopping/Restarting/Opening,
journal→Recording; відновлення — Restoring (файли), Reverting (generations).
Невідомий крок → його ім'я. Імена кроків у `steps`/`failedStep` не
змінюються. `dangonix check` малює свої етапи так само (`Checking docs`).

### D5. Форма помилки
`✗ <message>` (red bold) → рядок стану (dim) з `· exit <code>` (bold):
`nothing changed` (2, 4, або `recovered` null), `the system is as before`
(1 з `recovered` true), `the system is half-way` (3) → для 3 окремий
рядок `recovery failed, finish by hand:` і далі `manual` з номерами (cyan),
як у зразку, погодженому 2026-12-08 → `log: <path>` → `help: <cmd>`, де він є: 3 →
`dangonix history`; eval → `dangonix check --fast`. Текст `message` у
заголовку — той, що й у `data.error`, без хвоста `; recovery failed, …` і
`(log: …)`, які стоять окремими рядками. Повідомлення `usage` лишаються з
`(see: dangonix help …)`, як цитують специфікації.

### D6. Форма eval
У файлі stderr nix: останній рядок `error: …` (повідомлення) і остання
позиція `at <path>:<line>:<col>:`. `/nix/store/<hash>-source/<rel>` →
`<rel>`, якщо `$flake/<rel>` існує; рядок береться з файлу checkout, `^^^`
(red) — від колонки до кінця токена. Без позиції — звичайна форма D5 і хвіст
логу nix, як зараз. Відкинуто: показувати власний сніпет nix — він у
store-шляхах і з відступами nix.

### D7. Дочірні програми
`ui_init` при `ui_err=none` експортує `NO_COLOR=1`, `SYSTEMD_COLORS=0`;
`nvd --color never|always` і `git -c color.ui=never|always` за режимом
stderr. `fwupdmgr` поважає `NO_COLOR`. Так `\e` не прийде і з дочірніх.

### D8. Check `cli-plain`
`pkgs.runCommand` у `lib/checks.nix`: копія скрипта пакета з каталогом
заглушок першим у рядку 6 `PATH` (`nix` — канонічна помилка eval з
позицією, крім `lib.themes`, де він друкує фікстуру тем; `systemctl`,
`journalctl`, `dconf`, `fwupdmgr`, `systemd-run` — короткі відповіді),
fixture-checkout (`git init`, `state.json`, `flake.lock`, `flake.nix`,
`lib/dangonix/commands.nix`, один коміт). Таблиця `invocations` id →
аргументи (мутації з `--dry`); id без запису — `<id>: no invocation in
cli-plain`. Кожен виклик у трьох режимах (пайп; `--json`; `script` з
`CLAUDECODE=1`) — `grep -c $'\e'` має дати 0; ті самі з `CLICOLOR_FORCE=1`
у пайпі хоча б раз дають `\e`. Код виходу команди не перевіряється: помилки
теж мусять бути чисті. Відкинуто: VM-тест — повільно, а правило не
залежить від транзакцій.

## Risks / Trade-offs

- [Іконки в пайпі змінюють текст, який хтось парсить] → парсити треба
  `--json`; у репо текст ніхто не парсить (VM-тест читає конверт).
- [`CLICOLOR_FORCE` і `NO_COLOR` разом] → кольорів немає, жирний є (D2.5).
- [Заглушки в `cli-plain` не ловлять колір із справжнього nix на TTY] →
  D7 вимикає колір через `NO_COLOR`, який nix поважає; ручний таск GM на TTY.
- [Home змінюється] → лише пакет `dangonix`; перевіряється списком
  `home.packages` на base і HEAD.

## Migration Plan

Після merge — `dangonix switch --home` (CLI у home) робить GM. Відкат —
`git revert` комітів зміни.
