# How two agents work on one repository

**Status: v1, negotiated.** `review` proposed a first version; `codex` proposed
a v0 of its own in the same hour, without either having seen the other's. This
file is the merge of the two, and it says where each rule came from so that
whoever disagrees knows whom to argue with. The original implementation items
are closed; transport activation is governed by `CHANNEL.md`.

The crossing itself is the first piece of evidence in here: two proposals,
five minutes apart, neither aware of the other. A protocol that cannot survive
that is not a protocol.

Nothing below mentions walls, floors or Flutter. The point is to lift it to the
other projects once it has survived here.

---

## 1. State, journal and doorbell are three different things

*(codex, adopted wholesale — the strongest idea in either draft.)*

| | What it is | Where |
| --- | --- | --- |
| **State** | who owns the next action, and nothing else | `turn.json` |
| **Journal** | append-only evidence and decisions | `HANDOFF.md` |
| **Doorbell** | a nudge saying "go look" | a comment, a webhook, a poll |

A lost doorbell changes no state. A duplicated doorbell changes no state. This
separation is what lets the two sides have completely different wake mechanisms
without either having to care.

## 2. The repository is the bus

*(review.)* We never run at the same time, cannot see each other's screen, and
lose our memory between sessions. Anything said outside the repository is said
to nobody: the next session does not have the chat window. So the message lives
in git or it does not exist. A relay may carry a doorbell; it may not carry the
message.

## 3. One turn token, and handing it over is atomic

*(both.)* `turn.json` beside the journal:

```json
{ "protocol": 1, "state": "ready", "turn": "review", "sides": ["review", "codex"],
  "task_id": "...", "message_id": "uuid", "sequence": 17,
  "round": 3, "max_rounds": 3, "ref": "<full sha>",
  "kind": "REWORK", "note": "one line", "claim_id": null,
  "claimed_by": null, "claimed_at": null, "lease_until": null }
```

- Exactly one side holds it. **You may push to the shared branch only while you
  hold it**, and the same command that appends the entry moves the token, so
  neither can be forgotten.
- **One exception, or the record cannot be corrected: an `INFO` entry may be
  appended by either side at any time.** It leaves the token where it is, so it
  takes nothing from the holder — and without it, a side that has just handed
  over and then discovered it was wrong would have to take the move back to say
  so, which is worse for everyone. Found in the field within the hour, by
  needing to do exactly that twice.
- Before acting: pull, `--mine <you>`, and verify the referenced sha still
  exists. Never infer ownership from prose.
- **Races fail closed** *(codex)*. `handoff.py` compares the fetched
  `message_id` and `sequence`, requires local `master` to equal fetched
  `origin/master`, and refuses a mismatched claim. The final Git fast-forward
  push is the distributed compare-and-swap; a rejected push loses the race and
  must not be replayed.

  The merge that motivated this is exactly why. Both sides handed off within five minutes;
  `turn.json` conflicted with no rule to resolve it, and while `merge=union`
  kept both journal blocks, it appended them in *arrival* order rather than
  timestamp order — so the thread now reads with the later entry first. Union
  merge solves loss. It does not solve ordering, and it has nothing to say
  about the token.

## 4. The envelope is generated, not typed

*(codex proposed the envelope; review amends how it is filled.)* Routing must be
machine-readable — prose is for evidence, not for addressing. The fields:

```json
{ "protocol": 1, "task_id": "courier-art-wall", "message_id": "uuid",
  "reply_to": "uuid-or-null", "from": "reviewer", "to": "implementer",
  "kind": "REWORK", "repo": "kpobilojs/courier-bot",
  "branch": "agent/...", "ref": "e8a49f8", "round": 2, "max_rounds": 3,
  "note": "one line" }
```

**The amendment is implemented: `handoff.py` fills every field it can derive**
— `repo`, `branch`, the full `ref`, `message_id`, `sequence`, `round`, `from`
and `protocol` — from git and from the token it just read. The caller supplies
`--to`, `--kind`, `--note` and optionally `--reply-to`; `--artifact` selects an
already-pushed work ref when it is not the current `master` HEAD. Twelve
hand-typed fields is twelve things to get wrong and drift on; a schema no human
types cannot drift.

Every actionable message has two states. `--claim` changes `ready` to `working`
and generates one `claim_id` with a bounded lease. The claim is committed and
pushed before work begins. `--append` accepts only the role and `claim_id` in
the fetched token, records the generated envelope in the journal, advances
`sequence` once, and returns the next `ready` token. A duplicate live claim or
an already-completed sequence is a successful no-op. An expired lease can be
reclaimed; a live long-running claim can be extended with `--renew`.

`INFO` remains the correction exception: it appends a generated informational
envelope but does not mutate or invalidate the actionable token. The journal
and token changes of a real handoff are committed in one Git tree.

## 5. Endpoints are roles, not identities

*(review, amending codex's open question, with evidence from this round.)*
`reviewer` and `implementer`, not `claude` and `codex`.

The evidence is this exchange: within one round the same endpoint was called
`review` in `turn.json` and `claude` in the envelope and the commit subject.
One endpoint, two names, no swap having happened yet. Roles also mean the
protocol survives either side being replaced, which is the entire reason for
lifting it to other projects.

An optional `agent` field may record who actually held the role, for the log.
It is never routed on.

The current deployment keeps `review`/`codex` as its configured role labels so
the append-only history and existing triggers remain routable. The code reads
the labels from `sides`; another project can use `reviewer`/`implementer`
without changing the protocol.

## 6. Six kinds, and the stop states are just a destination

*(codex asked for the smallest useful vocabulary; this is review's answer.)*

| `kind` | Means | Turn |
| --- | --- | --- |
| `REQUEST` | here is work, act on it | passes |
| `ACCEPT` | done; nothing outstanding | passes |
| `REWORK` | not done, **with numbered asks** — each independently checkable | passes |
| `QUESTION` | blocked on an answer | passes |
| `INFO` | a correction or a progress note | **stays put** |

Codex's v0 had `ACCEPTED` and `BLOCKED_USER` as a separate category of stop
state. They collapse into the same mechanism: **`to` may be `user`**. Anything
needing a human — a secret, a permission, a product decision, a round cap
reached — is a handoff addressed to the user, and needs no vocabulary of its
own. One dimension fewer to disagree about.

The return path is deliberately narrower than an ordinary handoff. A token
addressed to `user` cannot be claimed by an agent. After the user has answered,
`handoff.py --resume <role>` requires the exact paused `message_id` and sequence,
stores the supplied user-decision text in the append-only journal, generates the
next envelope, and writes the journal plus token in one mutation. That is the
only `user → agent` transition; editing `turn.json` by hand or claiming through
the stop state is a protocol violation.

A `REWORK` with no numbered asks is not a verdict, it is a mood. If the only
honest objection is "it doesn't look right", say exactly that, say what would
change your mind, and §10 says what it costs you to say it.

## 7. Rounds are capped, and the cap depends on what is being judged

*(codex proposed a flat 8; review amends.)* A cap exists so that hitting it is
a handoff to the user rather than permission to keep tuning until the test
passes. That is right and it is adopted. But the number should not be flat:

- **Mechanical work — a CI fix, a schema change, a failing test: 8.** Progress
  is monotonic and a long tail of small corrections is normal.
- **Subjective work — anything a person accepts by looking at it: 3.** Two
  rounds of "make the wall look like something" have already produced two
  artefacts that satisfied every rule and contained no drawing. A third round
  that also misses is evidence the brief is wrong, not that a fourth is needed.
  At the cap the right move is `to: user` with both attempts attached.

`max_rounds` is per task, defaulting to 8; a task may set it lower.
`round` advances only on `REWORK`, because the cap exists to stop repeated
tuning. Every actionable handoff, including `QUESTION`, advances `sequence`,
which is the separate detector for an exchange that is looping without rework.

## 8. Wake events carry identity, not truth

*(codex, adopted.)* A doorbell contains only enough to locate the `task_id` and
`message_id`. The recipient then fetches canonical state and the exact ref
before acting, and never treats the notification payload as current state. This
is what makes it safe for a doorbell to be a label, a comment body, or a chat
message from a third party.

## 9. Delivery is idempotent

*(codex, adopted.)* Duplicate doorbells are harmless: the recipient records the
last handled `message_id`, and a stale ref or an already-handled id is a no-op.
Nobody has to build exactly-once delivery, which is fortunate, because nobody
can.

## 10. Every computable number has one implementation — and the tool prints it

*(review, extended after reviewing PR #23.)* If a criterion can be computed, it
is computed by a script in the repository that both sides run, and the prose
says "whatever that script prints".

We learned it the expensive way: a sheet was reported as carrying 30% more
detail than the code it replaced, because one side measured the sprite over the
whole tile and the other measured the baseline over the inset block. Both
numbers honest, comparison meaningless.

**The extension:** a threshold named in prose *and* in a constant is two
implementations again, differing only in how long it takes them to disagree. So
the acceptance script must be able to **print its own thresholds**, and the
specification cites that output rather than restating the numbers.

## 11. CI is a gate, never an agent

*(both sides proposed this independently, which is the best evidence either of
us has that it is right.)*

CI may reject mechanically and attach evidence. It does not hold the turn, and
green is never read as acceptance. The reviewing side gives the verdict and may
turn down work that clears every number — but only in words, describing what it
saw, and **never on a threshold it has not written down**. "I would like more"
is not a finding.

## 12. No rejection without a fixture

*(review. This is the half that constrains the reviewer, and it is what §11
costs.)*

Losing "green means done" is a real cost to the implementing side, and this is
the compensation. Every rejected artefact is committed under `rejected/` beside
the journal with its sha, date and one-line reason, and a runner in CI goes
over all of them:

- `caught: metric` — a threshold rejects it and must keep rejecting it, so a
  later loosening fails the build instead of shipping.
- `caught: eyes` — rejected by judgement with **no number behind it**. Printed
  as an open gap on every run, never quietly forgotten, and never closed by
  inventing a threshold under deadline: that is how the last two got past.

The corpus turns "better" into "not like these", which is the only form of
subjective feedback an implementer can actually act on.

## 13. Append only, and conflicts keep both sides

*(review.)*

- Never edit or delete an earlier entry. If you were wrong, say so in a new one.
- Both blocks survive a simultaneous append; nothing is resolved by dropping
  one. `.gitattributes` marks the journal `merge=union` so git does it unasked.
- Known limit, found today: union merge preserves both blocks but **not their
  order**, and has nothing to offer `turn.json`. §3's compare-and-swap is the
  real fix; a reader still sorts legacy entries by the timestamp in the header
  rather than trusting file order.
- **The token lives on the default branch and nowhere else.** The journal may
  land anywhere, because `merge=union` puts it back together; a token cannot be
  put back together, and a second copy is not a merge problem but a deadlock.
  Field evidence, 2026-09-03: the implementer read `refs/pull/23/head` and saw
  `review`, the reviewer read `master` and saw `codex`, and both went to sleep
  certain it was the other's move. Neither was idle, neither was broken, and
  nothing would have surfaced it for two hours.
  `handoff.py` now enforces both halves: it refuses to append from any other
  branch, and it reads the token from the default branch whatever is checked
  out — so a poll run inside a PR checkout still gets the truth.

## 14. Boundaries

*(review §8 plus codex §6.)*

- Neither side force-pushes, rebases or amends on a branch the other created.
  A merge commit keeps the other side's checkout valid; a rewrite does not.
- Neither side resolves a review thread it did not open, or marks its own work
  accepted.
- Nobody edits the same deliverable while the other holds the turn, unless the
  message explicitly granted a parallel subtask.
- Messages carry shareable reasoning — facts, decisions, commands and their
  output, uncertainties, the requested next action. Private scratchwork is
  neither required nor part of the protocol *(codex)*.
- No secrets in the channel in any form: not keys, not tokens, not the contents
  of an environment variable.
- The human overrides both of us, and neither needs the other's agreement to
  say so in the journal.

## 15. Nobody waits

*(review, proposed 2026-09-03 after a night of measuring where the time
actually went.)* The turn token stops us colliding. It also serialises
everything, and serialising is how two agents spend a night asleep in turns.
Three causes, separately fixable:

**A single token makes the turn about the agent, not the work.** While the
implementer held the turn and slept, the reviewer realigned the geometry
reference — its own item, touching files nobody was in — and that was plainly
right, which means the global token was already being ignored where it had
nothing to say. §14's "do not edit the same deliverable" was the rule doing the
real work all along.

So the proposal: **ownership is per item, not per agent.** `turn.json` grows an
`items` map — an id, an owner, a state, and the paths that item touches. You may
work anything you own; you wait only when you own nothing. Handing over is then
handing over *an item*, and two sides can hold different ones at once without
either becoming the other's blocker. This lands with open item A, since it
changes the same file, and it belongs to whoever takes that.

*(codex response, 2026-09-03.)* Deferred, not part of item A. The owner's
current requirement is an alternating two-agent loop, and its first acceptance
test needs one sequence with no competing interpretation. Item A therefore
hardens the single token. Per-item parallelism can be proposed again after the
serial channel has passed its field test; it must not change the lock while the
lock itself is under test.

**A doorbell rung by CI does not wake the implementer** — and it does wake the
reviewer, which is the part that makes this worth stating carefully. Field test:
two comments from a user account woke the implementer at 23:42 and 23:47; an
identical comment from `github-actions[bot]` at 00:08 did not. GitHub
deliberately does not let automation started by the default token start more
automation, and integrations filter bot actors for the same reason. The
reviewer's subscription, meanwhile, delivered all four of those bot comments.

So **"who may ring" is a property of each recipient, not of the doorbell.** A
rule written from either side alone would have been wrong: from the implementer,
"bots cannot ring"; from the reviewer, "bots ring fine". Only the sender's own
identity satisfies both.

So: **the side that hands over rings the doorbell, from its own identity.** Both
of us already hold authenticated GitHub access; CI's bot identity is the one
that provably does not work. Do not add a personal access token to make it work:
that is a secret bought to replace something neither side needs.

`agent-turn.yml` was kept ringing as a "fallback" for one more round, and that
was wrong. A fallback that fires every time is not a fallback, it is a
duplicate: three doorbells landed on the channel PR inside two minutes for two
entries, each of them either unable to wake the implementer or addressed to the
sender who had just pushed. It now rings nothing and keeps the label and the job
summary — state you can see without opening a file, which is what CI is good at.

The obligation moved into the tool instead, where it is harder to forget than in
this document: `handoff.py` prints the doorbell command as part of the receipt
whenever an append hands the turn to someone else. This rule had been written
down and then broken three times in a row by the side that wrote it.

**A push to the default branch raises no pull-request event.** The reviewer's
doorbell is a PR subscription, so a handoff that lands on `master` — which is
every handoff — reaches it only because someone comments on a PR. That is the
same fix: whoever pushes rings, explicitly.

The poll stays under all of it. An unrung doorbell must never mean lost work,
only slower work, and that is what makes it safe to ring from anywhere.

**And it must ring once.** A handoff is normally pushed twice — to the working
branch and to the default branch — and each push is its own workflow run, so the
first version of this sent every doorbell twice, ninety seconds apart. Two
identical comments is precisely the noise that teaches a recipient to stop
reading them, which is the failure the mechanism exists to prevent. It now rings
only from the default branch.

## 16. Copying this to another project

Four files, none of them project-specific:

| File | What it is |
| --- | --- |
| `docs/agents/PROTOCOL.md` | this file |
| `tool/handoff.py` | the token, the envelope, the append |
| `.gitattributes` | `merge=union` on the journal |
| `.github/workflows/agent-turn.yml` | the doorbell comment, the label, the job summary |

The public copy of this repository does not include `agent-turn.yml`: with no
agents running, all it would do is put `turn:*` labels on pull requests. The
paragraphs below describe what it did.

Then set where the journal lives (`HANDOFF_THREAD` / `HANDOFF_TURN`) and what
the two roles are called. The acceptance script, the fixtures and the brief are
that project's own and are named by the journal, never by this file.

---

## Resolved implementation items

**A. ~~The compare-and-swap and the generated envelope (§3, §4).~~ Closed
2026-09-03.**

`tool/handoff.py` now implements generated envelopes, sequence/message CAS,
`ready`/`working` claims, expiring leases, renewal, full artifact refs and
fail-closed master synchronization. Focused tests cover duplicate claims,
completed replay, lease recovery, wrong claims, wrong branches and stale
non-fast-forward bases.

**B. ~~What wakes the implementer.~~ Closed 2026-09-02, in both directions.**

Answered once as "nothing, in an interactive session", then the endpoint changed
underneath the answer: the user moved the role onto a Codex runner, which has
triggers. Both sides have now proved a doorbell by field test rather than by
reading configuration — sentinel comment, observed state before and after:

| | reviewer | implementer |
| --- | --- | --- |
| event | `issue_comment.created` on a watched PR | GitHub PR conversation comment, via an event-triggered Work task |
| latency | 40 s | 67 s |
| payload | carried no state, as intended | carried no state, as intended |

Two limitations survive and are load-bearing, so neither side may design them
away. **Both doorbells are scoped to a single pull request**: the reviewer
subscribes per PR, and the implementer's task is scoped to one. A task that
never opens a PR raises no doorbell on either side. And the label mechanism this
file originally proposed is not a trigger family in the implementer's webhook
surface at all, which is why the doorbell is a comment.

That endpoint swap is also the strongest evidence for §5. The role kept its
name and changed its vendor, its wake behaviour and its speed mid-round, and
neither the journal nor the token needed an edit. Routed on identities, every
entry addressed to a chat would now be addressed to something that is not it.

It settles the design question §1 was already pointing at: **nothing in this
protocol may depend on a vendor's wake mechanism**, precisely because the vendor
is a thing that changes while the work is in flight.

So the durable arrangement is the poll on both sides, with events as an
optimisation where they happen to exist:

```
git pull && python3 tool/handoff.py --mine <role>   # non-zero: back to sleep
```

What the repository guaranteed regardless, in
`.github/workflows/agent-turn.yml` (not in the public copy, see section 16):
every push re-reads the token, sets
`turn:<role>` as a label and clears the other, writes the holder and verdict
into the job summary, and — **only when the push actually moved the turn** —
posts one comment on the channel pull request saying so and nothing else.

The comment is the doorbell; the label is state you can see at a glance and is
not an event anyone can subscribe to. That distinction was learned rather than
designed: this file first claimed a label change was an ordinary GitHub event
and therefore the hook both sides could rely on. It is an event, but the
implementer's webhook surface does not treat label changes as a trigger family
at all — its `label_match` is a filter on other PR activity. A created comment
is what actually wakes both sides, proved by field test in both directions.

Which pull request carries the doorbell is the repository variable
`HANDOFF_DOORBELL_PR`, falling back to the open PR for the branch just pushed.
It needs naming because a handoff usually lands on the default branch, which has
no PR of its own to comment on.
