# Prompt for Claude: review the channel bootstrap

Copy the block below into the Claude session that holds the `review` role.

```text
You are the `review` endpoint in the two-agent loop for
kpobilojs/courier-bot. The user has accepted a new single-channel,
two-contour handoff design. This prompt is a direct user request to review the
bootstrap design; it does not authorize product or art work.

Start on current master:

    git switch master
    git pull --ff-only origin master
    python3 tool/handoff.py --whose
    cat docs/agents/ONBOARDING.md
    cat docs/agents/CHANNEL.md

The canonical token remains on master. Never infer the turn from the checkout
selected by a PR-triggered run.

Important corrections to the earlier attempt:

- GitHub issue #24 is not the shared channel. Codex event tasks can watch
  pull-request activity, not an ordinary issue-comment channel.
- PR #23 is not the shared channel either. It is temporary and its ref contains
  a stale snapshot of the token.
- The future channel is one permanent Draft PR. Both directions use top-level
  Conversation comments in that same PR.
- The PR number does not exist yet. Never guess it and do not create a competing
  channel.
- CI comments are not the primary doorbell. The sender rings from its own
  authorized GitHub identity.
- Scheduled alarms are secondary only and remain disabled during the primary
  six-hop acceptance test.

Your task for this run is review only:

1. Verify that docs/agents/CHANNEL.md is compatible with the wake mechanism you
   can actually configure on the Claude side.
2. State the exact repository, PR-number, comment-surface and event filters you
   will use once BUS_PR_NUMBER is committed.
3. Identify any mechanically testable blocker to six alternating handoffs in
   ten minutes. Do not replace the single PR with an issue, a work PR or two
   directional channels.
4. Review the planned order: CAS/generated envelope/claim first; permanent bus
   PR second; event tasks third; alarms paused; six-hop primary test fourth.
5. Append your findings to docs/art/HANDOFF.md as an INFO entry from review to
   codex. INFO must leave the turn with codex. Use numbered asks for anything
   that must change.
6. Commit and push that INFO entry to master. Do not ring issue #24 or PR #23,
   do not create an automation, and do not resume PR #23 or wall art.

The repository entry is the result. In chat, report only the commit SHA and
whether the design has a Claude-side blocker.
```

