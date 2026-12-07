# Proposal: stale-tool-refs

## Why

Після переходу на `dangonix` лишилися посилання на інструменти, яких у репо
вже немає: `docs/pdf2md.md` радить `just home-switch`, а
`.codex/rules/dangonix.rules` має правила для `scripts/check`, `just`,
`kit-profile`, `kit-theme`, `foundry*` і flake-застосунків `.#switch`,
`.#home-switch`, `.#foundry-check`. Немає ні `justfile`, ні `scripts/check`,
ні цих команд чи застосунків (`nix flake show`: лише `apps.default`). Пункти
«Знахідки судді c1q22» і «Застарілі правила» в `docs/backlog.md`.

## What Changes

- `docs/pdf2md.md`: `just home-switch` → `dangonix switch --home`.
- `.codex/rules/dangonix.rules`: прибрати правила для відсутніх команд —
  `scripts/check` (allow), `foundry-status` (allow), `just switch`,
  `just home-switch`, `nix run .#switch`, `nix run .#home-switch`,
  `kit-profile switch`, `kit-theme switch`, `foundry`, `foundry-stop`,
  `foundry-restart` (prompt), `nix run .#foundry-check` (allow).
  Правила `dangonix`, git, `sudo`, `nixos-rebuild` тощо не чіпаються.
- `.claude/settings.json` не змінюється: таких правил там немає (перевірено).
- `docs/backlog.md`: прибираються обидва рядки.

## Capabilities

### New Capabilities
- none

### Modified Capabilities
- none (специфікації не описують окремі правила Codex; `skip_specs`).

## Invariants (AGENTS.md)

- «Same Bash rules in `.claude/settings.json` and `.codex/rules/dangonix.rules`;
  change both together»: прибрані правила є лише в Codex-файлі, тож після
  зміни файли ближчі один до одного; правила `dangonix` звіряє check
  `commands` — він лишається зеленим.
- «Every theme passes the checks»: останній таск — `dangonix check`.
- Хост, теми, бінди, `dangonix.look`, experimental, Noctalia `settings.toml`,
  hardware-configuration, `state.json`: none.

## User-visible changes

- none для системи. Codex перестає згадувати неіснуючі команди; підказка в
  `docs/pdf2md.md` робоча.

## Impact

- `docs/pdf2md.md`, `.codex/rules/dangonix.rules`, `docs/backlog.md`.
