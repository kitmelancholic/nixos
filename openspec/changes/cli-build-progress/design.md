# Design: cli-build-progress

## Context

- `ui.sh` (після `cli-output-style`): `ui_init` рахує режими `ui_out` і
  `ui_err` (`none | bold | color`); `ui_build <nix…>` пускає nix зі stderr
  через `tee` у `$ui_nix_log`, а `ui_err` → `ui_eval_block` малює форму eval
  з цього файлу.
- `ui_build` викликає лише `step_build` (`nix build --no-link --json` для
  host і/або home): `switch`, `theme <id>`, `foundry add|upgrade|remove`.
  `update` збирає через `dangonix check` (`step_check`), не через `ui_build`.
- `tx_begin` робить `exec 2> >(tee "$log_file" >&2)`: усередині транзакції
  fd 2 — пайп до `tee`, а не TTY; режим stderr порахований раніше.
- Підсумок мутації — `steps_text` (jq над `$steps`): `✓ <команда>[: from ->
  to]` і рядок кроків. `host_before`, `home_before`, `built_host`,
  `built_home`, `host_activated`, `home_activated` відомі після транзакції;
  `current_generation <profile>` дає номер generation.
- `recover` для невдалого відновлення пише в `manual` команди повернення
  боку: host — `sudo nix-env -p <profile> --set <before>` і `sudo
  <before>/bin/switch-to-configuration switch`; home — `nix-env --profile
  <profile> --set <before>` і `<before>/activate`.
- Рішення GM у чаті 2026-12-08: nom у `runtimeInputs`; рамка — лише ліва
  смуга, без ширини; поза режимом `color` — без смуги; відкат — сирі
  команди generations, поки немає `dangonix rollback`.

## Goals / Non-Goals

**Goals:**
- Прогрес nom на TTY, той самий вивід nix, що зараз, в усіх інших режимах.
- Форма eval і лог транзакції не гіршають через прогрес.
- Підсумок мутації з generations і відкатом; смуга лише в `color`.

**Non-Goals:**
- `dangonix rollback` (backlog), українські тексти (`cli-ukrainian`).
- Прогрес для `dangonix check`, `update` (`step_check`) і `nix flake update`.
- Зміни JSON-конверта (generations у `data` — ні).

## Decisions

### D1. Коли є прогрес
`ui_init` рахує `ui_progress=1`, коли `[ -t 2 ]` і `ui_err != none`
(тобто не `--json`, не агент, не `TERM=dumb`). `CLICOLOR_FORCE` дає `color`
і в пайпі, але `-t 2` там хибне — прогресу немає. `NO_COLOR` (`bold`)
прогрес лишає (design §5). Відкинуто: окремий флаг — design: «Нового флага
немає».

### D2. nom пише в TTY, а не в лог
При `ui_progress=1` `ui_init` зберігає справжній stderr: `exec 8>&2` (до
`tx_begin`, який підміняє fd 2). `ui_build` тоді запускає
`nix build --log-format internal-json -v …`, stderr nix іде в
`tee "$ui_nix_raw" | nom --json >&8 2>&8`. Так кадри nom (керування
курсором) не потрапляють у `last.log`. Відкинуто: nom у fd 2 — лог
транзакції заповнився б кадрами.

### D3. Помилка з internal-json
При збою `ui_build` дістає з `$ui_nix_raw` повідомлення
`{"action":"msg","level":0,…}` (`.msg`), знімає з них escape-коди
(`sed 's/\x1b\[[0-9;]*m//g'`) і пише текст у `$ui_nix_log` та в stderr
(fd 2, тобто й у лог транзакції). `ui_eval_block` читає `$ui_nix_log`, як
зараз. Без прогресу шлях `ui_build` не змінюється.

### D4. nom у пакеті
`nix-output-monitor` у `runtimeInputs` `default.nix`; `command -v nom`
не перевіряється. Відкинуто: запасний шлях без nom (GM 2026-12-08).

### D5. Підсумок мутації
`steps_text` дістає `$result` (jq-об'єкт, `finish` передає його поряд із
`$steps`): `sides: [{side, before, after, undo: [<command>…]}]` — лише для
боку з `host_activated`/`home_activated` і зміненим generation. Рядки:
1. `✓ <команда>[: from -> to]`;
2. кроки `✓ name` / `– name`;
3. на кожен бік: `<side>  generation <before> → <after>` (мітка dim);
4. `undo:` (dim) і команди боку з відступом (cyan) — ті самі, що `recover`
   пише в `manual` (одна функція `undo_commands <side>` для обох місць).
Смуга: коли `ui_out = color`, кожен рядок починається з `│ ` (dim); у
`bold` і `none` — без неї. Текст і порядок рядків однакові в усіх режимах.
`--json` — конверт без змін.

### D6. `cli-plain`
Прогрес вмикається лише на TTY без агента — режими check його не бачать;
смуга — лише в `color`, а `color` у check є тільки в контролі
`CLICOLOR_FORCE=1`. Заглушка `nom` не потрібна (nom у пакеті, але check
його не викликає); якщо `nix build` під `script` з `CLAUDECODE=1` все ж
дійде до nom — це помилка, яку check має зловити (`\e`).

## Risks / Trade-offs

- [nom падає або не розуміє формат] → `ui_build` бере статус nix (не nom)
  із `PIPESTATUS`; помилка все одно з `$ui_nix_raw` (D3).
- [Кадри nom у scrollback] → nom сам чистить свій кадр наприкінці.
- [Generations однакові (home не змінився)] → рядок боку не друкується.
- [Перевірка наживо лише вручну] → ручний таск GM: `dangonix theme <id>` у
  Ghostty; агент перевіряє на зібраному пакеті під `script` у scratch-копії
  лише `--dry` і форму підсумку через рендер `steps_text`.

## Open Questions

- none. Закрито в чаті 2026-12-08: смуга лише в `color` (з `NO_COLOR` —
  без неї) лишається, як є; `foundry start|stop|restart|open` (runtime, без
  generations) мають той самий підсумок, лише рядки 1–2 D5 — GM лишив
  вибір агентові, а одна форма для всіх мутацій простіша й передбачувана.
