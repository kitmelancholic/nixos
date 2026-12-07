# Design: executables-strict

## Context

- `lib/checks.nix`, `executables`: для кожного першого слова команди ролі
  `case /nix/store/*) ;;` (без перевірки), інакше `[ -e <home-path>/bin/$word ]`.
- `roleCommands` бере перше слово через `lib.splitString`, який зберігає
  string context (перевірено: `builtins.hasContext` на `${pkgs.hello}/bin/hello`
  після `splitString` → `true`), і `lib.escapeShellArgs` теж. Отже store path
  з `${pkg}` стає залежністю check'а і є в його sandbox.
- Зараз жодна роль не починається зі store path; усі програми — у
  `home-path/bin`.

## Goals / Non-Goals

**Goals:**
- `-x` замість `-e`; store path перевіряється, а не пропускається.
- Noctalia й Caelestia проходять без змін.

**Non-Goals:**
- Перевірка решти слів команди чи синтаксису shell.
- Шляхи поза `/nix/store` (наприклад `/run/current-system/sw/bin/...`) —
  як і зараз, вони мають бути в `home-path/bin`, інакше check падає.

## Decisions

### D1. Store path перевіряється в sandbox check'а
`[ -x "$word" ]` прямо в `runCommand`: шлях із string context є залежністю
і змонтований; літерал без context у sandbox не видно — це теж помилка,
бо такий шлях не гарантовано є в closure теми. Відкинуто: `builtins.pathExists`
під час eval — потребує IFD/realisation і не дає `-x`.

### D2. Окреме повідомлення для store path
`theme <id>: role command <word> is not an executable store path`, щоб
відрізняти від «not in home-path/bin». Старе повідомлення не змінюється
(специфікація і звички).

## Risks / Trade-offs

- [Тема з легітимним літеральним store path впаде] → так задумано:
  треба `${pkg}/bin/…`; повідомлення про це каже.

## Migration Plan

Нічого перемикати. Відкат — `git revert`.
