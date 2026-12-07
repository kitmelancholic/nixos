# Proposal: caelestia-contract

## Why

Caelestia — друга тема реєстру, але зараз `experimental`: не заповнює жодної з
20 обов'язкових ролей і вимикає бінди ядра (`coreBinds = false`), тож живе
лише завдяки послабленням (warning замість помилки, пропуск role keys у
check `bindings`). Рішення GM 2026-12-08: Caelestia стає повноцінною
(`stable`) темою за контрактом; сам статус `experimental` і його послаблення
лишаються в коді для майбутніх тем.

## What Changes

- `themes/caelestia/roles.nix` (новий): усі 20 обов'язкових ролей і дві
  опційні, тими самими командами, що зараз стоять у
  `themes/caelestia/binds.nix`:
  - `launcher`, `session` — `caelestia shell drawers toggle launcher|session`;
  - `osd.*` — `wpctl` (гучність, мікрофон; OSD Caelestia реагує на зміну
    PipeWire), `caelestia shell brightness set` (екран), `brightnessctl`
    (підсвітка клавіатури);
  - `screenshot.region|full` — `caelestia screenshot -r` / `caelestia screenshot`;
  - `lock`, `idle`, `bar`, `notifications`, `wallpaper` — провайдер
    `caelestia` / `caelestia.service` (у shell є `WlSessionLock`,
    `IdleMonitor`, сервер сповіщень, шпалери);
  - `polkit` — `hyprpolkitagent`, як у Noctalia;
  - `palette = "shell"` (схема Caelestia), `toolkit = "none"`
    (`cli.settings.theme.enableGtk = false`);
  - опційні `controlCenter` (`drawers toggle dashboard`), `settings`
    (`shell nexus open`); `windowSwitcher` порожній.
- Бінди ядра вмикаються (`coreBinds` за замовчуванням); `themes/caelestia/binds.nix`
  зникає. ALT+Tab (`hl.dsp.window.cycle_next()` — диспетчер Hyprland, не
  команда ролі) тема додає сама, бо `windowSwitcher` порожній.
- `polkit`-роль переїжджає в `themes/common/hyprpolkitagent.nix`, який обидві
  теми вже імпортують (з `themes/noctalia/roles.nix` зникає).
- Реєстр: `caelestia.status = "stable"`.
- `wireplumber` і `brightnessctl` у `home.packages` Caelestia, якщо їх ще немає
  в `home-path` (check `executables`): так дії біндів лишаються дослівно ті
  самі.
- Специфікація `keybindings`: тема може сама зайняти клавішу опційної ролі,
  яку лишила порожньою (MODIFIED, новий сценарій).
- Тексти: AGENTS.md (рядок про experimental), коментар `themes/contract.nix`,
  `docs/themes.md`; `docs/backlog.md` — див. Impact.

## Capabilities

### New Capabilities
- none

### Modified Capabilities
- `keybindings`: «Core binds call the theme's roles» — тема може зайняти
  клавішу порожньої опційної ролі власним біндом.

`theme-contract` не змінюється: її вимоги говорять про «кожну тему» і
статуси, а не про Caelestia.

## Invariants (AGENTS.md)

- «A theme never changes the host»: зміна лише в `themes/` і home; хост той
  самий (closure-diff: змінюється лише `home-caelestia`, хост і
  `home-noctalia` — ні).
- «Every theme passes the checks»: Caelestia тепер проходить їх без
  послаблень; останній таск — `dangonix check`.
- «Never remove or rebind an existing key binding»: ті самі 45 клавіш з тими
  самими діями; фікстура `tests/binds/caelestia.json` може змінитися лише
  порядком (бінди ядра йдуть у порядку ядра) — оголошена зміна поведінки,
  таск звіряє, що різниця лише в порядку.
- «Apps take dark/light … from `dangonix.look`»: `appearance = "dark"` лишається.
- «Experimental themes produce role warnings until Caelestia meets the
  contract …; do not add new ones»: Caelestia контракт виконує; рядок
  переписується: experimental-тема дає warnings замість помилок, зараз
  жодної немає, нову позначає лише GM. Після switch — `dangonix doctor`.
- `hardware-configuration.nix`, `state.json`, Noctalia `settings.toml`: не
  чіпаються.

## User-visible changes

- Клавіші в Caelestia ті самі, дії ті самі.
- `dangonix check` більше не друкує warning про ролі Caelestia; збій ролі
  Caelestia тепер помилка, не warning.
- `dangonix doctor` у Caelestia перевіряє notifications, polkit, idle і
  clipboard як у stable-темі (раніше — `roles.json` без провайдерів).
- Можливо, `wpctl` і `brightnessctl` з'являються в PATH Caelestia-сесії.

## Impact

- `themes/default.nix`, `themes/caelestia/{default,roles}.nix`, видалення
  `themes/caelestia/binds.nix`, `themes/common/hyprpolkitagent.nix`,
  `themes/noctalia/roles.nix`, можливо `tests/binds/caelestia.json` (порядок).
- AGENTS.md, `themes/contract.nix` (коментар), `docs/themes.md`.
- `docs/backlog.md`: прибираються «Caelestia за контрактом» і знахідка судді
  «Caelestia (`coreBinds = false`) проходить перевірки…»; рядок
  `theme-parity` звужується до долі послаблень `experimental`, коли з'явиться
  нова experimental-тема.
- Хост, CLI, VM-тест: без змін.
