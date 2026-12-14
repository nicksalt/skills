---
name: babysit-pr
description: Monitor a pull request on GitHub or Azure DevOps through review and CI, and fix the real findings. Use when the user asks to monitor, watch, or babysit a PR.
---

# Babysit PR

Many repos have AI review bots. They're helpful, even if they are not always
right.

## Waiting

Never write your own watcher, polling loop, or `sleep` loop. Use one watcher
per PR:

- **GitHub:** `watch_pull_request` in T3 Code, `pr-wait` everywhere else.
- **Azure DevOps:** `scripts/ado-pr-wait` (below), in T3 Code too.

Never run two watchers on the same PR. Every watcher on a GitHub account shares
one rate limit.

### In T3 Code: `watch_pull_request`

Handle the existing checks and comments first. Then call
`watch_pull_request` and end your turn. T3 Code wakes you with a message when
a check fails, the required checks pass, someone comments or reviews, or the
branch conflicts.

- **Only the thread that owns the PR watches it.** If you are a delegated
  child task (a reviewer, a Sol round, any `delegate_task` child), never call
  `watch_pull_request`. The parent owns the PR. Do not watch PRs you are not
  working on.
- **A wake is news, not a merge decision.** Check the merge gate yourself.
- **Unwatch when you hand off.** A watched thread stays in Working and out of
  the user's inbox. When you stop (ready, blocked, asking the user a question,
  or handing over a reply for them to post), call `unwatch_pull_request`
  first. A merge or close ends the watch on its own.
- **"Stopped watching, could not read it"** usually means GitHub's rate limit
  is used up. Run `gh api rate_limit --jq .resources.graphql` before you
  watch again. If `remaining` is near 0, wait for `reset` with one background
  command, then watch again. Never watch again in a tight loop.

### Everywhere else: `pr-wait`

Wait with `scripts/pr-wait` from this skill's directory (use its absolute
path).

```bash
pr-wait <pr> [--repo owner/name] [--until ready|green|any-change]
```

It prints one line per real event. It exits 0 when the `--until` condition is
met or the PR merges, 1 when it needs you (a required check failed, conflicts,
unresolved threads, PR closed), and 2 on bad input.

- `ready` (default): required checks green, Greptile or Macroscope reviewed the
  head, and no unresolved threads. Use this to babysit.
- `green`: required checks only. Use it when the repo has no Greptile or
  Macroscope.
- `any-change`: exit on the first event.

In Claude Code, run it with the Monitor tool (`timeout_ms: 3600000`), so each
line wakes you. Without a monitor, run it as one long command. It ends on its
own.

Start it again after you push, after you handle an exit 1, and after a resume.
It remembers what it already reported, so nothing that arrived in between is
lost. If it says another pid already watches the PR, do not start a second one.
Kill the old one only if its events do not reach you.

With either watcher: when an event needs no action, end your turn without a
message. Never post or say "still waiting".

### Azure DevOps: `ado-pr-wait`

Wait with `scripts/ado-pr-wait` from this skill's directory (use its absolute
path). It reads with the Azure CLI, so `az` must be logged in.

```bash
ado-pr-wait <pr-id> [--org URL] [--project NAME] [--until ready|green|any-change] [--interval 60]
```

It detects the organization and project from the checkout's remote. It prints
one line per event (policy state, new non-author comment, reviewer vote, merge
status). It exits 0 when the `--until` condition is met or the PR completes, 1
when it needs you (a blocking policy rejected, conflicts, abandoned, a reviewer
rejected or is waiting for the author), and 2 on bad input.

- `ready` (default): blocking checks approved, no active threads, no
  "waiting for author" vote. It exits 0 with `ready except required human
  approval` when only reviewer approval remains: that is a valid stop for
  `implement`.
- `green`: blocking checks only.

Run it with the Monitor tool in Claude Code, the same way as `pr-wait`. Start
it again after you push. ADO resets votes on push and reruns builds, so expect
policy events after every push.

Reply to bot threads per the `pr` skill's [COMMENTS.md](../pr/COMMENTS.md),
and resolve one (set its status to `fixed` or `wontFix`) only after the reply
posted. A person's thread stays `active` for the user to answer. Read the
repo's `docs/agents/pull-requests.md` for its review policy, for example a size
check that needs an independent approval and a manual requeue.

## GitHub rate limits

`gh pr create`, `gh pr view`, and `gh pr checks` use GraphQL. When GraphQL is
used up, the REST limit is separate and usually still has room. Use
`gh api repos/<owner>/<repo>/pulls/<n>` to read a PR, and
`gh api repos/<owner>/<repo>/commits/<sha>/check-runs` for checks.

## Reviews

Only act on checks and comments newer than the latest push. Verify every bot
finding against the source before changing code. Fix real findings and CI
failures, distinguish repository failures from infrastructure flakes, and reply
with a written reason when dismissing false positives.

If the repo has `.macroscope/check-run-agents/*.md`, read those rules before you
reply to a Macroscope finding. Its findings cite them.

CodeRabbit is advisory. Treat its findings like any other finding, but never
wait for it and never hold a merge for it.

If a review bot leaves feedback you believe is not worth addressing, reply with
a written reason and resolve the comment. Format every comment posted on the
user's behalf per the `pr` skill's [COMMENTS.md](../pr/COMMENTS.md).

A person's review comment gets the same verify-and-fix, but its reply goes to
the user as a draft, per [Bots and people](../pr/COMMENTS.md#bots-and-people).

Screenshots and videos help as well, when you have a way to upload them.

Keep the PR at the size the user's goal needs. Review loops tend to grow a
PR one cheap-looking fix at a time. Fix real bugs in the intended case.
Prove each fix before pushing, and commit a new test only if it clears the
repo's testing bar (do not add a test by default for every review-round fix).
Decline the rest with a written reason (citing the repo's testing bar when
declining test asks), and list them as follow-ups:
unneeded tests, guards for edge cases that do not matter, extra integration
or compatibility, and small performance costs. Prefer the fix that deletes or
narrows code. If review fixes start growing the PR meaningfully, stop
immediately and check with the user. When findings keep landing in one
component, stop at the round limit in the `implement` skill's
[Review rounds](../implement/SKILL.md#review-rounds).

## Base branch and merging

Keep an eye on changes to `main` and rebase when needed. `pr-wait` reports when
new base commits touch this PR's files, and when the PR becomes BEHIND or DIRTY.
`watch_pull_request` reports conflicts only, so check for BEHIND yourself
before you call the PR ready.
If an overlapping PR makes this one obsolete, stop monitoring, report it to the
user, and ask before closing the PR unless closure was explicitly authorized.

If nothing has changed, stay quiet rather than posting filler comments. Stop
when `pr-wait` exits 0, or in T3 Code when the merge gate passes on the latest
head.

A draft reply for the user is a hand-off. Once the fix is pushed, stop: in T3
Code unwatch so the thread reaches the user's inbox, and end your turn with
each draft, its thread link, and the state of CI on that commit. Watch again
when the user comes back. Until the user answers, the person's thread counts
as unresolved, so the PR is not ready.

Merge only when the user explicitly requested it;
otherwise report that the PR is ready. Right before a merge, run `git fetch` and
check the PR again. Never merge when it is BEHIND or DIRTY, or when base commits
that landed after the last green run touch this PR's files. Rebase, push, and
wait for green again.
