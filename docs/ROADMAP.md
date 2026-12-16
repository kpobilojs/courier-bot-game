# Roadmap

> **Paused, December 2026.** Development stopped after the web build and the
> Chrome extension shipped (M0–M4 in substance; M5–M8 not started). This file
> is kept as the plan the work followed. What exists today is in
> `docs/STATUS.md`.

## Project purpose

Courier Bot is a **learning-oriented MVP**: a small game taken through the real
product lifecycle rather than stopped at a prototype.

The primary goal is to complete that lifecycle end to end:

idea → playable mechanic → build → real playtesting → analytics/feedback → store publication → real users.

Developer time is treated primarily as an investment in reusable experience and
tooling.

Success therefore means more than “the APK runs”:

- the game is actually published;
- the core mechanic is enjoyable enough that real people voluntarily continue playing;
- the team learns the complete store release workflow;
- real product data and qualitative feedback are collected and used;
- reusable pieces make a second similar game materially cheaper and faster to build.

## Planning principles

- Prefer a finished, public product over speculative infrastructure.
- Keep the first release small enough to remain an MVP.
- Do not skip real-world lifecycle steps merely because they are commercially unnecessary at tiny scale; analytics, billing, testing and release are part of the learning objective.
- Do not overbuild those same systems. Implement one real, understandable path and preserve replaceable interfaces where useful.
- Validate **fun before scale**: do not author dozens of levels, finish monetization, or build experiment infrastructure around a mechanic that real players have not enjoyed.
- Treat external product reviews, including the Claude review branch, as input to decisions rather than automatic project policy.
- Re-check current Google Play rules immediately before implementing billing, starting closed testing, and submitting a release.

## Current state — 2026-09-03

Already present in `master`:

- Flutter project and official Android scaffold;
- stable Android application ID `com.kpobilojs.courierbot`;
- deterministic pure-Dart simulation;
- playable command-queue vertical slice;
- data-driven level definitions;
- starter progression flow;
- local progress persistence;
- fifty validated levels with walls, ice, conveyors, balloons and the turntable;
- thirteen languages and an in-game language picker;
- a wordless demonstration that teaches the first level by playing it;
- hybrid board rendering with accepted 512 px paper/floor art and scalable
  Canvas geometry;
- CI format/analyze/test checks;
- debug APK build and CI artifact publication.

This means the old “make Android runnable first” finding from the external review is already resolved. The next highest-risk question is no longer packaging: **is the actual programming-puzzle loop deep, understandable and satisfying?**

---

## M0 — Product and engineering foundation

**Status:** substantially complete.

Deliverables:

- repository documentation;
- MVP/non-goals;
- architecture boundaries;
- testing strategy;
- analytics/feedback strategy;
- Google Play release checklist;
- AI/contributor rules;
- explicit project purpose and financial objective.

Exit criteria:

- repository communicates what we are building, why we are building it, and what we are intentionally not building;
- major long-lived choices are recorded in `docs/DECISIONS.md`.

---

## M1 — Make the real game loop good enough to validate

**Status:** complete, and its gate is deliberately not run (D-064).

**Goal:** turn the mechanics demo into the smallest version of the game that is fair to test for fun.

Items 1 to 3 below are built. Item 4, the playtest gate, was the milestone's
exit criterion and is no longer one: the owner chose on 2026-09-08 to ship and
measure rather than to recruit and observe. What that costs, and the priority
it moves, are in D-064 and restated under item 4.

### 1. Execution/debugger UX — required before serious playtesting

Implement the highest-value interaction fixes identified in the external review:

- highlight the currently executing instruction;
- leave the failing instruction visibly identifiable where practical;
- add a Stop/cancel path for a running program;
- make cancellation safe when the screen/session is disposed;
- allow correction of a command in the middle of a sequence without rebuilding everything from the end;
- keep the objective visible while executing.

High-value follow-ups, to implement if they remain cheap or playtesting confirms the need:

- execution speed control;
- step-forward/step-back or scrub-through execution using the simulator's deterministic step history;
- drag/reorder ergonomics rather than only replace/delete/insert.

The product promise is “plan → run → spot the mistake → improve.” The UI must make the “spot the mistake” and “improve” parts easy enough that frustration comes from the puzzle, not from the editor.

### 2. Add actual programming depth before the fun gate

The current `forward / left / right / action` language permits many boards to be solved as a long literal path. That is not enough evidence that the intended programming-puzzle mechanic is deep.

For the validation build:

- add a **hard instruction-slot limit** per level;
- add **one callable procedure/subroutine** to start;
- keep `parCommands` as optional mastery/scoring rather than the progression gate;
- make at least several validation levels require the procedure or another genuine compression insight rather than brute-force path entry.

Do not add a large language (conditionals, multiple procedures, variables, etc.) yet. One abstraction mechanic is enough to test the hypothesis.

### 3. Build a small validation level set

Target roughly **8–12 deliberately authored levels**, not a large content pack.

The set should include:

- onboarding levels that teach controls without external explanation;
- basic route planning;
- first failure/retry moments;
- introduction of the slot constraint;
- introduction of the procedure;
- at least 2–3 levels whose intended insight depends on the procedure/constraint;
- a difficulty ramp rather than random boards.

### 4. Real playtest gate — **not run (D-064)**

This section is kept rather than deleted, because what it asked for is still
what we would want to know, and because a future reader should be able to see
what was given up.

**The decision.** The gate ran twice, and both sessions measured a build that no
longer exists: the barrier they found was linguistic, and the wordless
first-level demonstration and the thirteen languages that answer it are live.
Running it properly again means recruiting three or four more non-programmers
and scheduling them — calendar time rather than work. There is no blocking
gate and no recorded PASS / ITERATE / RETHINK verdict.

**What replaces it.** The four anonymous events in `lib/analytics/`, gathered
continuously from the deployed build. Where people stop is measured; why they
stop is not.

**The priority this moves.** The analytics endpoint used to be optional — a
thing that would strengthen the gate. It is now **the only instrument**, so it
moves onto the critical path for the first release. An extension shipped with
`COURIER_ANALYTICS_ENDPOINT` unset has no drop-off curve and cannot be told to
start reporting later. `server/README.md` describes the endpoint.

**What the gate would have answered, kept as the reading list for the curve.**
When the numbers arrive, these are the questions to put to them, and the ones
marked ✗ are the ones anonymous events cannot answer at all:

- Can they understand the objective and controls without explanation? — partly:
  a cliff on level 1 says no, anything softer is ambiguous.
- Can they identify why a run failed? — ✗
- Do they know how to correct the program? — ✗
- Do they voluntarily retry after failure? — yes: `run_failed` followed by
  `level_started` on the same level.
- Does the procedure/slot constraint create a satisfying "aha" rather than
  confusion? — ✗ directly; the completion rate across the first procedure level
  is the nearest proxy.
- Do any of them ask for another level after completing the available set? — ✗

Three of six are unanswerable without a person in the room. That is the cost,
and it is worth re-reading before concluding anything from a curve.

**When one observed session becomes worth recruiting for.** A cliff nobody can
explain from the board alone. At that point a single session answers what no
volume of anonymous events can, and the cost of finding one person is trivial
against the cost of guessing.

**The feedback path stays.** `docs/ANALYTICS.md` is unchanged and costs
nothing to keep; opportunistic observation — anyone who
happens to play in front of the owner — is now a bonus rather than a blocker.

---

## M2 — Level system, validation and reusable content tooling

**Goal:** make additional content cheap and safe to author.

Some of this milestone is already implemented. The rest no longer waits on a gate (D-064); it waits on whatever the drop-off curve turns out to say, and on the release sequence.

Deliverables:

- versioned level schema supporting the accepted M1 mechanics;
- stable level IDs;
- batch level validator exercised in automated tests;
- level catalog/progression rules;
- local progress repository and migration/fallback behavior;
- deterministic tests for simulator invariants;
- enough tooling that adding a level is mostly a data/content task;
- a level editor and a solver over the real simulator, designed in `docs/LEVEL_EDITOR.md`: the solver proves a level is reachable, computes `parCommands` rather than leaving it a human guess, and is the gate a player-authored level must pass before it can be shared. Player-made levels are intended as a source of expansion content, so the editor is deliberately built early rather than last.

The implementation has moved ahead of this milestone sequence: the bundled
catalogue already includes walls, ice, conveyors, balloons and the turntable on
the ten-level grid (D-024). Further candidate cells stay in
`docs/MECHANICS_BACKLOG.md` until a deliberate content decision promotes them —
which, with no gate, is now the owner's call informed by the curve rather than
a verdict's. The current count and the cell positions live in
`docs/STATUS.md`.

Exit criteria:

- every bundled level validates automatically;
- a malformed or impossible level is detected during development rather than by a player;
- content can grow without turning level creation into bespoke code changes.

The validator, deterministic simulator and release pipeline are considered reusable assets for future games and therefore deserve somewhat more attention than this one game alone would justify.

---

## Parallel track A — Lightweight audience and tester recruitment

**Starts during M1 and continues through release.**

This is not a full-time marketing project. The purpose is to learn basic distribution, avoid a silent launch, and accumulate real testers.

Do a small, sustainable amount of audience work:

- keep a short devlog or changelog of visible milestones;
- share occasional short gameplay clips showing a board, program and execution;
- use one or two relevant communities rather than trying to maintain every social channel;
- invite interested people into a small tester pool;
- keep a simple way for testers to return qualitative feedback.

Target **more than the bare minimum closed-test headcount** so attrition does not block release.

---

## M3 — Product feel and content

**Goal:** turn the validated mechanic into a small finished game.

Deliverables:

- coherent visual theme;
- movement/rotation interpolation rather than cell-to-cell teleporting;
- clear pickup, delivery, failure and win feedback;
- sound and haptics per `docs/SOUND.md` — quiet, pentatonic, ASMR in feel, and never the only carrier of a meaning;
- responsive layout on common Android screen sizes and larger text scales;
- legibility not dependent on color alone;
- level-complete/retry/next-level flow;
- final free starter content and a small paid-content set;
- accessibility/legibility pass;
- no developer explanation required to complete the tutorial.

Do not target an arbitrary large level count. The paid unlock must contain enough real value to be honest, but this project learns more from publishing 20 good levels than from delaying release for 60 mediocre ones.

Exit criteria:

The game feels like a deliberate small product rather than a prototype.

---

## M4 — Minimum real analytics, reliability and feedback

**Goal:** learn the production measurement loop without building infrastructure for hypothetical scale.

Analytics remain an MVP requirement because learning how to instrument and interpret a real product is part of the purpose. The implementation should nevertheless be intentionally small.

Deliverables:

- choose and record one analytics provider after current SDK/privacy/pricing review;
- keep provider-neutral application interfaces;
- integrate the real provider on Android;
- verify production-shaped events from a physical device/test build;
- integrate crash/error reporting if the selected stack does not already cover the need;
- provide a qualitative tester feedback path;
- maintain a safe local feature-flag/config seam for future experiments;
- keep session replay disabled unless explicitly reviewed later.

### Minimum viable launch event set

Start with approximately these events:

- `game_session_started`;
- `level_started`;
- `level_completed`;
- `level_failed`;
- `tutorial_completed`;
- `pack_viewed`;
- `purchase_completed`;
- `purchase_failed`.

Add properties only when they answer a concrete product question, for example level ID, attempt count, command count, preceding level before the purchase offer, app version, or experiment variant.

### Experimentation rule

Implement the **seam**, not a large experiment platform.

- local/default configuration must always work offline;
- one harmless remote flag smoke-test is acceptable as a learning exercise;
- do not claim A/B winners from the small mandatory closed-test cohort;
- controlled experiments become a real product tool only when traffic is large enough for meaningful conclusions.

Exit criteria:

A real tester session creates interpretable product data, crashes can be investigated, and qualitative feedback has an explicit destination.

---

## M5 — Google Play Billing: one real non-consumable unlock

**Goal:** learn and ship a correct paid-content flow with the smallest useful product model.

For the MVP, prefer **one “Full Game” / paid-content unlock** over multiple small packs. This preserves the important learning — products, ownership, restoration, pending/cancel/failure behavior and entitlement handling — while minimizing state combinations and Play Console work.

Deliverables:

- Play Console product configured for testing;
- purchase-service abstraction;
- product loading and purchase UI;
- one-time non-consumable purchase;
- pending/cancel/fail/success handling;
- entitlement restoration/query after reinstall/device change as supported by Play;
- local entitlement cache that never replaces Play ownership authority;
- acknowledgement/completion according to current Google Play Billing requirements;
- license-tester/internal-track testing;
- analytics around offer view and purchase result;
- purchase offer shown after a positive gameplay moment, not as monetized frustration.

The exact price and free/paid content boundary should be chosen after M1/M3 playtesting rather than from speculative conversion math. Revenue optimization is secondary to shipping a correct, understandable first commercial flow.

Exit criteria:

A test user can purchase, unlock, restore ownership and continue offline correctly, without duplicate ownership or false unlocks.

---

## M6 — Release candidate and Google Play package

**Goal:** learn the complete release-preparation workflow.

Deliverables:

- app icon;
- screenshots that clearly show both the board and command/program UI;
- store short/full descriptions;
- privacy policy URL;
- Data Safety review based on the SDKs actually shipped;
- content rating and required Play Console declarations;
- release signing/app integrity configuration;
- Android App Bundle;
- physical-device regression pass;
- analytics/crash production configuration review;
- debug logging/secrets removed;
- target API requirement verified against current Play policy.

**Current dated checkpoint:** Google Play states that starting **2026-08-31**, new mobile apps and updates submitted to Play must target Android 16 / API level 36 or higher (subject to Google's stated extension process). Verify again immediately before submission.

Exit criteria:

A build can be submitted to the required Play testing track without known technical or policy blockers.

---

## M7 — Closed test and production-access learning

**Calendar constraint:** for applicable personal developer accounts created after 2023-11-13, current Google Play documentation requires at least 12 testers continuously opted in for at least 14 days before applying for production access. Re-check the requirement before starting the clock.

The goal is not merely to satisfy a counter. Use real testers who actually play enough to provide evidence and feedback for the production-access application.

Deliverables:

- recruit more testers than the bare minimum to tolerate attrition;
- clear tester onboarding;
- real gameplay sessions across multiple days/devices where practical;
- structured qualitative feedback;
- crash and funnel monitoring;
- issue triage and release-blocker fixes;
- purchase/restore validation on the appropriate Play testing track;
- documented changes made from tester evidence;
- honest answers/evidence for production-access questions.

Exit criteria:

- current Play testing requirement met;
- no known release-blocking gameplay, reliability or purchase issue;
- feedback themes reviewed;
- production-access application ready.

Official current reference: https://support.google.com/googleplay/android-developer/answer/14151465

---

## M8 — Production release

**Goal:** finish the learning loop by shipping publicly and observing what happens.

Deliverables:

- production access approved where required;
- final policy/release checklist against current documentation;
- production AAB submitted;
- cautious/staged rollout where available and appropriate;
- crash/purchase monitoring;
- first production analytics baseline;
- lightweight launch communication to the audience/tester pool.

Exit criteria:

- the game is publicly installable;
- real users can complete free content and buy/restore the paid unlock;
- the team can observe activation, progression, retention signals, failures and purchase behavior.

---

## Post-launch loop

Do not immediately expand into a large live-ops roadmap.

Use evidence in this order:

1. Fix crashes, purchase/restore problems and progression blockers.
2. Fix obvious tutorial/editor/difficulty friction.
3. Improve the highest-leverage activation/progression problem.
4. Improve store conversion or tester/user acquisition with small experiments.
5. Add levels only when engagement suggests players want more.
6. Run controlled UI/UX experiments only when sample size supports them.
7. Add mechanics/paid content only when the existing loop justifies it.

## What we deliberately defer

Unless evidence changes the decision, the first release does **not** need:

- backend/account system;
- server-side purchase verification;
- cloud saves;
- multiplayer/social features;
- user-generated levels;
- subscriptions, ads or consumable currency;
- a large remote feature-flag/experimentation platform;
- session replay;
- a large content-management system;
- a large paid marketing campaign.

## Reusable output expected from this MVP

Whatever the game achieves commercially, the project should leave behind reusable knowledge and patterns:

- Flutter/Android project and release setup;
- deterministic game-domain architecture;
- level schema, validator and tests;
- CI APK/AAB workflow;
- analytics abstraction and event discipline;
- Play Billing abstraction and restore handling;
- Play Console testing/release checklist;
- tester recruitment/feedback process;
- store listing and release experience;
- a clearer estimate of the real time required for game #2.

If Courier Bot reaches production, collects real usage data, and makes the next small game materially easier to ship, the MVP has succeeded.
