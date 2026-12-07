# Design: stale-tool-refs

## Context

- Немає `justfile`, `scripts/check`, `kit-profile`, `kit-theme`, `foundry*`
  (поза `dangonix foundry …`); `nix flake show` дає лише `apps.default`.
  `just` є в профілі користувача, але без `justfile` у репо нічого не робить.
- Check `commands` (`lib/checks.nix`) звіряє лише правила `dangonix` у
  обох файлах; решта правил Codex не перевіряється.
- `.claude/settings.json` (sandbox не дає його писати) таких правил не має.

## Goals / Non-Goals

**Goals:** жодних правил і порад для неіснуючих команд.

**Non-Goals:** переглядати решту правил чи вирівнювати Codex і Claude
повністю; правити archived-документи (історія).

## Decisions

### D1. Видалити, а не замінити на `dangonix`-правила
Правила `dangonix` уже є і генеруються з таблиці команд (check `commands`);
дублювати їх не можна — check вимагає рівно визначений набір.

### D2. `dangonix switch --home` у `docs/pdf2md.md`
`just home-switch` перемикав лише home; `dangonix switch` має `--home`.

## Risks / Trade-offs

- [Колись з'явиться команда з тим самим ім'ям] → тоді правило додається
  разом із нею, в обох файлах.

## Migration Plan

Нічого перемикати. Відкат — `git revert`.
