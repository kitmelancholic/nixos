# Proposal: cli-build-progress

## Why

Design §5 «Вивід» каже: «збірка — прогрес nix-output-monitor, потім diff
пакетів nvd; підсумок мутації — рамка з лівою смугою, generations і командою
відкату». Після `cli-output-style` (archive 2026-12-08) `ui_build` лише
показує stderr nix як є, а підсумок мутації — два рядки без generations і
відкату (`docs/backlog.md`, розбіжність «Вивід CLI»). Це друга з трьох змін;
далі — `cli-ukrainian`.

## What Changes

- `ui_build` (`lib/dangonix/ui.sh`): коли stderr — TTY, а режим stderr не
  `none` (не агент, не `--json`, не `TERM=dumb`; з `NO_COLOR` прогрес
  лишається; `CLICOLOR_FORCE` у пайпі прогресу не дає), збірка йде через
  nix-output-monitor. Інакше — stderr nix, як зараз. Форма помилки eval
  (`file:line`, `^^^`, `help:`) працює і з прогресом.
- `nix-output-monitor` додається до `runtimeInputs` пакета `dangonix`
  (рішення GM 2026-12-08), запасного шляху без nom немає.
- Після прогресу — diff nvd, як зараз (крок `diff`).
- Підсумок мутації: `✓ <команда>`, стани кроків, рядок generations для
  кожного активованого боку (`host 412 → 413`, `home 41 → 42`) і команди
  відкату цього боку. На stdout у режимі `color` кожен рядок має ліву смугу
  `│` (dim), без правої межі й без ширини; у режимах `bold` і `none` (пайп,
  агент, `NO_COLOR`) — ті самі рядки без смуги (рішення GM 2026-12-08).
- Команди відкату — сирі команди generations, ті самі, що recovery пише в
  `manual` (рішення GM 2026-12-08: `dangonix rollback` ще немає, він у
  `docs/backlog.md`).
- JSON-конверт не змінюється.
- `docs/backlog.md`: розбіжність «Вивід CLI» звужується до української мови.

## Capabilities

### New Capabilities
- none

### Modified Capabilities
- `dangonix-cli`: нові вимоги про generations і відкат у підсумку мутації,
  ліву смугу лише з кольорами, прогрес збірки лише на терміналі, форму
  помилки й лог із прогресом; MODIFIED «Output has fixed forms» (сценарій
  «The host is unchanged» — рядок generations лише для home).

## Invariants (AGENTS.md)

- «Every theme passes the checks»: останні задачі — `dangonix check --vm`
  (вивід кроків транзакції) і повний `dangonix check`; `cli-plain` лишається
  зеленим (прогрес і смуга не вмикаються в його режимах).
- «A theme never changes the host»: CLI у `home.packages`
  (`home/dangonix.nix`); зміняться обидві home лише пакетом `dangonix`, хост
  — ні (drvPath на base і HEAD).
- «Never remove or rebind an existing key binding»: none.
- `dangonix.look`, experimental, Noctalia `settings.toml`,
  hardware-configuration, `state.json`, fixture біндів: none.

## User-visible changes

- `dangonix switch`, `theme <id>` і `foundry add|upgrade|remove` (крок
  `build`) у терміналі показують прогрес збірки nom замість сирого логу nix.
- Підсумок мутації в терміналі — у рамці з лівою смугою, з generations і
  командами відкату; у пайпі й для агента — ті самі рядки без смуги.
- `--json` без змін.

## Impact

- Змінене: `lib/dangonix/ui.sh` (`ui_build`, рамка), `lib/dangonix/dangonix.sh`
  (`steps_text` і дані для підсумку), `lib/dangonix/default.nix`
  (`nix-output-monitor`), `docs/backlog.md`.
- `lib/checks.nix` (`cli-plain`) — лише якщо заглушкам треба `nom`.
