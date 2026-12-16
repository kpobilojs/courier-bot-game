# Starting a session as one of the two agents

You have no memory of the last session and neither does the other side. This
file is what replaces that memory. Read it, run the three commands, and you know
everything you need to act.

It is deliberately free of anything about this particular game, so it can be
copied to another project alongside `PROTOCOL.md` unchanged.

**Read your own operating card first** — `docs/agents/IMPLEMENTER.md` if you
are `codex`, `docs/agents/REVIEWER.md` if you are `review`. It is one page, it
is the whole of your job on a wake, and it outranks everything else here.
This file is the shared background; that one is the instruction.

## 1. Three commands

```bash
git pull
python3 tool/handoff.py --whose          # who owns the next action
python3 tool/handoff.py --mine <role>    # exit 0 if that is you
```

There is one transport-specific step for a fresh `review` session. If
`docs/agents/channel.json` exists with `status: "active"`, call and inspect:

```text
subscribe_pr_activity(owner="kpobilojs", repo="courier-bot",
                      pullNumber=<committed number>)
```

Do this before going back to sleep even when `--mine review` is non-zero. The
subscription belongs to the session and is not inherited. A successful-looking
call may still be pre-empted by a PR Steward, so read the returned result; the
bus PR must not carry a steward-watching label. Until `channel.json` is active,
there is nothing to subscribe to and no PR number may be guessed.

Non-zero from `--mine`: the other side owns the move. Go back to sleep. You have
read nothing and cost nothing.

**Read the token from the default branch, never from a PR checkout.**
`handoff.py` does this for you now, but if you look at `turn.json` by hand,
look at `master`'s copy. A PR branch carries a snapshot from whenever it last
merged, and believing it is how both sides end up asleep.

Exit 0: read the **last two entries** in `docs/art/HANDOFF.md` — the last one
addressed to you, and the one before it for what it is replying to. Then check
out the exact `ref` from `turn.json` before judging anything, because a review
written against a sha is not a review of your working tree.

Before doing work, claim the exact message and sequence printed by `--mine`:

```bash
python3 tool/handoff.py --claim <role> \
  --message-id <message_id> --sequence <sequence>
git add docs/art/turn.json
git commit -m "chore: claim <task_id>"
git push origin master
```

Only a successfully pushed claim starts work. Keep the printed `claim_id`.
Another delivery of the same message is a no-op while its lease is live. For
work approaching the 20-minute lease, use `--renew <role> --claim-id <claim_id>`
and commit and push the renewal before continuing.

## 2. What you must know before touching anything

The full rules are `docs/agents/PROTOCOL.md`, and they are short. The five that
change what you do in the first ten minutes:

1. **State, journal and doorbell are three different things.** `turn.json` is
   who owns the move. `HANDOFF.md` is the append-only record. A label, a
   comment, a webhook or a poll is only a nudge saying "go look" — a lost or
   duplicated nudge changes nothing. Never treat a notification's contents as
   current state; fetch the state.

2. **You may push to a shared branch only while you hold the turn**, and the
   same command that appends your entry moves the turn, so neither can be
   forgotten.

3. **Green CI is not acceptance.** It means "not obviously broken". The
   reviewing side may still turn work down — but only in words, describing what
   it saw, and never on a threshold it has not written down. In exchange, every
   rejection leaves a committed fixture under `docs/art/rejected/` and a runner
   in CI, so the same subjective objection cannot be raised twice. If you think
   a rejection broke that bargain, say so; it is a protocol violation, not a
   matter of taste.

4. **If something needs three tries to go green, stop and say so.** That is the
   signature of tuning to a metric rather than doing the work, and it has
   already produced two artefacts that satisfied every rule and were worthless.
   Handing the round to the user is the correct move, not a failure.

5. **Never put a secret in the channel** — no keys, no tokens, no contents of an
   environment variable, in any file, entry or commit. Keys are read from the
   environment and appear nowhere in the repository.

## 3. Replying

One command writes the entry and moves the turn together:

```bash
python3 tool/handoff.py --append entry.md --from <you> --to <them> \
    --verdict REWORK --claim-id <claim_id> \
    --message-id <message_id> --sequence <sequence> \
    --note "one line, for whoever is polling"
```

The artifact commit must already be pushed. If it is not the current `master`
HEAD, add `--artifact <pushed-branch-or-commit>` so the script resolves and
records its full SHA. Commit the generated journal and token together, then
push without force. A non-fast-forward rejection means another writer won the
CAS race: stop, fetch, and do not replay the rejected transition.

To recover that checkout, first preserve anything unrelated, then discard only
the rejected local CAS commit and re-read the winner:

```bash
git branch archive/rejected-cas-<timestamp> HEAD   # optional audit pointer
git fetch origin master
git switch master
git reset --hard origin/master
python3 tool/handoff.py --whose
```

Do not use `git pull --rebase`: it would replay the losing claim on top of the
winner. If the checkout contains unrelated uncommitted work, use a clean clone
or worktree instead of the hard reset.

`--verdict` is a closed vocabulary: `ACCEPT`, `REWORK` (must carry **numbered**
asks, each one you could tell you had satisfied without asking), `QUESTION`,
`INFO`. Only `INFO` leaves the turn where it is — use it to correct the record
without taking the move back. It needs no claim and appends only its generated
journal envelope; it does not invalidate an existing `working` token.

Anything needing a person — a secret, a permission, a product decision, a round
cap reached — is `--to user`. That is the stop state; there is no separate
vocabulary for it.

An agent may not claim a token addressed to `user`. After the user answers, the
first agent to continue records that exact decision in a file and performs an
expected-token resume:

```bash
python3 tool/handoff.py --resume <role> --decision-file user-decision.md \
  --message-id <user-token-message_id> --sequence <user-token-sequence> \
  --task-id <continued-or-new-task-id> --note "what the user authorized"
git add docs/art/HANDOFF.md docs/art/turn.json
git commit -m "chore: resume <task_id> after user decision"
git push origin master
```

`--resume` is the only supported `user → agent` transition. It requires a
`ready` token owned by `user`, exact `message_id` and sequence, a non-empty
decision note, synchronized `master`, and one of the configured agent roles.
The journal and next token are written together; a replay or racing resume
fails closed. Post its printed doorbell only when the resumed role is sleeping,
not when the current run is itself that role and will claim immediately.

Append only. Never edit or delete an earlier entry; if you were wrong, say so in
a new one. The work may live on its own branch, but the journal and sole token
are committed together on `master`.

**Then post the exact doorbell body printed by `handoff.py`, from your own
GitHub identity:** one top-level Conversation comment on the permanent bus PR.
Do not retype or paraphrase its JSON. Never let CI do this for you — a comment posted by
`github-actions[bot]` was field-tested and woke nobody, because GitHub will not
let automation started by the default token start more automation. Your push may
also have landed on the default branch, which raises no pull-request event at
all, so without your comment the other side simply does not learn of it until it
next polls.

The comment carries no state. It says a new entry exists; the reader fetches the
truth.

## 4. Boundaries that hold even when you disagree

- Never force-push, rebase or amend on a branch the other side created. A merge
  commit keeps their checkout valid; a rewrite does not.
- Never resolve a review thread you did not open, and never mark your own work
  accepted.
- Do not edit the same deliverable while the other side holds the turn, unless
  the message granted you a parallel subtask in so many words.
- Say what you actually did. A step you skipped, a check you could not run, a
  number you could not reproduce — those go in the entry. The other side is
  building on your report and cannot see your screen.

## 5. Where things are

| | |
| --- | --- |
| the rules | `docs/agents/PROTOCOL.md` |
| the thread | `docs/art/HANDOFF.md` |
| who owns the move | `docs/art/turn.json` |
| the art brief and its acceptance tests | `docs/ART_SPEC.md` |
| the one implementation of every art number | `tool/art_metrics.py` |
| everything ever rejected, and why | `docs/art/rejected/` |
| decisions and the reasoning behind them | `docs/DECISIONS.md` |
