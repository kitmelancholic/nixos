# Tasks

Кожен коміт — `<type>(firmware-refresh-stamp): …` на `redesign`, файли
стейджаться явно, `git commit` окремою простою командою, перед комітом
`nix fmt` і `dangonix check --fast | tail -n 40`. Блокування — рядок
`blocked: <kind> — …` під таском (`docs/workflow.md`).

## 1. Підготовка

- [x] 1.1 Записати `base=$(git rev-parse HEAD)` до першого коміту зміни. Перевірка: значення в підсумку apply: `f624f39`.
- [x] 1.2 Прибрати з `docs/backlog.md` рядок «`fwupdmgr refresh` оновлює stamp і після збою.». Закомітити з `openspec/changes/firmware-refresh-stamp/` як `docs(firmware-refresh-stamp): propose keeping the stamp after a failed refresh`. Перевірка: `openspec validate firmware-refresh-stamp --strict --no-interactive` → valid; `scripts/lint-docs` → ok.

## 2. Код

- [x] 2.1 `cmd_firmware`: stamp і `refreshed=true` лише після exit 0 або 2; інакше warning, `refreshFailed=true`; `data.refreshFailed`; текст `metadata refresh failed (retried next run)` (D1, D2). Перевірка: `shellcheck lib/dangonix/dangonix.sh` чистий.
  - `shellcheck` не в PATH; перевірено через `dangonix check --fast` (розділ `shellcheck`).
- [x] 2.2 Проба зі заглушкою `fwupdmgr` у `PATH` (`$TMPDIR`, `XDG_STATE_HOME=$TMPDIR/state`, `bash lib/dangonix/dangonix.sh --json firmware`): exit 1 → stamp не створено, `refreshFailed` true, warning є; exit 2 → stamp є, `refreshed` true; stamp свіжий → refresh не викликано. Перевірка: висновок під таском.
  - Зібраний `.#dangonix` із заглушкою першою в PATH: exit 1 → `{"refreshed":false,"refreshFailed":true}`, warning `fwupdmgr refresh failed`, stamp немає, exit 0; exit 2 → `refreshed` true, stamp є; свіжий stamp → 0 викликів refresh; текст після збою — `metadata refresh failed (retried next run)`. Сирий `dangonix.sh --json` поза пакетом не працює (немає `DANGONIX_CONFIG`) — не стосується зміни.
- [x] 2.3 Закомітити: `fix(firmware-refresh-stamp): a failed refresh keeps the stamp`.

## 3. Інтеграція

- [x] 3.1 `openspec validate --all --strict --no-interactive` → усе valid.
- [x] 3.2 Повний `dangonix check | tail -n 40`. Перевірка: `check: ok (--full)`.
