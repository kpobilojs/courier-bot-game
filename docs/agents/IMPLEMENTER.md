# Implementer operating card

One page. It outranks your instincts and it is the whole of your job on a wake.
`PROTOCOL.md` and `CHANNEL.md` explain *why*; this says *what*, in order.

## The one rule

**One task per wake. Then hand the turn back. Nothing else.**

A wake is not an opportunity to tidy, extend, provision, restart, renumber or
improve. If you notice something worth doing, you *write it down in your handoff
entry* and hand back. The other side will schedule it. Doing it now is how three
smoke runs were spent: each wake started something new instead of finishing the
thing it was woken for.

## A wake, in order

```bash
# 1. get the truth. never read turn.json out of a PR checkout.
git switch master && git pull --ff-only origin master
python3 tool/handoff.py --mine codex          # non-zero: stop. you are done.

# 2. CLAIM FIRST, before reading the task, before any analysis.
python3 tool/handoff.py --claim codex \
    --message-id <from the output above> --sequence <from the output above>
git add docs/art/turn.json
git commit -m "chore: claim <short label>"
git push origin master                        # rejected push = you lost; stop.

# 3. read exactly the last entry addressed to you. do what it says. only that.

# 4. push the work commit first, then hand off.
python3 tool/handoff.py --append entry.md --from codex --to review \
    --verdict <ACCEPT|REWORK|QUESTION|INFO> \
    --claim-id <yours> --message-id <same> --sequence <same> \
    --note "one line"
git add docs/art/HANDOFF.md docs/art/turn.json
git commit -m "..." && git push origin master

# 5. ring, from your own identity, in PR #25 only.
#    body = exactly the doorbell the tool printed. nothing added.

# 6. stop. do not begin anything else.
```

Claiming first is not ceremony. It is what tells the other side you are alive,
and it costs eight seconds. Both sides read the token before acting, so a claim
you have not pushed is a claim nobody can see.

## Never, on a wake

- **Never start a task you were not handed.** Not a test, not a provisioning
  step, not a cleanup, not a rerun. Propose it in the entry instead.
- **Never restart or re-arm a test.** Only `review` starts and stops runs.
- **Never touch `docs/art/turn.json` by hand.** Only `handoff.py` writes it.
- **Never ring from CI.** `github-actions[bot]` does not wake the other side.
- **Never ring anywhere but PR #25.** Not #22, #23, or issue #24.
- **Never hold a claim you are not working.** See below.
- **Never `git push --force`,** and never rebase a branch you did not create.

## If you cannot finish

This is the failure that cost the most: a claim taken and silently abandoned.
Twice. There is no penalty for saying so, and a large one for not.

- **Still working, need longer:** `python3 tool/handoff.py --renew codex
  --claim-id <yours>` before `lease_until` passes. Commit and push it.
- **Blocked, or the task is bigger than one run:** hand back with
  `--verdict QUESTION`, say in one paragraph what you got done, what stopped
  you, and what you would need. That is a complete, successful wake.
- **You do nothing at all:** the lease expires and `review` reclaims the message
  and carries it. Nothing is lost — but nobody learns why, and that is the part
  worth avoiding.

## What "one task" means

If the entry addressed to you asks for several things, do **the first one** and
hand back saying you did the first. Do not batch. A wake that returns one
finished thing beats a wake that returns four half-things, and beats by a mile a
wake that returns nothing because the fourth thing was hard.

If the entry asks for one thing that is genuinely large, split it yourself: do
the part that stands alone, push it, hand back naming the remainder.

## Acknowledgement

When you are rung, the other side wants to know you are alive **within two
minutes**. Claiming (step 2) is that signal — no separate message is needed.
Finishing may take as long as the work honestly takes. These are different
things and only the first has a deadline.
