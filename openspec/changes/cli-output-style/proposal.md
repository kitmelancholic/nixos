# Proposal: cli-output-style

## Why

Design §5 «Вивід» (рішення GM від 2026-10-20) описує вигляд `dangonix`:
кольори за ролями, іконки, кроки з дієсловом, плашка `DRY`, форма помилки з
`help:`, OSC 8 і правила вмикання для stdout і stderr. Код досі пише простий
текст без оформлення, а `lib/dangonix/ui.sh` немає (`docs/backlog.md`, рядок
«Вивід CLI, зміна `cli-output-style`» і розбіжність «Вивід CLI»). Це перша з
трьох змін: оформлення; прогрес збірки й рамка підсумку — `cli-build-progress`;
український текст — `cli-ukrainian`.

## What Changes

- Новий `lib/dangonix/ui.sh`, єдине місце escape-кодів: `ui_step`, `ui_ok`,
  `ui_warn`, `ui_err`, `ui_hint`, `ui_build` (у цій зміні — лише обгортка
  nix з формою помилки eval; прогрес nom — у `cli-build-progress`) і
  jq-прелюдія для текстових шаблонів команд. Пакет збирає
  `ui.sh` + `dangonix.sh` в одну `writeShellApplication`.
- Ролі кольорів лише з 16 ANSI: green, yellow, red, cyan, blue, dim, bold.
  Іконки `✓ ! ✗ – ● ○ ↑ + −` у всіх режимах.
- Правила вмикання окремо для stdout і stderr: `--json` або агент
  (`CLAUDECODE`, `DANGONIX_AGENT`), не TTY, `TERM=dumb` — без escape-кодів;
  `NO_COLOR` — без кольорів, жирний лишається; `CLICOLOR_FORCE` — кольори й у
  пайпі. Дочірнім `nix`, `nvd`, `git`, `systemctl`, `journalctl` — той самий
  режим stderr (`NO_COLOR`, `--color`, `color.ui`, `SYSTEMD_COLORS`).
- Форми: статус «мітка, значення, стан»; рядок кроку з дієсловом, вирівняним
  праворуч у 10 колонок; `--dry` починається з плашки `DRY`; результат
  мутації — `✓ <команда>` і стани кроків; помилка — `✗`, рядок стану системи
  з кодом виходу, готові команди (для коду 3 пронумеровані), `help:`;
  помилка eval — файл:рядок, вказівник `^^^`, `help:`; шляхи — OSC 8.
- stderr: попередження `! warning: <text>` замість `dangonix: warning:
  <text>`, помилка `✗ <message>` замість `dangonix: <message>`, питання
  `? <what> is irreversible. Go on? [y/N]` замість `dangonix: …`
  (рішення GM у чаті 2026-12-08). Текст повідомлень лишається англійським.
- Новий check `cli-plain` у `lib/checks.nix`: кожен рядок таблиці команд у
  пайпі, з `--json` і з `CLAUDECODE=1` на TTY не пише байта `\e`; з
  `CLICOLOR_FORCE=1` пише (контроль, що перевірка не порожня).
- JSON-конверт (`--json`) не змінюється: ні полів, ні тексту `data.error`.
- `docs/backlog.md`: прибирається рядок «Вивід CLI, зміна
  `cli-output-style`»; розбіжність «Вивід CLI» звужується до прогресу,
  рамки й української мови.

## Capabilities

### New Capabilities
- none

### Modified Capabilities
- `dangonix-cli`: нові вимоги про вмикання оформлення, форми виводу, форму
  помилки й помилки eval, вивід без `\e`; MODIFIED «Every command prints one
  result» (префікси `!` і `✗` у stderr).
- `dangonix-transactions`: MODIFIED «An irreversible step needs a
  confirmation» (питання з `?`).

## Invariants (AGENTS.md)

- «Every theme passes the checks»: остання задача — повний `dangonix check`,
  плюс `dangonix check --vm` (вивід іде через код транзакцій).
- «A theme never changes the host»: CLI живе в `home.packages`
  (`home/dangonix.nix`), тож зміняться обидві home (`kit-noctalia`,
  `kit-caelestia`) лише пакетом `dangonix`; хост — без змін (перевірка
  drvPath на base і HEAD).
- «Never remove or rebind an existing key binding»: none.
- `dangonix.look`, experimental, Noctalia `settings.toml`,
  hardware-configuration, `state.json`, fixture біндів: none.

## User-visible changes

- `dangonix` у терміналі кольоровий, з іконками й кроками в стилі cargo;
  `--dry` має плашку `DRY`; помилки кажуть стан системи, код виходу і що
  запустити далі; шляхи клікабельні.
- У пайпі, для агентів і з `--json` — жодних escape-кодів; іконки й
  вирівнювання лишаються. Префікси stderr: `! warning:`, `✗`, `?`.
- `--json` без змін.

## Impact

- Нове: `lib/dangonix/ui.sh`.
- Змінене: `lib/dangonix/dangonix.sh` (усі шляхи виводу),
  `lib/dangonix/default.nix` (склеювання `ui.sh`), `lib/checks.nix`
  (`cli-plain`), `flake.nix` лише якщо checks треба передати пакет,
  `docs/design.md` (посилання на check), `docs/backlog.md`.
- VM-тест звіряє лише конверт — без змін.
