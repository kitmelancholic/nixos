# Tasks

Кожен коміт — `<type>(caelestia-contract): …` на `redesign`, файли
стейджаться явно, `git commit` окремою простою командою, перед комітом
`nix fmt` і `dangonix check --fast | tail -n 40`. Блокування — рядок
`blocked: <kind> — …` під таском (`docs/workflow.md`).

## 1. Підготовка

- [x] 1.1 Записати `base=$(git rev-parse HEAD)` до першого коміту зміни. Перевірка: значення в підсумку apply: `393fb99`.
- [x] 1.2 Прибрати з `docs/backlog.md` «Caelestia за контрактом» і знахідку судді «Caelestia (`coreBinds = false`) проходить перевірки…»; рядок `theme-parity` звузити до долі послаблень `experimental` (warning замість помилки, пропуск перевірки 3), коли з'явиться нова experimental-тема. Закомітити з `openspec/changes/caelestia-contract/` як `docs(caelestia-contract): propose Caelestia as a full theme`. Перевірка: `openspec validate caelestia-contract --strict --no-interactive` → valid; `scripts/lint-docs` → ok.
- [x] 1.3 Зберегти стару фікстуру: `jq -r '.[] | [.key, .action, (.flags|tostring)] | @tsv' tests/binds/caelestia.json | sort > $TMPDIR/caelestia-binds.before`. Перевірка: 45 рядків.

## 2. Тема

- [x] 2.1 `themes/common/hyprpolkitagent.nix`: оголосити `dangonix.roles.polkit` (`hyprpolkitagent`, `hyprpolkitagent.service`, `registered = "Adding new listener"`); прибрати його з `themes/noctalia/roles.nix`. Перевірка: `nix eval .#homeConfigurations.kit-noctalia.config.dangonix.roles.polkit --json` той самий, що до зміни.
- [x] 2.2 `themes/caelestia/roles.nix`: ролі з proposal (команди дослівно з `themes/caelestia/binds.nix`), імпорт у `themes/caelestia/default.nix`. Перевірка: `nix eval .#homeConfigurations.kit-caelestia.config.dangonix.rolesMissing --json` → `[]`.
- [x] 2.3 Перевірити дефолт `general.idle.timeouts` у джерелах Caelestia (`scripts/opt` або вхід `caelestia`) і чи CLI Caelestia тематизує Qt/курсор за замовчуванням (D5). Порожні таймаути або Qt-тематизація → питання GM (`blocked: decision — …`), не вигадувати. Перевірка: висновок записано під таском.
  - Висновок: `general.idle.timeouts` за замовчуванням непорожній (180 с lock, 300 с dpms off/on, 600 с suspendThenHibernate; `plugin/src/Caelestia/Config/generalconfig.hpp`). CLI курсор не тематизує («cursor» у `theme.py` — індекс кольору терміналу). `theme.enableQt` за замовчуванням `true` (пише `~/.config/qtengine/*`), але `QT_QPA_PLATFORMTHEME` ніде не задано і `qt.enable = false`, тож Qt ніхто не тематизує; за D5 вимкнено явно: `cli.settings.theme.enableQt = false`. Звірено з апстрімом: тема Qt у Caelestia працює лише з плагіном qtengine (`QT_QPA_PLATFORMTHEME=qtengine` у `hypr/hyprland/env.lua` дотфайлів, пакет у компоненті `qt` `manifest.toml`); HM-модуль його не ставить, тож увімкнення — окрема зміна вигляду (рядок у `docs/backlog.md`).
- [x] 2.4 Прибрати `dangonix.hyprland.coreBinds = false` і `bind = import ./binds.nix …`; видалити `themes/caelestia/binds.nix`; додати власний бінд `ALT + Tab` → `hl.dsp.window.cycle_next()` (D3). Перевірка: `nix build .#checks.x86_64-linux.hyprland-caelestia` зелений.
- [x] 2.5 `themes/default.nix`: `caelestia.status = "stable"`. Перевірка: `dangonix check --fast` без warning про Caelestia.
- [x] 2.6 Якщо check `executables` падає на `wpctl` або `brightnessctl`: додати `pkgs.wireplumber` / `pkgs.brightnessctl` у `home.packages` Caelestia (D2). Перевірка: `nix build .#checks.x86_64-linux.executables` зелений.
- [x] 2.7 Фікстура: якщо `binds-fixture` падає, оновити `tests/binds/caelestia.json` з resolved біндів і порівняти відсортований TSV з `$TMPDIR/caelestia-binds.before`. Перевірка: `diff` відсортованих списків порожній (різниця лише в порядку); інакше зупинитися.
- [x] 2.8 Закомітити тему: `feat(caelestia-contract): Caelestia fills the theme contract`.

## 3. Тексти

- [x] 3.1 AGENTS.md: рядок про experimental за D6; коментар у шапці `themes/contract.nix` без «until Caelestia meets the contract»; `docs/themes.md` — ролі Caelestia в `themes/caelestia/roles.nix`, `polkit` у спільному модулі. Перевірка: `git grep -n 'until Caelestia'` порожній; `scripts/lint-docs` → ok.
  - `git grep` знаходить «until Caelestia» лише в цитатах документів OpenSpec (ця зміна й архів `retire-quest-system`) — це історія; у коді й docs порожньо.
- [x] 3.2 Закомітити: `docs(caelestia-contract): Caelestia is a stable theme`.

## 4. Інтеграція

- [x] 4.1 `openspec validate --all --strict --no-interactive` → усе valid.
- [x] 4.2 GM (ручний крок: у sandbox `git worktree add` падає): `scripts/closure-diff --names <base>`. Перевірка: змінюється лише home Caelestia; хост і `home-noctalia` — ні.
  - Без worktree: `nix eval --raw "git+file://$PWD?rev=<rev>#<attr>.drvPath"` на base `393fb99` і HEAD. Хост `toplevel` і `kit-noctalia.activationPackage` — ті самі drv; `kit-caelestia.activationPackage` — інший. Список назв (`--names`) не знімався.
- [x] 4.3 GM (ручний крок): `dangonix theme caelestia`, `dangonix doctor` без fail, клавіші SUPER+R, SUPER+S, Print, гучність, ALT+Tab працюють; потім назад на свою тему.
  - GM 2026-12-08: перевірено в живій сесії, усе гаразд.
- [x] 4.4 Повний `dangonix check | tail -n 40`. Перевірка: `check: ok (--full)`, без warning про ролі.
