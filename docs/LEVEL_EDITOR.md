# Level editor and the solver that validates it

**Intent:** build the level editor early rather than at the end, because it is
the tool that makes content cheap, and because the best player-made levels are
intended to become expansion content.

**Status:** the solver is **built** (`lib/game/domain/solver.dart`). The editor
is not. This file is the design so that the first implementation does not have
to invent it.

## Why early

Every level today is hand-authored JSON with a hand-counted `parCommands`. That
is affordable for nine tutorial levels and is the wrong basis for a paid
expansion. An editor changes three things at once:

- authoring a level stops being a code-adjacent task;
- a level's par stops being a human guess (see the solver below);
- players can make levels, and the good ones become content we did not have to
  design.

It is also the most portable thing in the repository. A grid editor plus a
solver over a deterministic simulator is exactly the asset the roadmap wants to
carry into a second game.

## What the solver already does

Built and in the test suite:

- `isReachable` — breadth-first search over `(cell, facing, carrying)`, fast
  enough to run on every edit;
- `solve` — iterative deepening over program space, returning a shortest
  program;
- par for every bundled level, asserted on each test run rather than counted by
  hand;
- the forcing check: every level offering a procedure, ice or belts must be
  **unsolvable without it**. That check found four broken candidates out of the
  first ten new levels, and two of the nine already shipped.

The rest of this file is what to build on top of it.

## The solver *is* the validator

The requested validation — "the AI tries to complete the level; if it can reach
the end, the level is valid" — should be a **search over the real simulator**,
not a language model. That matters: the same `Simulation` the game runs is the
one that judges the level, so a level that validates cannot then behave
differently in play. It is deterministic, offline, free to run, and provable.

It answers two different questions, and they cost very different amounts:

**1. Is the level physically solvable?** Breadth-first search over the state
`(position, facing, carrying, board mutations)`. The space is tiny — width ×
height × 4 × 2, times any mutable board state — so this is instant even on a
phone. It catches the failures that actually occur in authoring: a dock walled
off, a parcel behind a wall, a robot that cannot reach the parcel. This check
should run **live in the editor**, on every edit.

**2. Is it solvable within the slot limit?** A different and harder question,
because the answer is a *program*, and a procedure lets one instruction stand
for many. This is a search over program space with iterative deepening: try all
programs of length 1, then 2, and so on, running each through the simulator and
pruning aggressively — a program whose prefix already failed cannot be extended,
states already seen at the same cost are not re-expanded, and obviously
redundant pairs (`left` immediately after `right`) are skipped. This is the same
shape as the solvers written for Robozzle, and it is tractable at the slot
counts this game uses. It should be an explicit action in the editor, not a
live check, because it can take real time on a large board.

The second search gives something the project currently has no honest source
for: **`parCommands` computed rather than guessed**. The shortest program the
solver finds is par, by definition. That makes the "best 5 / par is 5" line in
the UI a real claim, and it makes leaderboards or star ratings possible later
without inventing a number.

Two useful by-products, both nearly free once the solver exists:

- run it over every bundled level in a test and assert their declared pars.
  This is worth doing **before** the editor exists — it is a few hours of work
  that checks content already shipped. **Done:** the solver ships and all fifty
  levels are checked on every test run, for solvability, par, and being
  unsolvable without the mechanic they teach.
- report *how many* distinct shortest solutions a level has. A level with one
  is a puzzle; a level with forty is a corridor. That number is the best
  automatic quality signal available, and no human reviewer produces it.

### What the solver cannot decide

It proves solvable. It cannot prove *good*. A level can be solvable, on par, and
still be tedious, ambiguous, or a re-run of the level before it. Machine
validation is a gate against broken content, not a substitute for playing the
level. Say so in the editor's own copy, or players will read a green tick as "my
level is good".

## Whose level it is

A level a player builds for themselves is theirs, and they play it however they
like — no solver gate, no par, no approval. The gate exists for **publishing**,
and only then:

- a level cannot be shared until the solver has solved it, which is the
  anti-troll mechanism and costs nothing extra;
- publishing is an explicit, separate consent — building a level is not
  publishing it, and the difference has to be visible in the UI, not buried in
  terms;
- consent covers the case that matters: if the level is later taken into a paid
  pack, we already asked.

**This is what forces an account** — and it is the only thing that does (D-020).
Not the editing, not the playing, not the progress, which stays local, and not
even the sharing: a level travels as an export code with no account at all. An
account buys exactly one thing, showing an author how their published levels are
doing months later, which needs the level to stay attached to a person.

So registration is optional and single-purpose, and it is offered where it is
needed — at the moment a player publishes — never on the launch screen. The
screen that offers it says plainly what it is for and what it is not: *it lets
us show you how your levels are doing; nothing else changes.* A player who never
publishes never sees it.

Keep it honest in the implementation too:

- store a stable identifier and a means of signing back in, and nothing that
  `docs/ANALYTICS.md` already forbids;
- prefer a platform identity (Play Games or Google Sign-In) to email and
  password, so the project never holds a credential;
- do not let it quietly grow. The moment an account carries progress, every
  player needs one, and the promise above becomes false.

Two costs to pay before it ships. Google Play requires an in-app account-deletion
path for apps that offer accounts, plus the matching Data Safety declaration and
privacy-policy text. And one question has to be answered rather than discovered:
whether deleting an account withdraws that author's published levels or merely
detaches them from a name. Detaching is the better answer for everyone who
already downloaded a pack containing the level — and it has to be what the
consent screen said at publish time, not what we decide afterwards.

## Editor scope

First version, developer-facing:

- paint cells: floor, wall, and later each type from `docs/MECHANICS_BACKLOG.md`;
- place the robot and its facing, the parcel, the dock;
- set the allowed command set, the slot limit and the procedure slots;
- live solvability badge, and an explicit "find par" action;
- export exactly the versioned JSON the game already loads — the editor writes
  content, it does not introduce a second format;
- open an existing bundled level and edit it.

Player-facing, later:

- the same editor, reachable from the level list;
- a level cannot be shared until the solver has solved it. This is worth
  stating twice: machine validation is also the anti-troll mechanism, and it
  costs nothing extra;
- play your own levels locally.

## Sharing, and levels in expansions

The goal — best player levels ship in expansions — implies a path from a
player's phone to the repository. Two options, and the cheap one is right first:

**Export a code.** A level is small; a compressed, checksummed string is
copy-pasteable into any channel the tester pool already uses. No servers, no
moderation queue, no in-app gallery. This is where to start.

**An in-app browse-and-play gallery** is a different product. It brings Google
Play's user-generated-content obligations with it — moderation, a report
mechanism, and a policy the store expects to see honoured. Do not acquire that
surface until player levels are demonstrably worth it.

Two rules to settle before the first player level ever ships in a paid pack:

- **Rights.** Shipping someone's level in paid content needs their permission.
  Ask for it explicitly at submission time, in plain words, and keep the record.
  This is cheap to do at the start and impossible to retrofit.
- **Attribution.** Decide up front whether a bundled community level names its
  author. "Yes, if they want it" is the answer that costs nothing and buys
  goodwill from exactly the players most worth keeping.

Level payloads must also never carry free text that then flows into analytics —
`docs/ANALYTICS.md` forbids logging user-typed content, and a level title is
user-typed content.

## Rewarding a creator whose level is accepted

When a player's level is taken into the game, the reward should be the thing
creators of this kind of content actually want: **to find out what happened to
their level.** Not money, and not a badge, which nobody believes in.

The number that matters is the pair: how many players finished the level, and
how many started it and gave up. An author who learns that 80% of players never
reached their dock has learned more about level design than any review would
teach them, and it costs the project nothing it was not already measuring — a
level's completion and abandon counts are exactly the events M4 analytics
collects to judge our own levels (`docs/ANALYTICS.md`).

**Collect time-to-solve as well as completion.** How long a level takes is the
difference between "hard" and "unclear", which completion rate alone cannot
tell apart: a level everyone finishes in thirty seconds and a level everyone
finishes in six minutes have the same completion rate and are not the same
level. Time-to-solve, attempts before the first success, and the spread of
command counts against par together give a **difficulty ranking**, and a ranking
is what later lets packs be assembled by measured difficulty instead of by the
order levels happened to be written in. Record it from the first release even
though nothing consumes it yet; the data cannot be collected retroactively.

Worth adding alongside it, all cheap: the median and best command counts against
par (did anyone beat the solver's par? that is a compliment, and also a bug
report about the solver), and the attempt count before a first success.

Rules for reporting it:

- **Aggregates only, never per-player.** No identifiers, no timestamps
  attributable to a person, nothing that `docs/ANALYTICS.md` forbids.
- **A minimum sample before anything is shown.** Below a threshold the numbers
  are noise and, worse, small counts can identify individual players. Pick the
  threshold before the feature ships, not after someone asks.
- **Say plainly what is counted.** "Started and did not finish" must mean one
  defined thing, or the author will read their own meaning into it.

The engineering cost is where this gets interesting: the game today has **no
backend at all** and stores progress locally. Delivering a per-level statistic
back to one specific person is the first feature that would need one — identity,
storage, and a delivery path. So sequence it as three steps, and note that only
the first is nearly free:

1. **Manual.** The developer reads the analytics and sends the author their
   numbers directly, in whatever channel recruited them. Zero new code, and it
   is a better experience than a dashboard for the first handful of authors.
2. **Bundled.** A content update ships each community level's aggregate stats as
   data, shown to everyone on the level card. No backend, no identity, and it
   doubles as a "this one is hard" signal for all players.
3. **Live.** A real service. Only worth it if community levels become a genuine
   content stream, and it should be decided as its own choice with its own cost,
   not slid in as an implementation detail of a reward.

Non-statistical rewards worth recording so they are not re-invented: a named
byline on the level (see rights and attribution above), a free copy of the
expansion their level appears in — which is the least the project can do if it
is selling their work — and, if paid visual themes ever exist, a theme given
free to accepted authors. That last one costs
literally nothing to grant and is the most valuable-feeling of the three.

## Player ratings, and dropping levels that do not land

Alongside the numbers, ask the player directly: **five stars, the rating every
phone user already knows how to give.** It goes next to the Next Level button on
the completion screen, where the player is already looking and has just formed an
opinion, and it is **optional** — skipping it must cost nothing and must not be
nagged. A rating prompt that blocks the next level would poison both the rating
and the level.

What it is for is not vanity. Completion rate says whether a level is passable
and time-to-solve says whether it is hard; only the rating says whether it was
any good. Together they are enough to **retire levels that do not land** — a
level that is finished quickly, by everyone, and rated poorly is filler, and a
pack is better without it. That decision needs the first players' data, which is
another reason to collect from the first release rather than the first
expansion.

### When the stars ship

Not with the extension. The extension has no endpoint to send them to, and a
rating that goes nowhere is worse than no rating: it teaches the player that the
prompt is decoration. Ratings ship **with the web release**, which is when the
endpoint exists (`docs/PRODUCT.md`, D-025), and not before.

> **Note, 2026-09-17.** The endpoint exists: it has answered since 2026-09-16,
> the web build reports to it, and the extension is to carry it from the build
> submitted for review (D-068). It accepts only the four events in
> `lib/analytics/analytics.dart`, so a rating would be a fifth, and D-068 says
> the privacy page and the store disclosure change before that ships.

Time-to-solve comes first and comes free. It is not in the completion event yet
(`level_completed` carries `level`, `commands` and `par`), but adding it costs
the player nothing and needs no UI at all — so by the time the stars appear
there is already a distribution to read them against. That ordering also
protects the stars: a rating collected in the first week, with nothing to compare
it to, is a number nobody can act on.

One thing to watch when it does ship. Asking right after a solve measures relief,
not quality — the level the player just beat after eight attempts gets five stars
for the same reason the one they walked through gets three. That is not a reason
to move the prompt somewhere the player will never see it; it is a reason to read
the stars **only** next to completion rate and time-to-solve, never alone.

Two cautions to hold to:

- **Small samples lie.** Set a minimum count before a rating is shown or acted
  on, and pick it before the data starts arriving.
- **A rating is not a review.** Free-text feedback is a different feature with a
  moderation cost attached; stars have none. Do not add text to this prompt
  because it seemed cheap.

## Sequencing

1. ~~Solver core over the existing simulator, plus the test that verifies the
   bundled pars.~~ **Built.** `lib/game/domain/solver.dart`, run over the whole
   catalogue on every test run.
2. Developer editor writing the existing JSON, with live solvability.
3. Par search in the editor, and the count-of-solutions quality signal.
4. Player-facing editor and export codes — only after the fun gate passes and
   only if there is an audience to use it.
5. Creator statistics, starting at the manual step above and going no further
   until the volume of accepted levels justifies it.

Level ratings and time-to-solve are not on this list because they are not editor
features: they belong to M4 analytics. Time-to-solve was to ride along with the
first analytics endpoint, which went live on 2026-09-16 without it; ratings wait
for the web release, for the reasons above.

Steps 1 and 2 belong to M2 (`docs/ROADMAP.md`), which is already the milestone
for making content cheap and safe to author. Steps 3 and 4 wait on the gate.

> **Note, 2026-09-17.** There is no gate to wait on: D-064 dropped the M1 fun
> gate on 2026-09-08. Steps 3 and 4 are not scheduled by anything else yet.
