# Backlog

Кандидати на зміни OpenSpec (`openspec/changes/`), по рядку на пункт. Взяв
пункт у proposal - видали рядок у тому ж коміті. Порядок не означає
пріоритет.

Кожна фіча живе тут і йде через специфікацію; `design.md` тримає лише загальні
ідеї й принципи, які не стануть вимогою специфікації (рішення 2026-12-16).

## Знахідки судді c1q22

Огляд діапазону `c1r2..HEAD` (c1q22; `git show campaign-I-archive:docs/progress.md`).

- Експериментальні теми з порожніми ролями не перевіряються на других провайдерів (перевірка 3, `providers`).

## Need review

Подробиці й варіанти - `git show campaign-I-archive:docs/need-review.md`.

- Бінд без ролі тихо зникає: `home/hyprland/binds.nix` відкидає запис із роллю `null`; в experimental темі клавіша пропадає лише з warning.

## Цілі колишньої кампанії II

З таблиці `git show campaign-I-archive:docs/remake.md` §4 (там «що отримаєш» і ризики).

- Cheatsheet: SUPER+F1 показує всі клавіші; `dangonix keys`.
- Zoom і масштаб: бінди на вільних клавішах.
- Clipboard: одна історія (текст і картинки), що переживає зміну теми; `dangonix clipboard`.
- Пакети командою: `dangonix pkg search|install [stable|unstable]|remove|try|list` через `packages.json`.
- Search на SUPER+R: застосунки, команди `dangonix`, калькулятор, файли.
- Ощадливий режим енергії: на батареї сам, на мережі вручну.
- Ощадливий режим трафіку: на хотспоті iPhone не качає зайвого; `--metered-ok` на кожній команді, що качає, і exit 4 «лімітне з'єднання» (зараз прапорець розбирається, але ні на що не впливає).
- Foundry-інстанси: кілька версій поруч; `dangonix foundry status`.
- Відбиток пальця: `sudo`, polkit, lock screen; `dangonix fingerprint …`; клас «проста мутація» (lock, `--dry`, журнал, без y/N і відновлення) для `fingerprint add`, `net metered`, `backup now`.
- Вартовий: `dangonix security`, політика безпеки в `dangonix check`, firewall, Docker rootless, sandbox агентів; рядок «щит» у `dangonix status` і іконка щита в барі з `dangonix --json security` (design §11).
- 1Password і SSH з Windows: ключі й токен `gh` в 1Password; `ssh kit@nixos` через Tailscale; підпис комітів через `op-ssh-sign`, `gh` через Shell Plugins, Quick Access на вільній клавіші, Zen у `custom_allowed_browsers` (design §11).
- Foundry для гравців: `dangonix foundry share` через Tailscale Funnel; запасний варіант - Cloudflare Tunnel з власним доменом (design §11).
- Foundry і Docker на запит: без старту при boot; Docker rootless через socket activation.
- Попередження про батарею: рівно одне, як роль теми.
- Wallpaper Noctalia з репо.
- Дрібниці: git identity в конфігу, Proton-GE, без Discord (Vesktop лишається), оптимізація store.
- Відкат і прибирання: `dangonix rollback`, `dangonix clean` без шкоди Foundry.
- Фінальні доки: README = мануал.
- Автоматичний ощадливий трафік: research spike (що качає у фоні за годину idle), авто-позначення лімітними з'єднань зі шлюзом у `172.20.10.0/28` (хотспот iPhone), за потреби kill-switch через `apps-metered.slice` (design §8).
- Zen і телеметрія: у Zen вимкнені prefetch, DNS prefetch і autoplay відео (`policies.json`), телеметрія вимкнена всюди, де є опція; діє постійно, не лише в saver (design §8).
- Захист хоста: sysctl (`kptr_restrict`, `dmesg_restrict`, `unprivileged_bpf_disabled`, `bpf_jit_harden`), `security.sudo.execWheelOnly`, `systemd-boot.editor = false`, Wi-Fi MAC `stable`, Bluetooth `powerOnBoot = false` (design §11).
- Вигляд для Claude і Zen: беруть режим і тему з `dangonix.look`, як Ghostty і Zed (vision, ціль 7); зараз тема Claude Desktop фіксована; тема Claude Code теж іде за системою (розмова 2026-10-16).
- Noctalia plugins і EasyEffects presets задекларовані в конфігу, а не ручним кроком (design §15).
- Сирі команди лише через `dangonix`: deny для агентів генерується з поля `wraps` таблиці команд (managed settings, design §11 «Агенти»); fish-функції `nixos-rebuild` і `home-manager` підказують `dangonix switch`.

## Інфраструктура

- Закрити порти: Steam Remote Play і LAN transfers (`hosts/nixos/workloads.nix`), Foundry 30000 (`hosts/nixos/foundryvtt.nix`) відкриті на кожній мережі; рішення 2026-10-17 — закрити (Foundry лише через Tailscale), підтверджене 2026-12-16. Малий фікс, не чекає на «Вартового».
- Скоротити `design.md` до загальних ідей і принципів: фічі звідти вже в цьому беклозі (рішення 2026-12-16).
- Hyprland: вирішити, чи лишати `github:hyprwm/Hyprland` (master) з held-списком у `dangonix update`, чи пінити релізні теги (згадка про рішення 2026-10-22, джерело не знайдено).
- Прибрати мертвий `hosts/nixos/sddm/cancel-fingerprint-auth.patch`: greeter лише з паролем (PR #17), скасування fingerprint-входу більше не потрібне.
- «Два greeter'и підряд» після входу: не діагностовано (`journalctl -u display-manager -b`); взяти, лише якщо досі буває.
- Зміна `theme-parity`: послаблення `experimental` (warning замість помилки для відсутньої ролі, пропуск перевірки 3 на других провайдерів) — лишити чи прибрати; брати, коли з'явиться нова experimental-тема (рішення GM 2026-12-08: статус лишається, Caelestia — stable). Поглинає другий пункт «Знахідок судді c1q22».
- Qt-тематизація Caelestia: апстрім (`caelestia-dots/caelestia`, `hypr/hyprland/env.lua`) ставить `QT_QPA_PLATFORMTHEME=qtengine` і пакети `qtengine`, `darkly`, Papirus (компонент `qt` у `manifest.toml`); HM-модуль Caelestia цього не робить, тож у dangoNix `theme.enableQt = false`, `toolkit = "none"`. Увімкнути: `pkgs.qtengine` (є в nixpkgs), змінна в home Caelestia, стиль і іконки, `enableQt = true`, `toolkit = "shell"`; Qt-застосунки зміняться на вигляд.

## Розбіжності design ↔ код

Знайдені під час написання базових специфікацій (`seed-theme-specs`); специфікації описують код. Кожен пункт вирішується або в коді, або правкою `docs/design.md`.

- Manifest: design має `family`, `variant` і модуль `themes/<family>`; код (check `registry`) — рівно `name`, `description`, `module`, `status`.
- `experimental`: design — ховає тему з `dangonix theme` без `--all` і не послаблює перевірок; код — `--all` немає, кожна відсутня роль experimental-теми лише warning (див. `theme-parity`).
- Ролі `batteryWarning`, `keybindings`, `clipboard`, `search` з design немає в `themes/contract.nix`; `screenshot.window` (SUPER+Print) є опцією без бінда ядра.
- Check 3 (`providers`): design рахує `services.cliphist` конкурентом, у таблиці конкурентів коду ролі clipboard немає.
- Check 4 / бінди: cheatsheet `keys.json`, `dangonix keys`, SUPER+F1 з design не існують.
- Check 7 / дозволи агентів: design — лише два allow, «усе інше без правила»; check `commands` вимагає ask/prompt-правило на кожну команду з `agent = ask`.
- `dangonix check`: design — завжди лінт доків і комітів; код — доки й shellcheck (коміти лінтує CI); режиму `--docs` у design немає.
- Вивід CLI ближче до макетів артефакту «Вигляд dangonix» (2026-10-20), текст англійський (рішення GM 2026-12-08): золоті зразки `tests/output/` і check `cli-look`, рамка `╭ │ ╰`, рядок «зроблено» з часом після кроку, шапка status, `●/○` у `theme`, кілька підказок у відмові, `check` іде далі після збою з підсумком (зміна `cli-mockup-look`).
- Команди з design, яких немає в коді: `rollback`, `clean`, `security`, `keys`, `clipboard`, `pkg *`, `power`, `net *`, `fingerprint *`, `backup *`, `foundry share`, `foundry add --copy-from`; немає класу «проста мутація» (більшість — «Цілі колишньої кампанії II»).
- `--metered-ok` розбирається, але ні на що не впливає; exit 4 «лімітне з'єднання» не реалізовано.
- `state.json`: поля `fingerprint` з design у коді немає.
- `foundry upgrade`: design — `<name> <zip>`, код — `[<name>] <zip>`.
- `lib.themes` у design — інтерфейс «для dangonix і оракула»; оракула прибрала `retire-quest-system`.
- `--dry` ігнорується на read-командах, тож `dangonix --dry check` запускає check; AGENTS.md каже «`--dry` plans any command» — вирішити: `--dry check` лише план, або виправити AGENTS.md.

## Перевірки для вимог «лише код»

Вимоги базових специфікацій, яких жоден тест не ламає (карта — design.md змін `seed-*`); у дужках — можлива перевірка.

- `theme-contract` «A theme never changes the host» (check `host-theme-independent`: `drvPath` хоста однаковий при кожній темі реєстру в `state.json`).
- `theme-contract` «A fixed appearance is written for apps» (check `look`: `dconf.settings` і `look.json` кожної теми за її `appearance`).
- `keybindings` «Core binds call the theme's roles», сценарій «Optional role left empty» (check `binds-empty-role`: тестова тема без опційної ролі не має її бінда).
- `dangonix-cli` «Global flags precede the command», «Help, completions and the command list come from the table» (help і `commands`), «Every command prints one result» (конверт read-команд, warnings на stderr) і «Exit codes» (2; 3 — VM subtest `dangonix-transactions`) (check `cli-usage`: виклики з fixture-конфігом без VM).
- `dangonix-cli` «Every mutating command plans under --dry», частина «без змін» (check `cli-dry`: `--dry` на кожному рядку таблиці не змінює файлів і профілів).
- `dangonix-cli` «check has four modes» (негативний тест у scratch-копії: бите посилання, помилка shellcheck → exit 1 з `check: <step> failed`).
- `dangonix-transactions` «State and host commands run as one locked transaction»: чужий користувач → exit 4 до першого кроку; `runtime`-команди без lock і журналу (VM subtests).
- `dangonix-transactions` «A transaction outlives its caller»: без systemd user manager — warning і транзакція в cgroup викликача (VM subtest без `user@1000`).
- `dangonix-transactions` «A failed recovery exits 3 with the commands to finish by hand» (VM subtest: відновлення, що навмисно падає → exit 3 і `manual`).
- `dangonix-transactions` «Transaction steps run in a fixed order»: незмінений хост → `activate-host` `skipped`; збій build нічого не активує (VM subtests: варіант без змін хоста, варіант, що не збирається).
- `dangonix-transactions` «An irreversible step needs a confirmation» (VM subtest: `foundry import` без TTY і `--yes` → exit 4, store без змін).
- `dangonix-transactions` «theme touches only home» (VM: `world()["system"]` той самий після `theme`).
- `dangonix-transactions` «update checks and never switches» (VM subtest: `update` з падінням check повертає `flake.lock`).
- `dangonix-transactions` «The Foundry preflight runs wherever the host is built»: без ZIP → `failedStep: "preflight"` до build (VM subtest).

## Відкладено

З design §14; не беремо, доки не з'явиться причина.

- `dangonix.textSize` (одна опція для shell, GTK і терміналу) і Qt QML agent skill (TheQtCompanyRnD/agent-skills), до першої власної Quickshell-теми.
- `dangonix display`: zoom і scale з CLI (поки лише бінди).
- OCR, color picker, запис екрану.
- Agent hotkey, tmux layouts, worktree helpers, timed passwordless sudo.
- Calculator/emoji hotkeys, LocalSend, Wi-Fi QR, web apps, reminders, screensaver.
- Генератор теми зі скріншота й інтерв'ю (vision, «Довгострокова ідея»).
- Збереження даних і шифрування (колишня кампанія III), відкладено 2026-12-16; порядок важливий: restic на зовнішній HDD → перевірене відновлення → перевстановлення з LUKS (disko) → Plymouth → Secure Boot (lanzaboote) → TPM2+PIN → друга копія в хмарі; знімки `/home` (розмова 2026-10-16).
