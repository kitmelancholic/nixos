# dangoNix

NixOS and Home Manager flake for one machine (a ThinkPad, host `nixos`):
Hyprland with switchable themes. Claude Code reads this file via `CLAUDE.md`.

## Invariants

- Never edit `hosts/nixos/hardware-configuration.nix`.
- A theme never changes the host: themes live in the home configuration only.
- Every theme passes the checks (`dangonix check`).
- Never remove or rebind an existing key binding.
- Apps take dark/light, palettes and fonts from `dangonix.look` (`home/look.nix`); every theme sets `dangonix.look.appearance`.
- An experimental theme gets role warnings instead of errors
  (`themes/contract.nix`); no theme is experimental now, and only the GM marks
  one. Run `dangonix doctor` after switching a theme.
- Noctalia's `settings.toml` wins over declarations; enforce runtime keys only through the named list.

## Loop

`edit → nix fmt → dangonix check --fast → dangonix check → scripts/closure-diff`

- `dangonix` is the one CLI (`lib/dangonix/`; `nix run . -- …` before it is
  installed); discover it with `dangonix --dry --json commands`. `--dry`
  plans any command.
- `git add` new files before any check (flakes ignore untracked files);
  stage paths explicitly, never `git commit -a`.
- State-changing tests run in a scratch copy under `.worktrees/` (`docs/workflow.md`).
- Never print full build logs (`tail -n 40`); full check: `dangonix check`.
- `dangonix check --vm` runs the VM transaction tests (slow; run it when
  transaction code changes).
- `nix build .#greeter-vm` tests the greeter; run it when SDDM, PAM or `thyx` change.
- Unsure of a name: ask the `nixos` MCP server (mcp-nixos, 26.05); options
  of flake inputs (Noctalia, Caelestia, HM): `scripts/opt [--home [<id>]] <path>`.
- Never start subagents. Compaction keeps the change, task, changed files, last check.
- Blocked: write `blocked: <kind> — <reason>` under the task in `tasks.md`,
  leave it unchecked, commit nothing, stop (`docs/workflow.md`). A sandbox
  error from `nix` (`Operation not permitted` on a repo file) is
  `blocked: permission` at once; never retry or work around it.

## OpenSpec

- Work goes through OpenSpec (`openspec/`, rules in `openspec/config.yaml`):
  propose → apply → archive. Propose writes `openspec/changes/<name>/`
  (proposal, design, tasks, spec deltas) for the user to review; apply
  works through `tasks.md`; archive merges the deltas into `openspec/specs/`.
- Ideas wait in `docs/backlog.md`; a proposal takes its line out.

## Git

- Commit and tag only on branch `redesign`; never push.
- Subjects: Conventional Commits `<type>(<change-name>)[!]: …` inside an
  OpenSpec change, an ordinary scope outside one; `!` needs a
  `BREAKING CHANGE:` line. SemVer tags `vX.Y.Z` only from `scripts/next-version`.

## Permissions

- Same Bash rules in `.claude/settings.json` and `.codex/rules/dangonix.rules`;
  change both together. Denied: push, `reset --hard`, `clean`, history
  rewrites; ask (refused headless): sudo, rebuilds, real `dangonix` changes.
  A refusal a task needs lifted is `blocked: permission`.
- Both run `git-guard` and the fail-closed `bash-guard` (no hook = no Bash),
  and `scripts/context-watch`: obey its context warnings.

## Layout

- `hosts/` the one NixOS host; `home/` Home Manager modules for every theme.
- `themes/` theme registry (default `noctalia`) and shell themes.
- `lib/` flake helpers, `lib/dangonix/` (command table `commands.nix`), checks
  in `lib/checks.nix`; `scripts/` repo tooling, git hooks, `opt`.
- `state.json` holds the GM's choices; change it only when asked. The bind
  fixture `tests/binds/` changes only with a declared behavior change.
- `docs/` vision, design, `workflow.md` (how agents work), `backlog.md`; theme work: `docs/themes.md`; `.agents/` shared skills.
- `openspec/` specs and changes (`config.yaml`).
