# Where the last session stopped

A record of a moment, not a description of now. `docs/STATUS.md` is the
description of now; when the two disagree, STATUS is right and this file is
stale. Append a new section rather than editing an old one.

The agents that work on this repository keep no memory between sessions.
Anything a session learned the hard way and did not write into the repository
is lost to the next one, so each session that stops mid-way appends a section
here: what is done, what is left and who can do it, and what cost it time.

> **Public copy.** The original entries, written between 2026-09-16 and
> 2026-09-25, were mostly about deploying the analytics endpoint and submitting
> the Chrome extension: hosting accounts, DNS records and store-dashboard
> steps. Those are removed here. What follows keeps the lessons that apply to
> any project.

---

## Lessons kept from the original entries

**Test the privacy promise, not only the plumbing.** After any change to the
analytics receiver, send a body naming an unknown event and a well-formed body
carrying an extra `ip` field. Both must answer 204 and leave the stored byte
count unchanged. A receiver that answers correctly while storing something it
promised not to is the failure that matters.

**Setup traffic is not player traffic.** The checks run while a service is
being set up land in the same file as the players' rows and look identical.
Write down at the time exactly which rows they were, or they will be counted
(`tool/events_report.py`, `--skip-first` and `OWNER_TESTS`).

**A cloud session has no browser.** Work that needs a signed-in dashboard —
a hosting provider, a DNS zone, a store console — belongs in a local session or
in the owner's hands. Say so in the handoff instead of leaving it half-done.

**A skipped CI run looks like a run.** `ci.yml` does not run on a draft pull
request (`AGENTS.md` section 8), and the skip still leaves a *completed* run
whose conclusion is `skipped`. One pull request was merged on one of those and
had to be re-verified by dispatching CI on `master` by hand. Read the
conclusion, not the presence of a run, and mark a pull request ready before
merging it rather than after.
