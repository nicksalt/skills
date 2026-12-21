---
name: catch-up
description: Get back into this thread, check whether the work still matters, and see what needs your decision.
disable-model-invocation: true
---

# Catch up

Assume the user has forgotten the thread. A catch-up alone is read-only. If they also asked for action, carry out only the authorized work and report the resulting state.

## Check what still matters

1. Recover the goal and why it matters. Find what changed since the user's last substantive message, including agent results. Carry forward older unresolved decisions.
2. Check live evidence for each relevant branch, PR, ticket, job and agent. On GitHub or Azure DevOps, check the target branch for an equivalent fix and look for another effort further along. Compare actual coverage before recommending dropping work. Keep any unique unfinished part visible.
3. Separate what's built, verified, merged and deployed. Check tests and unresolved reviews against the current PR head. Flag stale evidence or unavailable status and say what would resolve the uncertainty.

## Give a 15-second briefing

Lead with the goal and your verdict (continue, wait, or drop) and why. Then give:

- **Where it stands.** What changed for the user, what's running or blocked, and what remains unverified. Link each relevant PR by purpose.
- **Needs you.** Number every outstanding choice only the user can make, with your pick and the trade-off. Include enough evidence to decide here. If none, say so.
- **Next.** Recommend one concrete step. For superseded work, name the replacement and draft any useful message. For a stale PR, use takeover's modernize mode once authorized.

Aim for under 200 words. Go longer to preserve distinct decisions. Use plain language and an existing picture only if it explains the result faster. A recommendation alone authorizes no rebase, push, closure, message or cleanup.
