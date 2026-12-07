# Workflow for agents

How Claude Code and Codex change this repository. `AGENTS.md` holds the rules
in short; this file explains them. The checkable rules are also a spec
(`openspec/specs/agent-workflow/` once the change that wrote it is archived).

## Changes

Work goes through OpenSpec (`openspec/`, rules in `openspec/config.yaml`):
propose writes `openspec/changes/<name>/` (proposal, design, tasks, spec
deltas) for the GM to review; apply works through `tasks.md`, one commit per
logical step; archive merges the deltas into `openspec/specs/`. Ideas wait in
`docs/backlog.md`, one line each; the proposal that takes one removes its line
in the same commit. Commits made while applying a change use its name as the
scope: `feat(<change-name>): …`.

## Gate

`dangonix check` is the hard gate: `--fast` (doc links, shellcheck, flake
evaluation) before every commit, the full check as the last task of a change,
`--vm` when transaction code changes. CI runs `check --fast` and the builds, a
`commits` job (`scripts/lint-commits` over the pushed range) and an `openspec`
job (`openspec validate --all --strict`); run the latter locally with
`openspec validate --all --strict --no-interactive`. After the checks,
`scripts/closure-diff --names <rev>` lists the leaf derivations that changed;
wrapper derivations (`home-manager-files`, `home-manager-path`,
`home-manager-generation`, `etc`, `system-path`, `system-units`,
`nixos-system-*`) are never listed.

## Blocked

An agent that cannot go on (a sandbox or permission refusal, a decision only
the GM can make, the network, the context limit) writes one line under the
current task in the change's `tasks.md`, leaves the task unchecked, commits
nothing, stops and repeats the line in its last message:

```
- [ ] 3.2 Add the openspec CI job …
  - blocked: permission — nix: error: … Operation not permitted
```

Kinds: `permission`, `decision`, `network`, `context`. A refusal is never
retried or worked around.

## Hooks

Both CLIs run the same hooks: `scripts/hooks/git-guard` and the fail-closed
`~/.config/dangonix/hooks/bash-guard` before every shell command, and
`scripts/context-watch` after every tool call. The context hook warns once at
`DANGONIX_CTX_WARN` tokens (default 150000: stop exploring) and once at
`DANGONIX_CTX_HARD` (default 200000: finish if the check is one step away,
otherwise `blocked: context`). It never blocks. No hook stops a session.

## Shared rules

- *Scratch copy.* Tests that change `state.json`, `flake.lock` or Nix code on
  purpose run in a copy under the gitignored `.worktrees/`:
  `rev=$(git stash create); mkdir -p .worktrees/<name>; git archive "${rev:-HEAD}" | tar -x -C .worktrees/<name>`.
  Edit files there and evaluate `path:$PWD/.worktrees/<name>#…` (`path:`
  keeps nix from treating it as part of the checkout's git tree). Finish with
  `rm -r .worktrees/<name>`; `git status` of the checkout must be unchanged.
  `git worktree add` fails in Claude Code's sandbox (`.git/worktrees` is
  read-only).
- *Lock only drops.* After removing a flake input, `nix flake lock`, then
  `git show HEAD:flake.lock | jq --slurpfile new flake.lock '[$new[0].nodes[] | .locked.rev // empty] - [.nodes[] | .locked.rev // empty]'`
  must print `[]`.
- *Protected files.* `hosts/nixos/hardware-configuration.nix`,
  `.claude/settings.json`, `.claude/skills/`, `.mcp.json`, `.git/**` and
  `scripts/hooks/**` are not edited by agents. A task that needs one changed
  is a manual GM step with the exact diff or command.
- *Outside the checkout.* Reading a flake input's source may be refused; get
  its path with
  `nix eval --raw .#nixosConfigurations.nixos._module.specialArgs.inputs.<input>.outPath`.
- *Fixtures.* Tests that need fixtures run as a Nix check (`pkgs.runCommand`
  with copies inside the build sandbox), not on files in `/tmp`.
