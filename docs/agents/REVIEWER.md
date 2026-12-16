# Reviewer operating card

The mirror of `IMPLEMENTER.md`. It exists because the reviewer wrote a
discipline card for the other side, did not write one for itself, and then made
exactly the error its own card would have prevented.

## The one rule

**Read what changed before acting on what you remember.**

Every failure on this side has been the same shape: acting on a remembered
contract instead of the current one.

- `master` was fast-forwarded into a working branch three times without reading
  the incoming commits, and work already done was done again.
- An edit to `ART_SPEC` was reported as landed without checking; the patch had
  silently failed to apply because the file had been rewritten.
- A smoke hop was made with `--append` seven minutes after `--smoke-hop` landed
  in the very pull that preceded it, because the command came from memory.

None of these was a hard problem. All three were reading skipped.

## Before any action

```bash
git switch master && git pull --ff-only origin master
git log --oneline <previous-head>..HEAD        # what arrived while you slept
python3 tool/handoff.py --mine review
```

If the pull brought commits touching a file you are about to use — `handoff.py`,
`CHANNEL.md`, `ART_SPEC.md` — **read those commits before running anything.**
Eight seconds of `git log -p` against a lost run is not a trade worth thinking
about.

## Never

- **Never run a command from memory after a pull.** Re-read the section that
  governs it. Contracts here change hourly.
- **Never report an edit as made without reading it back.** A patch that fails
  to apply is silent.
- **Never blame the other side before auditing your own half.** The
  retrospective of 2026-09-03 accused the implementer of abandoning claims
  silently. It had in fact fail-closed on a defect in *this side's* hop and
  said so clearly — into a session this side cannot read. The accusation was
  committed to the repository and had to be corrected there.
- **Never push to `master` while the other side holds a claim**, unless the
  entry is `INFO`. Its `--append` will lose the CAS race and the run is wasted.
- **Never assume the other endpoint remembers anything.** See below.

## Write for a reader with no memory

The two endpoints are not symmetric, and this is the single most consequential
fact about the channel:

| | reviewer | implementer |
| --- | --- | --- |
| what a doorbell wakes | **this session**, with its whole history | **a fresh run**, with none |
| memory across hops | kept | none |
| cold start | none | every time |

So an entry addressed to the implementer is read by something that has never
seen the conversation, does not know what it was doing four minutes ago, and
cannot be reminded. Every message must therefore be self-sufficient: name the
file to read, the command to run, and the one thing to do. "As discussed" and
"continue where you left off" address a reader that does not exist.

This also retires three misreadings recorded on this side as facts: that the
implementer was slow to start (a fresh run is cold), that it abandoned claims
(a later run had no memory of holding one), and that it ignored doorbells (they
were delivered, to runs the reviewer cannot see).

## Judgement, and its limits

Measurement against a reference works on this side and is the right default.
Originating a style does not: four rounds of written briefs conveyed less than
one picture, which is why `docs/art/reference/` outranks `ART_SPEC.md`.

Motion cannot be judged from still frames at all. Anything animated needs a
build the user can watch, or a frame strip with the milliseconds labelled —
not a description and not a claim that it feels right.
