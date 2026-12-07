# Design: role-command-escaping

## Context

- `home/hyprland/binds.nix:31`:
  `exec = command: if command == null then null else ''hl.dsp.exec_cmd("${command}")'';`
  Дія потім стає `lib.generators.mkLuaInline` (`lua-helpers.nix`) і
  потрапляє в `hyprland.lua` як сирий Lua.
- Це єдине місце, де довільний рядок теми підставляється в Lua-рядок
  (`git grep 'exec_cmd("${'`). Власні бінди тем пишуть Lua руками.
- `lib.generators.toLua { } "<s>"` (nixpkgs) дає Lua-літерал через
  `builtins.toJSON`: `"a \"b\" \\ c\nd"`; для рядка без спецсимволів —
  той самий `"…"`, що й зараз.
- Check `hyprland-<id>` робить `luac -p` і `Hyprland --verify-config` на
  готовому конфігу теми, тобто ловить зламаний Lua лише для наявних ролей.

## Goals / Non-Goals

**Goals:**
- Будь-яка однорядкова команда ролі доходить до `exec_cmd` дослівно.
- Нинішні дії та `hyprland.lua` не змінюються (фікстури, drvPath home).
- Перевірка на складних рядках, незалежна від того, що зараз у темах.

**Non-Goals:**
- Перевірка команд у `themes/contract.nix` (заборона `"` і `\`) — зайве,
  коли екранування є.
- Власні бінди тем (Lua-вирази, не рядки ролей).
- Пункт «Бінд без ролі тихо зникає» — окремий рядок backlog.

## Decisions

### D1. `lib.generators.toLua`, а не власне екранування
Готова функція nixpkgs, той самий формат `"…"` для простих рядків, тож
фікстури не рухаються. Відкинуто: Lua long string `[[…]]` — змінив би текст
усіх дій (фікстура) і ламається на `]]` у команді; власний `replaceStrings`
— дублює `toLua` і легко пропустити символ.

### D2. Helper `luaString` у `lua-helpers.nix`
`luaString = lib.generators.toLua { };` поруч з `lua`/`mkBind`, щоб check і
`binds.nix` брали одне й те саме. Поруч і `execCmd = command: "hl.dsp.exec_cmd(${luaString command})"` (уточнено в apply: інакше check не ловив би поломку самої дії). `exec` у `binds.nix` лишає обробку `null` і викликає `execCmd`.

### D3. Check `lua-escaping` — round-trip у Lua 5.4
`lib/checks.nix` бере `execCmd` з `lua-helpers.nix`, для списку складних
команд пише Lua-файл: заглушка `hl = { dsp = { exec_cmd = function(c) … end } }`,
кожна дія викликається, результат порівнюється з очікуваним рядком з окремого
файлу (`pkgs.writeText`), який Lua читає `io.open` — так перевірка не довіряє
самому екрануванню.
Простіший і точніший за `luac -p`: ловить не лише синтаксис, а й зміну
вмісту.

## Risks / Trade-offs

- [`builtins.toJSON` пише керівні символи, крім `\n`, `\t`, `\r`, як
  `\u00XX`; Lua 5.4 такого не знає] → команди ролей однорядкові; check
  покриває `\n`; інші керівні символи в командах не трапляються. Записано
  тут, окремої заборони немає.
- [Хтось обійде helper і знову напише `"${command}"`] → вимога в
  специфікації і check на складних рядках.

## Migration Plan

Нічого перемикати: `hyprland.lua` той самий. Відкат — `git revert`.
