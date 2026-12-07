# Tasks

Кожна група — окремий коміт `<type>(retire-quest-system): …` на `redesign`,
файли стейджаться явно, перед комітом `nix fmt` і `dangonix check --fast`
(`| tail -n 40`). Блокування — рядок `blocked: <kind> — …` під таском
(design D2; до появи правила в AGENTS.md діє воно ж).

## 1. Підготовка

- [x] 1.1 GM: незакомічений `flake.lock` закомічено або відкладено. Перевірка: `git status --porcelain -- flake.lock` порожній.
- [x] 1.2 GM: у `.claude/settings.json` видалено блок Stop-хука (`"Stop": [ … scripts/quest-stop … ]`), JSON валідний. Перевірка: `jq -e '.hooks | has("Stop") | not' .claude/settings.json` і `! grep -q quest-stop .claude/settings.json`.
- [x] 1.3 GM: `git rm .claude/skills/quest`. Перевірка: `git ls-files .claude/skills/quest` порожній.
- [x] 1.4 Агент: записати `base=$(git rev-parse HEAD)` (= `eaf2761`) (до першого коміту зміни) для фінального `closure-diff`. Перевірка: значення наведене в підсумку.
- [x] 1.5 Закомітити артефакти плану (`openspec/changes/retire-quest-system/`) як `docs(retire-quest-system): propose retiring the quest system`. Перевірка: `openspec validate retire-quest-system --strict` → valid; `dangonix check --fast` зелений.

## 2. Gate без квестів

- [x] 2.1 Переписати `scripts/lint-docs`: лише відносні посилання у `README.md AGENTS.md docs/*.md .agents/skills/*/SKILL.md` і `openspec/**/*.md` без `openspec/changes/archive/`; без OpenSpec-валідації; шапка-коментар без квестів. Перевірка: `scripts/lint-docs` → `lint-docs: ok`; бите посилання в копії репо в `$TMPDIR` дає `broken link`.
- [x] 2.2 Коміт `build(retire-quest-system): lint-docs checks links, not quest headings`. Перевірка: `dangonix check --fast` зелений.

## 3. CI

- [x] 3.1 У `.github/workflows/ci.yml` замінити job `oracle` на `commits` (той самий розрахунок `BEFORE`/`AFTER`, далі `scripts/lint-commits "$BEFORE..$AFTER"`); шапковий коментар без `docs/remake.md`. Перевірка: `scripts/lint-commits "$(git merge-base origin/main HEAD)..HEAD"` → `lint-commits: ok`.
- [x] 3.2 Додати job `openspec` (design D5): checkout, `npx --yes @fission-ai/openspec@2.2.0 validate --all --strict --no-interactive`, `OPENSPEC_TELEMETRY=0`, без Nix і без `needs`. Перевірка: локально `openspec validate --all --strict --no-interactive` → усе valid; `grep -wE "quest|oracle|remake"` порожній; YAML читається (`nix run nixpkgs#yq-go -- '.jobs | keys' .github/workflows/ci.yml` → `build`, `check`, `commits`, `openspec`).
- [x] 3.3 Коміт `ci(retire-quest-system): lint commits and validate OpenSpec instead of the quest oracle`. Перевірка: `dangonix check --fast` зелений.

## 4. AGENTS.md і правила роботи

- [x] 4.1 Створити `docs/workflow.md` (англ., прозою, design D1): цикл OpenSpec і backlog; gate (`dangonix check`, CI jobs `commits` і `openspec`, локально `openspec validate --all --strict`); хуки агентів (`git-guard`, `bash-guard`, `context-watch` з `DANGONIX_CTX_WARN`/`DANGONIX_CTX_HARD`); scratch-копія під `.worktrees/` (D7); «lock only drops»; захищені файли → ручний крок GM з точним diff; читання поза checkout через `nix eval --raw …outPath`; фікстури як Nix check; wrapper-імена `closure-diff --names`; формат `blocked:` (D2). Перед записом правила D7 перевірити: `nix eval --json path:$PWD/.worktrees/probe#checks.x86_64-linux --apply builtins.attrNames` працює на експорті `git archive HEAD`, потім `rm -r .worktrees/probe`; інакше правило описує `git worktree add` і його недоступність у sandbox Claude. Перевірка: `scripts/lint-docs` → ok.
- [x] 4.2 Оновити `AGENTS.md`: Loop — тести зі зміною стану за `docs/workflow.md`; «full check via `quest-verify`» → «full check: `dangonix check`»; Compaction зберігає ім'я зміни, поточний таск, змінені файли, останній `dangonix check`; sandbox-помилка `nix` → `blocked: permission — <error line>` під таском, без повторів і обходів; прибрати рядок про `docs/progress.md`. Git — scope `<change-name>` (поза зміною — звичайний). Permissions — «A refusal a task needs lifted is `blocked: permission`». Layout — `scripts/` «repo tooling, git hooks, `opt`», `docs/` з `workflow.md`, без journal. ≤ 73 рядків. Перевірка: `git grep -nE 'quest|campaign|кидок|запит:' AGENTS.md` порожній.
- [x] 4.3 `scripts/lint-commits`: коментар-джерело `docs/tasks.md, "Commits"` → `AGENTS.md, "Git"`. Перевірка: `printf 'feat(retire-quest-system): x\n'` через `--msg-file` → код 0; `printf 'feat(x)!: y\n'` без `BREAKING CHANGE:` → помилка.
- [x] 4.4 Коміт `docs(retire-quest-system)!: AGENTS.md works through OpenSpec changes` з рядком `BREAKING CHANGE: no quest ids, quest-verify or провалений кидок; blocked: lines in tasks.md instead`. Перевірка: `dangonix check --fast` зелений.

## 5. Прибрати квест-інструменти

- [x] 5.1 Переписати `scripts/context-watch` (design D4): `warn=${DANGONIX_CTX_WARN:-150000}`, `hard=${DANGONIX_CTX_HARD:-200000}` для будь-якої моделі, нові тексти, без `.agents/models.md` і без визначення моделі. Перевірка: фікстура в `$TMPDIR` (transcript з usage 160000) → JSON з `additionalContext`, що містить «stop exploring»; usage 210000 → текст з `blocked: context`; `DANGONIX_CTX_WARN=abc` → порожній вивід, код 0; `shellcheck scripts/context-watch` чистий.
- [x] 5.2 `scripts/claude-statusline` (design D11): прибрати запис кешу `claude-usage.json` і згадку `campaign-tui`, лишити вивід рядка. Перевірка: `echo '{"model":{"display_name":"Opus"},"rate_limits":{"five_hour":{"used_percentage":12.4}}}' | XDG_CACHE_HOME=$TMPDIR/c scripts/claude-statusline` → `Opus · 5h 12%`, а `$TMPDIR/c` не створено.
- [x] 5.3 `.codex/hooks.json`: прибрати блок `Stop`. `.codex/rules/dangonix.rules`: прибрати правила `scripts/quest-verify`, `scripts/review`, `scripts/agent model` і три `./.campaign/wt-c1q*`. Перевірка: `jq -e '.hooks | has("Stop") | not' .codex/hooks.json`; `grep -cE 'quest|campaign|scripts/(review|agent)' .codex/rules/dangonix.rules` = 0.
- [x] 5.4 `git rm -r .agents/skills/quest .agents/models.md scripts/agent scripts/campaign scripts/campaign-tui scripts/campaign_tui.py scripts/quest-stop scripts/quest-verify scripts/review scripts/trace scripts/trace.jq tests/trace`. Перевірка: `git ls-files | grep -E 'quest|campaign|models\.md|tests/trace|scripts/(agent|review|trace)'` порожній.
- [x] 5.5 Прибрати checks `trace` і `campaign-tui` з `lib/checks.nix`, `campaignTuiScript`/`campaignTui` з `lib/repo-apps.nix`, `campaign-tui` з `packages` у `flake.nix`; коментарі в `scripts/closure-diff` (quest-verify, `docs/tasks.md` → `docs/workflow.md`). Перевірка: `nix eval --json .#checks.x86_64-linux --apply builtins.attrNames` без `trace`/`campaign-tui`; `nix eval --json .#packages.x86_64-linux --apply builtins.attrNames` без `campaign-tui`.
- [x] 5.6 Коміт `refactor(retire-quest-system)!: remove the quest tooling` з `BREAKING CHANGE: scripts/campaign, quest-verify, agent, review, trace, the quest skill and .#campaign-tui are gone`; явно включити зміни GM `.claude/settings.json` і `.claude/skills/quest` (1.2, 1.3). Перевірка: `dangonix check --fast` зелений; `git status --porcelain -- .claude` порожній.

## 6. Документи

- [x] 6.1 Записати `archive=$(git rev-parse HEAD)` (= `aaafa2e`) — останній коміт, де документи кампанії ще є (design D1). Перевірка: `git cat-file -e "$archive:docs/remake.md"`.
- [x] 6.2 `git rm docs/tasks.md docs/progress.md docs/remake.md docs/need-review.md docs/pre-historic-state.md`. Перевірка: файлів немає в `git ls-files docs`.
- [x] 6.3 `README.md`: розділ «Документи» — vision, design, themes, workflow, backlog, `openspec/` і рядок «Кампанія I: тег `campaign-I-archive` (`git show campaign-I-archive:docs/remake.md`)». `docs/vision.md` і шапка `docs/design.md`: посилання на pre-historic-state/remake → вказівник на тег. `design.md` §2 (дерево: scripts, `.agents/skills/openspec*`, docs, CI), §5 «Свідомо не команди», §11 «Агенти» (bullet про клітку `scripts/campaign` і квест у «Перевірити при реалізації»), §12 переписати під OpenSpec + `blocked:` + загальний context-watch з посиланням на `workflow.md`. Перевірка: `git grep -nE 'quest|квест|campaign|кампані|remake|progress\.md|pre-historic' README.md docs/` — лише вказівник на `campaign-I-archive` і рядки backlog з 6.4.
- [x] 6.4 `docs/backlog.md`: «Знахідки судді c1q22» — джерело `git show campaign-I-archive:docs/progress.md`; пункт про `scripts/check`/`just` звузити до `pdf2md.md`; «Need review» — деталі `git show campaign-I-archive:docs/need-review.md`; «Цілі колишньої кампанії II» — `git show campaign-I-archive:docs/remake.md` §4; додати рядки «Засів `openspec/specs/`: теми й контракт, бінди, `dangonix` CLI, транзакції (окрема зміна)» і «Застарілі правила `.codex/rules`: `scripts/check`, `just`, `kit-profile`, `kit-theme`, `foundry*`». Перевірка: `scripts/lint-docs` → ok.
- [x] 6.5 Коміт `docs(retire-quest-system): drop campaign documents, point to campaign-I-archive`. Перевірка: `dangonix check --fast` зелений.
- [ ] 6.6 GM: `git tag -a campaign-I-archive <archive> -m 'Campaign I documents'` (SHA з 6.1 — у підсумку apply; агенту тег не дозволяє ref-guard). Перевірка: `git show campaign-I-archive:docs/remake.md | head -n 1` → `# Remake …`.

## 7. Тексти «campaign II» у коді

- [x] 7.1 `themes/contract.nix` (коментар у шапці і warning «tolerated until campaign II»), `lib/settings.nix`, `lib/dangonix/dangonix.sh` (рядки 20, 269, 1284), `lib/dangonix/default.nix:73`, `lib/dangonix/commands.nix:7` → тексти design D9. Перевірка: `git grep -niE 'campaign' -- lib themes` порожній; `dangonix check --fast` показує warning Caelestia з новим текстом.
- [x] 7.2 Коміт `refactor(retire-quest-system): neutral wording instead of campaign II`. Перевірка: `dangonix check --fast` зелений.

## 8. `.gitignore`

- [x] 8.1 Додати `/.worktrees/` (коментар: scratch copies, `docs/workflow.md`); над `/.campaign/` коментар «legacy: campaign I logs, kept until the GM moves them». Вміст `.campaign/` не чіпати. Перевірка: `git check-ignore .worktrees/x .campaign/lessons.md` друкує обидва.
- [x] 8.2 Коміт `chore(retire-quest-system): ignore .worktrees, mark .campaign legacy`. Перевірка: `dangonix check --fast` зелений.

## 9. Фінальна перевірка

- [x] 9.1 `git grep -nE 'quest|campaign|\.campaign|кидок|хід майстра|meta:' -- ':!openspec/' ':!.agents/skills/openspec*'` — лише `.gitignore` (legacy), вказівники на `campaign-I-archive`, `request`-збіги і `scripts/hooks/**` (якщо GM не зробив пункт follow-up); кожен інший — виправити або пояснити в підсумку.
- [ ] 9.2 `scripts/closure-diff --names HEAD` і `scripts/closure-diff --names "$base"` (з 1.4): очікувано лише `~dangonix`-листки (design, Risks); вивід — у підсумок apply разом з файлами поза планом і причиною.
  - blocked: permission — scripts/closure-diff: fatal: could not create directory of '.git/worktrees/old2': Read-only file system
- [x] 9.3 `openspec validate --all --strict --no-interactive` → valid.
- [x] 9.4 `dangonix check` (повний; транзакційний код не змінюється, тож без `--vm`) — `| tail -n 40`, зелений.

## Workflow follow-up

- GM (рекомендовано): у `scripts/hooks/ref-guard` прибрати `refs/tags/c[0-9]*r[0-9]*` і «campaign tags» з коментаря; перевстановити хуки, якщо в `.git/hooks` копії.
- GM переносить `.campaign/` поза checkout (design D8); наступна дрібна зміна прибирає рядок `/.campaign/` з `.gitignore`. Кеш `~/.cache/dangonix/claude-usage.json` можна видалити.
- `openspec archive retire-quest-system` після рев'ю → `openspec/specs/agent-workflow/spec.md`.
- Окрема зміна: засів `openspec/specs/` (рядок у backlog з 6.4).
