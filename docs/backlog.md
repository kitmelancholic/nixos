# Backlog

Кандидати на зміни OpenSpec (`openspec/changes/`), по рядку на пункт. Взяв
пункт у proposal - видали рядок у тому ж коміті. Порядок не означає
пріоритет.

## Знахідки судді c1q22

Огляд діапазону `c1r2..HEAD` (c1q22; `git show campaign-I-archive:docs/progress.md`).

- Caelestia (`coreBinds = false`) проходить перевірки без описів біндів і role keys.
- Експериментальні теми з порожніми ролями не перевіряються на других провайдерів (перевірка 3, `providers`).
- Перевірка 5 (`executables`) не робить `test -x` і приймає будь-який store path.
- `scripts/check` і `just` досі згадані в `pdf2md.md`.
- `fwupdmgr refresh` оновлює stamp і після збою.
- Команди ролей не екрануються в Lua (те саме, що пункт нижче в «Need review»).

## Need review

Подробиці й варіанти - `git show campaign-I-archive:docs/need-review.md`.

- Бінд без ролі тихо зникає: `home/hyprland/binds.nix` відкидає запис із роллю `null`; в experimental темі клавіша пропадає лише з warning.
- Команда ролі не екранується в Lua: `exec` у `home/hyprland/binds.nix` підставляє команду в Lua-рядок як є, `"` або `\` зламають `hyprland.lua`.

## Цілі колишньої кампанії II

З таблиці `git show campaign-I-archive:docs/remake.md` §4 (там «що отримаєш» і ризики).

- Cheatsheet: SUPER+F1 показує всі клавіші; `dangonix keys`.
- Zoom і масштаб: бінди на вільних клавішах.
- Caelestia за контрактом: друга тема з тими самими біндами.
- Clipboard: одна історія (текст і картинки), що переживає зміну теми; `dangonix clipboard`.
- Пакети командою: `dangonix pkg search|install` через `packages.json`.
- Search на SUPER+R: застосунки, команди `dangonix`, калькулятор, файли.
- Ощадливий режим енергії: на батареї сам, на мережі вручну.
- Ощадливий режим трафіку: на хотспоті iPhone не качає зайвого.
- Foundry-інстанси: кілька версій поруч; `dangonix foundry status`.
- Відбиток пальця: `sudo`, polkit, lock screen; `dangonix fingerprint …`.
- Вартовий: `dangonix security`, політика безпеки в `dangonix check`, firewall, Docker rootless, sandbox агентів.
- 1Password і SSH з Windows: ключі й токен `gh` в 1Password; `ssh kit@nixos` через Tailscale.
- Foundry для гравців: `dangonix foundry share` через Tailscale Funnel.
- Foundry і Docker на запит: без старту при boot; Docker rootless через socket activation.
- Попередження про батарею: рівно одне, як роль теми.
- Wallpaper Noctalia з репо.
- Дрібниці: git identity в конфігу, Proton-GE, без Discord (Vesktop лишається), оптимізація store.
- Відкат і прибирання: `dangonix rollback`, `dangonix clean` без шкоди Foundry.
- Фінальні доки: README = мануал.

## Інфраструктура

- Засів `openspec/specs/`: теми й контракт, бінди, `dangonix` CLI, транзакції (окрема зміна після `retire-quest-system`).
- Застарілі правила `.codex/rules/dangonix.rules`: `scripts/check`, `just`, `kit-profile`, `kit-theme`, `foundry*`.
