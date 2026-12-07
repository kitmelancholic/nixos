# Design: caelestia-contract

## Context

Мотивація — proposal.md, «Why». Що визначає підхід:

- Фікстури `tests/binds/noctalia.json` і `caelestia.json` мають ті самі 45
  клавіш; різняться лише дії 22 біндів ролей (launcher, session, osd,
  screenshot, controlCenter, settings, ALT+Tab). Тобто список Caelestia вже
  дзеркалить ядро, і ролі можна взяти дослівно з `themes/caelestia/binds.nix`.
- Бінди ядра (`home/hyprland/binds.nix`) викликають роль як
  `hl.dsp.exec_cmd("<command>")` і відкидають бінд з роллю `null`
  (`default = lib.filter (entry: entry.action != null) binds`).
- Caelestia shell (вхід `caelestia`, `caelestia-dots/shell`): IPC-цілі
  `drawers`, `brightness`, `lock`, `wallpaper`, `notifs`, `idleInhibitor`;
  `modules/lock` (`WlSessionLock`), `daemons/IdleMonitors.qml`
  (`IdleMonitor` за `general.idle.timeouts`), `services/Notifs.qml`, модуль
  `osd`. Polkit-агента немає — його дає `themes/common/hyprpolkitagent.nix`.
- Check `executables`: перше слово команди ролі є в `home-path/bin` теми або
  це абсолютний store path.
- Check `binds-fixture` порівнює список біндів з порядком.

## Goals / Non-Goals

**Goals:**
- Caelestia `stable`, `rolesMissing` порожній, бінди ядра, без warning у
  `dangonix check`.
- Ті самі клавіші й дії; фікстура змінюється хіба що порядком.
- Хост і `home-noctalia` не змінюються.

**Non-Goals:**
- Прибрати послаблення `experimental` з коду (`themes/contract.nix`, check
  `providers`) — GM лишив статус; рядок `theme-parity` у backlog звужується.
- `appearance = "shell"` для Caelestia (вона не пише color-scheme) і інші
  зміни вигляду.
- Нові IPC Caelestia (window switcher, OSD-команди), ролі `clipboard`,
  `search`, `keybindings`.
- Перевірка в живій сесії: її робить GM (`dangonix theme caelestia`,
  `dangonix doctor`) — ручний крок у tasks.

## Decisions

### D1. Команди ролей — дослівно з поточних біндів
Так дії біндів не змінюються, і фікстура ловить будь-яку помилку
перенесення. `wpctl` для гучності, а не IPC Caelestia: ціль `audio` має лише
`cycleOutput`, а OSD Caelestia показує зміну гучності з PipeWire сам.
Відкинуто: абсолютні store paths у командах — тоді змінилися б рядки дій у
фікстурі без зміни поведінки.

### D2. `wpctl` і `brightnessctl` — через `home.packages`, якщо їх немає
Якщо `executables` для Caelestia впаде на `wpctl` чи `brightnessctl`, тема
додає `pkgs.wireplumber` / `pkgs.brightnessctl` у `home.packages`. Noctalia
їх не потребує (її команди — `noctalia msg`).

### D3. ALT+Tab — власний бінд теми, `windowSwitcher` порожній
`hl.dsp.window.cycle_next()` — диспетчер Hyprland, а роль — shell-команда,
яку ядро загортає в `exec_cmd`. Тема лишає `windowSwitcher = null` (ядро
бінд відкидає) і додає `ALT + Tab` у `wayland.windowManager.hyprland.settings.bind`.
Унікальність ключів не порушується, бо ядро ALT+Tab не видає. Відкинуто:
`windowSwitcher = "hyprctl dispatch cyclenext"` — інша дія у фікстурі й
залежність від того, чи `hyprctl dispatch` працює з Lua-конфігом.

### D4. Роль `polkit` — у спільному модулі
Обидві теми імпортують `themes/common/hyprpolkitagent.nix` і мають однаковий
`polkit`-провайдер; оголошення ролі переїжджає туди. `home-noctalia`
від цього не змінюється (та сама опція, те саме значення).

### D5. `palette = "shell"`, `toolkit = "none"`
Схему кольорів Caelestia веде сама (`caelestia scheme`), тож `shell`.
GTK вимкнено (`cli.settings.theme.enableGtk = false`), тож `none`; таск
звіряє, що CLI Caelestia не тематизує Qt чи курсор за замовчуванням, інакше —
вимкнути це або зупинитися з питанням.

### D6. AGENTS.md
Рядок «Experimental themes produce role warnings until Caelestia meets the
contract (`themes/contract.nix`); do not add new ones.» стає: «An
experimental theme gets role warnings instead of errors (`themes/contract.nix`);
no theme is experimental now, and only the GM marks one.» Друге речення про
`dangonix doctor` лишається.

## Risks / Trade-offs

- [Порядок біндів у фікстурі зміниться: ядро йде у своєму порядку, ALT+Tab
  теми — після нього] → Оголошена зміна; таск порівнює відсортовані
  `key\taction\tflags` старої й нової фікстури — мають бути рівні.
- [Caelestia provider check: `caelestia.service` має `WantedBy`, і жоден
  конкурент (hypridle, hyprlock, dunst…) не ввімкнений] → check `providers`
  і assertions теми це ловлять у `check --fast`.
- [Роль `idle` оголошена, але таймаути Caelestia можуть бути порожні за
  замовчуванням] → таск дивиться дефолт `general.idle.timeouts` у джерелах;
  якщо порожньо — задати таймаути в `programs.caelestia.settings` або
  зупинитися з питанням до GM.
- [Жива сесія не перевіряється в sandbox] → ручний крок GM:
  `dangonix theme caelestia`, `dangonix doctor`, кілька клавіш.

## Migration Plan

`dangonix theme caelestia` (або `switch`, якщо Caelestia вибрана) після
merge. Відкат — `git revert` комітів зміни і повторний switch.
