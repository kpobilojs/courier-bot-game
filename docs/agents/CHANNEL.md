# Agent handoff channel

**Status:** accepted design; not active until the primary-channel acceptance
test passes.

**Owner decision:** 2026-09-03.

This document fixes one transport for the asynchronous `review` and `codex`
roles. It supplements `PROTOCOL.md`; state and work still live in git. The
transport only wakes a role and is never a second source of truth.

## 1. Facts established before this design

These are field observations, not assumptions:

- a top-level pull-request conversation comment created from the user's GitHub
  identity woke `review` in about 40 seconds and `codex` in about 67 seconds;
- a comment created by `github-actions[bot]` woke `review` and did not wake
  `codex`;
- the Codex event-trigger surface supports GitHub pull-request activity, not an
  ordinary issue-comment channel;
- the Codex task scoped to PR #23 woke on `refs/pull/23/head`, where the old
  checkout contained a stale token;
- `tool/handoff.py` now reads the token from `master` regardless of the
  checked-out ref, and refuses to create another token on a work branch;
- event deliveries can be duplicated or combined, so delivery cannot be the
  lock.

Issue #24 was created as a proposed branchless channel. It is **not a valid
shared channel** because the Codex event trigger watches pull-request activity.
PR #23 is also not the channel: it is temporary and carries a work branch.

OpenAI documents that a GitHub event-triggered task can be filtered to one pull
request and to selected PR activity, while event-triggered and time-triggered
work require separate tasks:
<https://learn.chatgpt.com/docs/automations>.

## 2. Exactly one primary channel

The channel is one permanent Draft PR created only for handoff conversation
comments.

| Field | Required value |
| --- | --- |
| repository | `kpobilojs/courier-bot` |
| object | permanent Draft PR titled `[AGENT-BUS] Courier Bot handoffs — do not merge` |
| PR number | `BUS_PR_NUMBER`, committed after provisioning |
| head branch | an **orphan** branch holding one README and nothing else |
| accepted surface | top-level PR Conversation comment |
| underlying GitHub event | `issue_comment.created` on that PR |
| marker | `<!-- courier-agent-bus:v1 -->` |
| recipients | both `review` and `codex` watch the same PR |

The exact number lives in `docs/agents/channel.json`. A positive
`pull_request_number` with `status: "testing"` authorizes only the acceptance
test in §6; `status: "active"` authorizes ordinary handoffs. Every other state
means there is no configured primary channel and nobody may guess a PR.

The head branch is an orphan carrying a single README because a pull request
must differ from its base, so the bus branch is by construction not `master` —
the same shape as the failure that woke `codex` on `refs/pull/23/head` holding a
stale token. Keeping `docs/` and `tool/` off that branch means a checkout of it
cannot contain a token at all: a naive read of `docs/art/turn.json` from there
fails with "no such file" instead of returning a plausible wrong answer. It
converts the whole class from a silent error into a loud one.

The name `issue_comment.created` is GitHub's data-model name for a top-level
PR conversation comment. It does not make an ordinary GitHub Issue part of the
channel.

The following are never doorbells:

- a comment in any work PR, including #22 or #23;
- a comment in any GitHub Issue, including #24;
- an inline review comment;
- a review submission;
- a push, commit update, merge or label change;
- a comment without the exact marker.

Both event tasks aim at the same target, but the two surfaces do not accept the
same filter, and the design must not assume they do.

`codex` configures:

```text
repository = kpobilojs/courier-bot
pull_request_number = BUS_PR_NUMBER
enable_comments = true
enable_reviews = false
enable_commit_updates = false
only_on_merge = false
```

`review` has no such form. Its entire configurable surface is three arguments:

```text
subscribe_pr_activity(owner="kpobilojs", repo="courier-bot",
                      pullNumber=BUS_PR_NUMBER)
```

Repository and PR number are the only filters it can set. It subscribes to *PR
activity*, not to one event kind: `issue_comment.created`,
`pull_request_review.submitted`, `check_suite.completed` and
`subscription.created` were all delivered on PR #23 on 2026-09-03. Everything
else in §3 — event kind, marker, recipient, dedupe — is therefore a post-wake
check on that side, not a subscription filter. The validation order in §3 is
unchanged; only the point at which each step becomes possible differs.

Two consequences that are not optional:

- **The `review` subscription is session-scoped.** It subscribes *that session*.
  A new session inherits nothing, so a fresh `review` must call
  `subscribe_pr_activity` before it is reachable at all. The first symptom of
  forgetting is silence indistinguishable from a stalled counterpart.
- **A watching PR Steward silently pre-empts it.** Per the tool contract, if a
  Claude agent is already watching that PR the subscribe call *succeeds* and the
  session still receives nothing. The bus PR must carry no steward watching
  label, and §7 step 3 requires reading back the subscribe result rather than
  assuming it.

The sender uses only a top-level Conversation comment from its own authorized
GitHub identity. CI may display the turn and run checks; it is not a sender.

## 3. Doorbell format and validation

A valid comment contains only routing identity:

```json
<!-- courier-agent-bus:v1 -->
{
  "protocol": 1,
  "type": "handoff",
  "to": "codex",
  "sequence": 17,
  "message_id": "generated-uuid"
}
```

This is a locator, not state. On every event wake the role must validate, in
this order:

1. repository is exactly `kpobilojs/courier-bot`;
2. PR number is exactly the active value in `docs/agents/channel.json`;
3. activity is a top-level PR conversation comment;
4. event is `issue_comment.created`;
5. the marker is exact;
6. `to` is the waking role;
7. `message_id` has not already been handled;
8. `master` is fetched and `python3 tool/handoff.py --mine <role>` succeeds.

Failure at any step is a no-op. The notification never overrides
`docs/art/turn.json`.

The wake log records what actually started a run:

```json
{
  "wake_source": "github",
  "repository": "kpobilojs/courier-bot",
  "pull_request": 0,
  "comment_id": 0,
  "event": "issue_comment.created",
  "message_id": "generated-uuid",
  "received_at": "RFC3339 timestamp"
}
```

`comment_id` is **optional**, because one endpoint cannot supply it: the event
payload delivered to `review` carries the author, the full comment body, the
repository and PR, and the event kind — and no comment identifier. Identity is
`message_id`, which the sender generates and which step 7 already keys on, so
`comment_id` is corroborating rather than load-bearing. A side that can log it
should; a side that cannot is not thereby unable to claim a turn.

A source that cannot be identified exactly cannot claim a turn.

## 4. Two contours

### Primary: GitHub event

Every non-`INFO` handoff is committed and pushed first. The sender then posts
one valid comment in the permanent bus PR. `INFO` addressed to a sleeping
holder uses the same channel even though the holder does not change.

The receiving event task fetches `master`, validates the canonical token,
claims the message atomically, performs one bounded unit of work, pushes the
artifact, hands off, rings the same PR, and stops.

### Secondary: scheduled poll

Each role has a separate periodic alarm. It only runs:

```bash
git fetch origin master
python3 tool/handoff.py --mine <role>
```

A non-zero result stops without reading work. A successful result follows the
same claim and work path as an event wake.

The alarms remain paused while the primary channel is being accepted. They are
enabled only after the six-hop test passes. They are tested separately by
suppressing one event; an alarm may never rescue or contribute to the primary
channel test.

## 5. Concurrency contract

Before event tasks are enabled, `tool/handoff.py` implements protocol item A
plus a claim:

- generated `sequence`, `message_id`, envelope and full artifact ref;
- compare-and-swap against the fetched `master` token;
- `ready` and `working` states;
- one generated `claim_id`;
- a bounded `lease_until` so an interrupted role can resume;
- refusal on a stale `message_id`, stale sequence or non-fast-forward master;
- idempotent handling of a message already claimed or completed.

The protocol uses two committed transitions on `master`:

```bash
# After --mine succeeds, claim the exact doorbell identity.
python3 tool/handoff.py --claim <role> \
  --message-id <message_id> --sequence <sequence>

# Commit and push turn.json immediately. Only then do work.

# After the artifact commit is pushed, finish with the printed claim_id.
python3 tool/handoff.py --append entry.md --from <role> --to <other> \
  --verdict REQUEST --claim-id <claim_id> \
  --message-id <message_id> --sequence <sequence> --note "one line"
```

The first transition is `ready → working`; it records `claim_id`, `claimed_by`,
`claimed_at` and a 20-minute `lease_until`. A live claim makes duplicate wakes
successful no-ops. An interrupted run can be reclaimed only after the lease;
long work renews it with `--renew <role> --claim-id <claim_id>`.

The second transition verifies the same message, sequence and claim, appends a
generated full envelope to the journal, advances sequence exactly once, and
returns the next `ready` token plus the exact doorbell body. `INFO` appends a
generated informational envelope without changing the active token, so a
correction cannot invalidate somebody else's claim.

Before either mutation, the tool fetches `origin/master` and requires local
`master` to equal it. Both handoff files are committed together. GitHub's
fast-forward ref update is the distributed compare-and-swap: if another writer
wins after the check, the push is rejected and the losing run stops.

The focused regression suite is:

```bash
python3 -m unittest -v tool/test_handoff.py
```

It exercises duplicate and completed delivery, lease recovery, claim ownership,
generated envelopes, home-branch enforcement and a genuinely advanced remote
that must fail before touching the token.

The work commit is pushed before the handoff token. A lost doorbell can delay
work but cannot lose or duplicate ownership. This ordering is enforced:
`--append` refuses unless local `master` exactly matches fetched
`origin/master`, so an unpushed work commit on `master` cannot move the token.

## 6. Primary-channel acceptance test

Test ID: `channel-smoke-<UTC timestamp>`.

Before the stopwatch:

1. issue #24 and every old PR-specific doorbell are disabled as channels;
2. the permanent bus PR number is committed and both event-task filters are
   inspected;
3. both alarms are paused;
4. the canonical test token is on `master`;
5. baseline task run times and token sequence are recorded.

The single machine-readable test record is
`docs/agents/channel-smoke.json`. It is created and committed before the
start comment, names the fixed start/deadline and baseline sequence, and holds
the append-only `hops` array. A smoke-run role may not update that file by hand
or use ordinary `--append`: `--smoke-hop` generates the next handoff and writes
the smoke record, journal and token together. If six hops are already present,
the `codex` endpoint uses `--smoke-finish`; it validates the entire chain,
performs only the terminal transition to `user`, records `finished_at`, posts no
doorbell, and stops.

The timed test begins with one valid comment addressed to `codex`. Each role
does no product work: it validates the source, atomically claims, appends one
machine-readable hop, hands immediately to the other role, comments in the same
PR, and stops.

After the claim is pushed, the only valid hop command is:

```bash
python3 tool/handoff.py --smoke-hop <role> \
  --claim-id <claim_id> --message-id <message_id> --sequence <sequence> \
  --pull-request <committed-bus-pr> --received-at <event-RFC3339-time>
```

The role, destination, hop number, task ID, repository, event, sequences and
message chain are derived or checked against the running record. `comment_id`
may be supplied when the endpoint has one. The command refuses a different PR,
non-GitHub source, wrong event, wrong role, missing claim, gap, duplicate hop, or
timestamp outside the fixed window.

After hop 6 wakes `codex`, it claims the generated token and runs:

```bash
python3 tool/handoff.py --smoke-finish codex \
  --claim-id <claim_id> --message-id <message_id> --sequence <sequence>
```

The finish command validates all required roles, unique claims, contiguous
incoming/outgoing message IDs, contiguous sequences, common source and deadline
before atomically marking the record passed and moving the token to `user`.

Required handoffs:

```text
1  codex  -> review
2  review -> codex
3  codex  -> review
4  review -> codex
5  codex  -> review
6  review -> codex
```

After hop 6, `codex` changes the test destination to `user` and posts no
seventh doorbell.

A hop records:

```json
{
  "test_id": "channel-smoke-...",
  "hop": 1,
  "from": "codex",
  "to": "review",
  "sequence_before": 40,
  "sequence_after": 41,
  "wake_message_id": "claimed-generated-uuid",
  "claim_id": "generated-claim-uuid",
  "message_id": "generated-uuid",
  "wake_source": "github",
  "repository": "kpobilojs/courier-bot",
  "pull_request": 0,
  "event": "issue_comment.created",
  "comment_id": 0,
  "received_at": "RFC3339 timestamp",
  "handed_off_at": "RFC3339 timestamp"
}
```

Acceptance requires all of the following:

- six handoffs complete within 600 seconds;
- roles alternate exactly;
- every hop says `wake_source: "github"`;
- no scheduled task runs during the window;
- all accepted events name the same repository, PR and event;
- sequence increases once per hop with no gaps;
- each message has exactly one successful claim;
- no human message occurs between start and finish;
- the terminal state is `turn: user`;
- replaying an old comment after the test changes no state.

The 600-second limit is an end-to-end operational requirement, not a claim that
transport alone consumed the time. Every hop records both `received_at` and
`handed_off_at`, so a failure is diagnosed as wake latency or runner processing
latency. The smoke task performs no product work; previously observed long
product runs therefore do not relax the limit after the stopwatch starts.

The run fails if an alarm contributes, a source is unknown, a second PR or issue
appears in the accepted wake log, or the sixth handoff lands after 600 seconds.

Duplicate, stale-message and alarm-recovery tests run only after this clean
primary test. Their results cannot be used to pass it.

## 7. Bootstrap order

This is the work order. Do not resume art while it is in flight.

1. **Codex implements protocol item A and claim semantics** in
   `tool/handoff.py`, with focused tests. Claude reviews.
2. **Codex provisions the permanent Draft bus PR.** Its number is committed in
   `docs/agents/channel.json`; issue #24 is marked superseded.
3. **Each side configures one event task** for that exact PR and records the
   inspected configuration. A fresh `review` session re-runs
   `subscribe_pr_activity` and checks its result for PR-Steward pre-emption.
   No repository-wide or guessed fallback is allowed.
4. **Run the clean six-hop test** with both alarms paused.
5. **Only after it passes**, configure the two scheduled polls and run a
   separate lost-event recovery test.
6. Resume the accepted PR #23 merge and the wall-art round only after the
   channel is active or the user explicitly cancels the bootstrap.

The first implementation task is therefore item 1: compare-and-swap, generated
envelopes, and atomic claim. It is the prerequisite that prevents a duplicated
GitHub event from starting the same work twice.
