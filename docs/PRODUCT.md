# Product Definition

## Working title

**Courier Bot** is a working title. Naming/branding may change without changing the game architecture.

## Product purpose

Courier Bot is a **learning-oriented MVP**. The project must complete the real store lifecycle and behave like a real release, while keeping scope small enough to finish. Developer time is primarily an investment in mobile/game-development experience and reusable tooling for future products.

Canonical decision: D-010 in `docs/DECISIONS.md`.

## Product promise

A calm, compact logic game where the player solves delivery problems by programming a small robot with a short program, then watching the program execute.

The satisfaction should come from understanding the board, forming a plan, running it, spotting the mistake, improving the program, and eventually discovering a more compact solution.

## Target audience

Primary audience:

- teens and adults who enjoy compact logic/puzzle games;
- players who like optimization, automation, programming-like thinking, or deterministic systems;
- players who want short sessions and no social obligation.

Secondary audience:

- younger players who can understand arrows and simple actions without reading much text;
- programming-curious users, although the game should not be marketed primarily as an educational coding product unless later evidence supports that positioning.

### The shorthand, and its limit

Informally: **IT managers and programmers' children** — people who live next
door to programming without writing any. That is a useful sentence because it
settles three things at once. It sets the difficulty: no prior knowledge, but no
patience for being talked down to either. It sets the tutorial's job: a player
should invent a subroutine before being told the word. And it settles who the
fun gate should recruit — adjacent non-programmers, not programmers, who will
breeze past the exact arc the gate exists to measure.

**It belongs in conversation, not in a store listing.**
Declaring children a target audience on a store page makes the app
child-directed, which brings Google Play's Families requirements, a content
rating, and real restrictions on what may be collected — obligations the project
has not decided to take on and should not acquire by way of a joke. The store
listing describes a puzzle game for people who like logic puzzles.

## Core game loop

1. Inspect the board and objective.
2. Build a short ordered program for the robot.
3. Press Run.
4. Watch the robot execute deterministically while the active instruction is understandable.
5. Win, or understand exactly why the plan failed.
6. Correct the program without unnecessary re-entry work.
7. Retry and optionally optimize the solution.
8. Progress to a slightly harder puzzle.

A single early level should usually take seconds to a few minutes, not tens of minutes.

The whole loop works from the keyboard alone as well as by pointer (D-069),
because the extension is only ever a desktop tab: Tab and Shift+Tab reach every
control and Enter or Space presses it, and the console has keys of its own --
↑ ← → add Forward, Left and Right, ↓ adds Pick / Drop, `1` adds Call P1,
Backspace takes the last command off, `R` runs, resumes or stops, `,` and `.`
step back and forward, and Esc goes back to the level list. A key does nothing
where its control is greyed.

## Core mechanics

### Validation/MVP foundation

- square grid;
- robot position and facing direction;
- move forward;
- turn left;
- turn right;
- context action (for example pick up/drop off or activate);
- walls/blocked cells;
- delivery goal;
- deterministic failure conditions;
- **hard instruction-slot limit per level**;
- **one callable procedure/subroutine** as the first programming-abstraction mechanic;
- optional `parCommands`/optimization target that rewards mastery but does not block progression.

The slot-limit/procedure pair is an accepted validation hypothesis, not an invitation to build a large programming language. Conditionals, variables, multiple procedures, multiple robots, and similar mechanics remain deferred unless real playtesting justifies them.

Canonical decision: D-012.

### Candidate later mechanics

Only after the main fun gate passes, consider mechanics such as switches, doors, conveyors, teleports, multiple parcels, additional procedures/conditions, or other rules that create new reasoning patterns without requiring large new systems.

## MVP scope

### Required

- Android application distributed as a Google Play-ready Android App Bundle.
- One coherent visual theme.
- Complete start-to-finish gameplay flow.
- Debugger-oriented execution UX: active instruction visibility, safe Stop/cancel, and practical correction after failure.
- First-run tutorial taught through play rather than a long instruction screen.
- Free starter content sufficient to understand and enjoy the mechanic.
- A small paid-content set behind **one non-consumable Full Game/paid-content entitlement**.
- Local progress saving.
- Restore/synchronize ownership of the non-consumable entitlement from Google Play.
- Settings sufficient for sound/haptics where implemented.
- Basic accessibility/legibility checks.
- Analytics for activation, progression, difficulty, retention proxies, monetization funnel, and reliability, implemented at MVP scale rather than hypothetical scale.
- A real feedback path for testers/users.
- Crash/error visibility.
- Privacy policy and accurate Google Play Data Safety declarations.

### Explicitly not required for MVP

- login/account creation;
- multiplayer;
- chat;
- friends;
- leaderboards;
- achievements;
- ads;
- subscription;
- consumable currency;
- cloud save;
- daily challenges;
- push notifications;
- user-generated content;
- server backend;
- web/iOS release;
- elaborate story/cutscenes;
- large inventory or cosmetic system;
- a large experiment/remote-config platform;
- session replay.

A web build remains optional if it materially reduces playtest friction; it is not a release requirement.

## Content strategy

Levels must be cheap to create and validate.

The preferred content model includes:

- stable level ID;
- content/pack ID where useful;
- schema version;
- board dimensions;
- board entities/tiles;
- robot start position/direction;
- objective;
- allowed command set;
- instruction-slot limit;
- procedure/subroutine data required by the accepted mechanic;
- optional par/optimal score metadata;
- optional tutorial metadata.

Content groupings are data organization, not necessarily separate Google Play products. For the MVP, one paid entitlement unlocks the paid-content set.

Level content should remain data, not forks of game code. The first release should favor fewer well-tested levels over a large quantity of filler.

## Paid content (planned for Android, not built)

The Android plan was a free application with free starter levels and **one
one-time, non-consumable Full Game unlock** (D-011), with no subscription, no
ads, no energy timer and no consumable currency. The purchase should feel like
buying more game, not removing intentionally created frustration. Nothing of
this is implemented: the web build and the Chrome extension carry the whole
catalogue for free, and what a player may open is decided by the daily
accrual (D-023).

The principles the purchase flow was to follow:

- Show clearly what the paid unlock contains before purchase.
- Prefer showing the offer after a positive gameplay moment rather than after repeated failure.
- Never hide already-purchased content because analytics/remote config is unavailable.
- Restore ownership automatically where possible and provide a clear recheck path where appropriate.
- Never create a fake discount or misleading urgency.
- Purchase failure must not lose progress.

## Asking for a store review

Built 2026-09-17, and off in every build until it is given the listing's
address (the last point below).

**The ask.** After finishing a level, invite the player to rate the game on its
Chrome Web Store listing. Twice in the life of the install, after finishing
level 29 and after finishing level 50, and nowhere else. The owner set that cap
explicitly: *"no more than that"*. It is the feature, not a parameter of it — a
third prompt is not a tuning decision, it is a different product.

**What that constrains.**

- Two prompts, ever, per install. The fact that a prompt has been shown is
  persisted beside progress, under its own storage key rather than inside the
  progress schema (D-022), and written before the prompt appears, so an
  uninstall — or clearing the game's site data, which erases progress too — is
  the only thing that resets it. Replaying a level is not a new occasion:
  finishing it again after its prompt was shown does nothing.
- After a completed level, never after a failed run — the same principle the
  paid unlock already follows. The anchors are catalogue positions, not level
  ids (D-055), and the prompt waits for a delivery rather than firing on
  entry. Concretely: **on finishing level 29** and **on finishing level 50**
  (the owner, 2026-09-17). Level 29 is "Everything you have", moved there for
  this among other reasons (D-055) — the ask lands on somebody who has just
  solved a hard one, not on somebody who has just walked through an easy one.
- Dismissing is one tap and is remembered. A player who says no at 29 is still
  asked at 50, because that is the agreed schedule, and never again after.
- The prompt is a link out. An extension has no in-place review API, so this
  opens the listing in a new tab. It never blocks play: it sits in the console
  under the line that says the parcel arrived, covers no control and needs no
  answer — Next, Done and editing the program all work with it showing.
- Analytics records nothing about it — not that a prompt was shown, taken or
  dismissed (the owner, 2026-09-17). That would change what the game collects,
  which the privacy page has to say first (D-068).
- The listing's address is a build flag,
  `--dart-define=COURIER_REVIEW_URL=https://…`, because the store assigns the
  extension's ID at first upload. Empty, or anything but an `https://` URL
  with a host and no whitespace, turns the feature off entirely — which is
  what the live web build and today's extension are. `tool/build_extension.sh`
  asks the game's own rule and refuses an address the game would not link to,
  rather than packing an extension that silently never asks.

**Level 50 exists, so both prompts can fire.** This paragraph once warned that
the level-50 prompt was dead because the catalogue held 42 levels. The
catalogue reached 50 on 2026-09-04 and that is settled. The positions are 29
and 50 and the cap is still two in the life of an install; what changed is
that the feature can now be built whole. See the note on D-052.

## Product differentiation

The game should not be a generic “learn programming” clone.

Desired identity:

- adult-friendly, calm visual treatment;
- automation/factory/courier fantasy rather than classroom framing;
- concise boards with strong visual readability;
- satisfying deterministic execution animation;
- debugger-like clarity that makes failures understandable rather than tedious;
- one simple abstraction mechanic that produces genuine compression/insight;
- optimization as optional mastery, not a barrier to progression;
- progressively introduced mechanics that create new reasoning patterns without requiring new art pipelines.

A competitor review has been performed as an external audit; its accepted/deferred recommendations are summarized in `docs/EXTERNAL_REVIEW.md`. Store positioning and final art direction should still be sanity-checked against live competitors before release.

## Product quality bar

The MVP is ready when a new player can install it and, without developer explanation:

- understand what to do;
- complete the tutorial;
- understand the slot limit and first procedure when introduced;
- identify the instruction/program state that caused a failure;
- correct a program without fighting the editor;
- progress through multiple levels;
- leave and resume later;
- understand what the paid unlock offers;
- test/buy/restore it correctly through Google Play flows;
- report a problem or opinion;
- use the core game even when offline after required ownership synchronization.

## Main pre-scale fun gate

Before authoring a large content set or completing monetization infrastructure, validate roughly 8–12 deliberately authored levels with at least five people who are not the developer.

The gate should answer:

1. Can players understand the objective and controls without coaching?
2. Can they identify why a run failed?
3. Can they correct the program efficiently?
4. Do they voluntarily retry?
5. Does the procedure/slot constraint create an “aha” moment rather than confusion?
6. Do any players ask for another level after finishing the available content?

Weak answers mean the mechanic/editor changes before the project scales.

## Initial product questions

Analytics and testing should help answer:

1. What percentage of players complete the first level?
2. Where does tutorial abandonment happen?
3. How many attempts and how much time does each level require?
4. Which levels create unusual restart/abandonment rates?
5. Do players understand and use the procedure rather than brute-force the route?
6. How many players return for another session/day once traffic is sufficient to measure it?
7. How many activated players view the paid-content offer?
8. Where does the purchase funnel fail?
9. What feedback themes recur across testers?
10. Which UI/UX changes are worth controlled experiments after adequate traffic exists?

## MVP success criteria

For the initial closed test, success is primarily qualitative and operational:

- no widespread crash/blocker;
- purchase/restore behavior is reliable on test accounts;
- most engaged testers can understand the game without direct coaching;
- no single early level produces repeated “I don't understand what the game wants” feedback;
- the editor/debugger makes failed programs understandable and correctable;
- testers can provide concrete feedback through the defined channel;
- analytics events arrive with correct level/content/version metadata;
- the team can identify evidence-backed improvements before production.

For production, retention/conversion targets should be set only after observing the first real baseline rather than inventing arbitrary industry benchmarks.
