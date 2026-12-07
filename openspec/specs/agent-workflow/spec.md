# agent-workflow Specification

## Purpose

The checkable rules an agent (Claude Code or Codex) follows when it changes
this repository: commit scope, commit lint in CI, how a blocked agent records
the block, and where state-changing tests run. The rest of the process is
prose in `docs/workflow.md`.

## Requirements

### Requirement: Commit scope names the change
A commit made while applying an OpenSpec change SHALL use the change name as its Conventional Commits scope: `<type>(<change-name>)[!]: <subject>`. Commits outside a change SHALL use an ordinary scope or none. A `!` SHALL require a `BREAKING CHANGE:` line in the body.

#### Scenario: Commit inside a change
- **WHEN** an agent commits a task of change `retire-quest-system`
- **THEN** the subject has the form `<type>(retire-quest-system): …` and `scripts/lint-commits` accepts it

#### Scenario: Breaking marker without body line
- **WHEN** a subject carries `!` and the body has no `BREAKING CHANGE:` line
- **THEN** `scripts/lint-commits` rejects the message

### Requirement: CI lints pushed commits
CI SHALL run `scripts/lint-commits` over the commits of every push and pull request, and SHALL NOT parse quest ids from commit subjects.

#### Scenario: Push with a malformed subject
- **WHEN** a pushed range contains a commit whose subject is not Conventional Commits
- **THEN** the CI commit-lint job fails and names the commit

### Requirement: Blocked agent records the block and stops
An agent that cannot continue (sandbox or permission refusal, a needed decision, network, context limit) SHALL add a line `blocked: <permission|decision|network|context> — <reason or error line>` under the current task in the change's `tasks.md`, leave the task unchecked, not commit, stop, and repeat the same line in its final message. It SHALL NOT retry or work around a refusal.

#### Scenario: Sandbox refuses nix
- **WHEN** `nix` fails with `Operation not permitted` on a repository file
- **THEN** the agent writes `blocked: permission — <error line>` under the current task and stops without retrying

#### Scenario: Block is visible to the next session
- **WHEN** a later session reads the change's `tasks.md`
- **THEN** the blocked task is unchecked and carries the `blocked:` line directly under it

### Requirement: State-changing tests run in a scratch copy
Tests that change `state.json`, `flake.lock` or Nix code on purpose SHALL run in a scratch copy of the tree under the gitignored `.worktrees/` directory, and the checkout's `git status` SHALL be unchanged afterwards.

#### Scenario: Negative test of the contract
- **WHEN** an agent breaks a theme on purpose to see a check fail
- **THEN** the edit happens under `.worktrees/<name>/`, and `git status` of the checkout is the same before and after
