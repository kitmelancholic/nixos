# Tasks

Кожен коміт — `<type>(stale-tool-refs): …` на `redesign`, файли
стейджаться явно, `git commit` окремою простою командою, перед комітом
`nix fmt` і `dangonix check --fast | tail -n 40`. Блокування — рядок
`blocked: <kind> — …` під таском (`docs/workflow.md`).

## 1. Підготовка

- [x] 1.1 Прибрати з `docs/backlog.md` рядки «`scripts/check` і `just` досі згадані в `pdf2md.md`.» і «Застарілі правила `.codex/rules/dangonix.rules` …». Закомітити з `openspec/changes/stale-tool-refs/` як `docs(stale-tool-refs): propose dropping references to removed tools`. Перевірка: `openspec validate stale-tool-refs --strict --no-interactive` → valid; `scripts/lint-docs` → ok.

## 2. Правки

- [x] 2.1 `docs/pdf2md.md`: `just home-switch` → `dangonix switch --home` (D2). Перевірка: `scripts/lint-docs` → ok.
- [x] 2.2 `.codex/rules/dangonix.rules`: видалити правила зі списку proposal (D1). Перевірка: `grep -nE 'scripts/check|"just"|kit-profile|kit-theme|"foundry|\.#(home-)?switch|foundry-check' .codex/rules/dangonix.rules` порожній; `nix build .#checks.x86_64-linux.commands` зелений.
  - Видалено рівно 12 правил зі списку proposal. Шаблон `grep` заширокий: лишаються лише `"foundry"` як аргумент правил `dangonix foundry …` / `nix run . -- foundry …` — вони потрібні (check `commands`). Без них `grep` порожній.
- [x] 2.3 Закомітити: `chore(stale-tool-refs): drop references to removed tools`.

## 3. Інтеграція

- [ ] 3.1 `openspec validate --all --strict --no-interactive` → усе valid.
- [ ] 3.2 Повний `dangonix check | tail -n 40`. Перевірка: `check: ok (--full)`.
