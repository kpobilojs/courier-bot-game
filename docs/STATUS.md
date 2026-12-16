# Development Status

Updated: 2026-12-16

**The project is paused.** The MVP is playable end to end in a browser and as a
Chrome extension; the Android scaffold builds a debug APK but has never been
released. Nothing below is in progress. This public copy is a snapshot of the
code and documents at the point development stopped, without history: pull
request and issue numbers cited in the documents (`#52`, `#69`, ...) refer to
the original private repository.

## The numbers, in one place

Everything else in this repository that restates these should point here
instead. `tool/check_docs.py` reads them out of the code on every pull request
and fails the ones that have drifted.

| | |
|---|---|
| Levels in the catalogue | **50** (13 `starter` + 37 `depot`) |
| New cell arrives at | 5 walls, **14** ice, **24** conveyor, 35 balloon, 45 turntable |
| Procedure arrives at | level 7 |
| Level schema versions in use | 2 (base), 3 (ice), 4 (balloons), 5 (turntables) |
| Languages offered | **13**, chosen by the player or by the device |
| Open on a first visit | 25, then one more per calendar day (D-023) |
| Analytics events | 4, no identifiers, each naming its surface; off unless an endpoint is configured |

The cell positions are the rule, not a drift from one. D-024's headline says
15 and 25 for ice and the conveyor; the owner settled on 2026-09-08 that the
shipped 14 and 24 stand and the decision is amended to match, because what the
grid promises a player is a rhythm rather than a multiple of ten. The note on
D-024 has the reasoning.

## Where it got to

- **August 2026:** deterministic simulator, the command loop with a
  step-through debugger, the first levels, CI.
- **Early September 2026:** the solver, terrain cells on a ten-level grid, the
  illustrated board, the iron-and-maple UI, thirteen languages, the guided
  first level, the analytics client and its receiver.
- **Late September 2026:** published as a Chrome extension (with a consent card
  before anything is sent, D-071) and as a web build.
- **October 2026:** an itch.io package with the whole catalogue open (D-078).
- **December 2026:** paused. The project's own web address and analytics
  endpoint were retired; the public source builds a game that reports nothing.

## What is built

- Flutter application and official Android scaffold;
- deterministic pure-Dart simulator;
- playable command queue with `forward`, `left`, `right`, `action` and `procedure1`;
- hard instruction-slot limit plus one callable procedure;
- hybrid board rendering: Flutter `CustomPainter` geometry/animation plus
  authored 512 px floor and paper textures (D-014, D-030, D-041);
- one warm cartoon visual system drawn in relief, shape-first and single-theme (D-015, D-017);
- step-forward / step-back debugging and a playback speed control;
- versioned JSON level definitions;
- fifty levels, a new kind of cell about every ten (D-024);
- a solver that computes par, proves reachability, and proves a level needs the
  mechanic it teaches — run over every bundled level by the test suite;
- level catalog and sequential progression;
- local completion/best-command persistence behind `ProgressRepository`;
- daily level accrual behind `AccessClock`, with a build-time switch that lets
  the test site skip the calendar and a published build refuse to (D-056);
- an analytics client: four events, no identifiers of any kind, and a no-op
  implementation that ships whenever no endpoint is configured — which is the
  default;
- the receiver those events are for: `server/` — validation, the two routes,
  an append-only writer — and a test that reads `lib/analytics/analytics.dart`
  and fails if the two lists of event names ever disagree;
- thirteen languages, generated from Python translation sources through ARB
  files, with cut-down bundled fonts for the five scripts the engine cannot
  draw (D-061);
- an in-game language picker that outranks the device (D-062);
- a wordless guided first level: one live key at a time under a bouncing
  arrow, ending on Run (D-066);
- keyboard play throughout: every control a Tab stop with a focus ring, game
  keys for the commands, Run, delete, stepping and back, and the platform's
  reduce-motion setting honoured (D-069);
- an adaptive game screen: the header, the hint and the console keep one
  640 dp column at their phone sizes, and on a window with room beside it the
  board stands there instead of under it (D-070);
- an About screen beside the globe: version, the privacy page, a contact link
  when the build is given one, and the licence list;
- a store review invitation after catalogue positions 29 and 50, capped at two
  and off in every build that is not given the listing's address (D-052);
- a consent card in the Chrome extension, and an "Anonymous counts: On / Off"
  row on its About screen: nothing is sent, `opened` included, until the player
  allows it (D-071);
- widget tests for the editor, debugger, failure and completion flows;
- a developer screenshot tool for reviewing visual changes;
- CI for the documents, translations, fonts, the endpoint, formatting, analyzer
  and tests; art and agent-protocol checks; a manual GitHub Pages deploy; a
  manual Android debug APK workflow;
- build scripts for the Chrome extension (`tool/build_extension.sh`) and the
  itch.io package (`tool/build_itch.sh`).

## The playtest gate was not run

Two people who do not program played an early build. The short version is that
their difficulty was **linguistic, not cognitive**: movement was already
language-free, while the two things a first delivery needs — the pinned
instruction and `Pick / Drop` — were English only. Two changes came out of it
and both are live: the wordless guided first level (D-060, D-066) and thirteen
languages (D-061, D-062). The owner then decided to ship and measure rather
than recruit and observe (D-064). The four anonymous events answer **where**
people stop, not **why**; `docs/ROADMAP.md` item 4 lists which questions the
events cannot answer.

## Not built

- **An Android release.** The scaffold builds a debug APK; there is no signed
  bundle, no store listing and no billing.
- **Billing.** Designed as one non-consumable unlock (D-011) behind a service
  boundary; not started.
- **Sound and haptics.** Deliberately deferred; the direction is written down in
  `docs/SOUND.md`.
- **The level editor.** Designed in `docs/LEVEL_EDITOR.md`; the solver it would
  gate on exists.
- **A physical-device pass.** `AGENTS.md` section 8 and `docs/TESTING.md`
  require one before any Android release.

## Documentation state

Canonical planning documents are intended to be read in this order:

1. `docs/DECISIONS.md` — accepted long-lived choices;
2. `docs/ROADMAP.md` — sequencing and milestone intent;
3. `docs/PRODUCT.md` — product scope and quality bar;
4. this file — current implementation snapshot;
5. `docs/ARCHITECTURE.md`, `docs/ANALYTICS.md` and `docs/TESTING.md` — how it
   is built, what it measures, and how it is checked;
6. `docs/VISUAL_DESIGN.md` and `docs/UI_MATERIAL_SYSTEM.md` — the implemented
   visual language;
7. `docs/ART_SPEC.md` and `docs/art/BREAKDOWN.md` — raster asset standards,
   ownership boundaries and acceptance checks;
8. `docs/SOUND.md` — the intended sound design, not yet built;
9. `docs/MECHANICS_BACKLOG.md` — candidate board cells and their status;
10. `docs/LEVEL_EDITOR.md` — the planned editor and the solver that validates levels;
11. `docs/agents/PROTOCOL.md` and the rest of `docs/agents/` — how two agents
    hand work between themselves without a chat window;
12. `docs/EXTERNAL_REVIEW.md` — disposition of the Claude external audit.

`README.md` links every one of them, and `tool/check_docs.py` fails a pull
request that adds a document without adding the link.
