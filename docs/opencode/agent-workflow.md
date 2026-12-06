---
title: "Agent workflow with worktrees"
type: reference
status: draft
created: 2026-11-18
updated: 2026-12-06
tags: [opencode, worktrees, workflow, agents, git]
---

# Agent workflow with worktrees

Agents working on this repository should use OpenCode-managed worktrees and
pull requests, not the main working directory.

## Why worktrees

- **Isolation:** the `main` working directory and other agent sessions stay untouched.
- **Parallel work:** multiple agents can work on different branches at the same time.
- **Clean history:** every change arrives on `main` through a merge commit that
  preserves the original agent commit and its trailers.

## Creating a worktree

Use the OpenCode worktree tool. The worktree is created under
`~/.local/share/opencode/worktree/<session>/<name>` and checked out from the
current branch. Name it after the task or topic, for example:

- `macos-super-key`
- `opencode-workflow-docs`

After creating the worktree, move the session into it so tools operate there.

Worktrees provide isolation and parallelism, not a security boundary. A
compromised agent process can still run commands anywhere the user can. The
real controls are branch protection and least-privilege credentials.

## Branch naming

Create a branch in the worktree from `origin/main`, prefixed with `agent/`:

```bash
git fetch origin
git checkout -b agent/macos-super-key origin/main
```

If two sessions could pick the same topic, disambiguate with a short session or
date suffix, for example `agent/macos-super-key-2026-12-06`. Avoid spaces and
characters that are invalid in Git refs.

This makes agent branches easy to identify on the remote.

## Commit conventions

- Author: keep the human owner as the commit author for now. A dedicated
  bot/agent identity is planned but not implemented yet.
- Include `Assisted-by: opencode-go/<model>` in every assisted commit.
- Include `OpenCode-Session: <session-id>` when the session ID is known.
- Sign commits with the human signing key (1Password SSH agent), as today.

## Future: bot identity and signing

We intend to give agents their own GitHub bot account and SSH signing key so
agent commits can be verified without using the human's key. That is not
implemented yet. Open problems:

- Where the bot private key lives: 1Password with time-limited/session access,
  or an encrypted file outside the agent's home directory.
- Whether agent signing can be unattended or requires the human to be present.
- How branch protection treats unsigned agent commits in the meantime.

Until those are solved, the human remains the author and signer, and the
`Assisted-by:` / `OpenCode-Session:` trailers carry the agent attribution.

## Pull request flow

Agents must not commit directly to `main` or push to it. The flow is:

1. Work in the worktree on `agent/<topic>`.
2. Run `just check` (and `just fmt`) before committing.
3. Commit with the attribution trailers described above.
4. Push the branch and set its upstream:

   ```bash
   git push -u origin agent/<topic>
   ```

5. Open a pull request:

   ```bash
   gh pr create --fill --base main
   ```

6. Human reviews and merges with a merge commit.

Agents must not merge, approve, enable auto-merge, or run `gh pr merge` on their
own pull requests.

## Branch protection checklist

For every repository using this workflow, protect `main` in GitHub:

- Require a pull request before merging.
- Require at least one approving review.
- Dismiss stale approvals when new commits are pushed.
- Require status checks (at least `just check` / CI) to pass.
- Require conversation resolution.
- Allow **merge commits only**; disable squash and rebase merges for agent PRs.
- Disable force-push and deletion of `main`.

Git hooks are only local guardrails and can be bypassed. Branch protection is
where the rule is actually enforced.

## Bot account least privilege

The bot account that agents use should be able to push branches and open pull
requests, but must not have merge rights, admin rights, or the ability to change
branch protection. A compromised agent must not be able to approve its own work.

## Merge policy

Merge commits preserve the original agent commit, its trailers, and any
signature. Squash and rebase merges create new commits and can drop that
provenance. If a PR must be squashed, re-run verification and record the new
commit hash in the PR before merging.

## Finishing

After the PR is merged, remove the worktree:

```bash
git worktree remove <path>
```

or use the OpenCode worktree removal tool. The main working directory remains
the source of truth for long-lived state.

## Relationship to provenance

Worktrees make the provenance chain straightforward: the agent commit is
preserved in the merge commit, the PR records human approval, and CI checks run
on the branch before merge.
