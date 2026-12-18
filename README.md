# Courier Bot

**A small logic puzzle: write a short program for a delivery robot, press Run,
and watch it carry the parcel to the dock — or watch exactly where your plan
goes wrong.** Built with Flutter from one codebase for the web, a Chrome
extension and Android, offline-first, in 13 languages. Developed by one person
directing AI coding agents under a written, repository-enforced process.

> **Status: paused (December 2026).** The MVP is playable end to end: 50
> levels, a step-through debugger, 13 languages. It was published as a Chrome
> extension and a web build in September 2026 and as an itch.io package in
> October. Android builds a debug APK and was never released. The game is free
> and every level ships to everyone. This repository is a public snapshot of the
> code and documents, without history. Details in [docs/STATUS.md](docs/STATUS.md).

![Level 50 paused on step 15 of 16: the main program calls the procedure P1, the executing command is highlighted, and the route so far is drawn on the board](tool/store/01-program.png)

| Level list | A run that fails, and says why | Terrain: ice, conveyor, balloon |
|---|---|---|
| ![The level list with progress and per-level slot counts](tool/store/02-levels.png) | ![The robot blocked by a wall; the failing command is marked red](tool/store/03-blocked.png) | ![A late level combining walls, ice, a conveyor belt and a balloon](tool/store/04-terrain.png) |

The screenshots are rendered from the running app by
[`tool/store_shots.dart`](tool/store_shots.dart), not mocked up.

## In 30 seconds

- **What it is:** a programming puzzle game for people who like logic puzzles.
  Each level gives a board, a parcel, a dock and a fixed number of instruction
  slots; from level 7 there is one callable procedure, so the shortest solution
  is a small act of abstraction rather than a list of moves.
- **What is interesting about it as engineering:**
  - a **deterministic simulator** in pure Dart, separate from rendering;
  - **50 levels checked by a solver on every test run** — each must be
    solvable at exactly its declared par, and a level that teaches a mechanic
    must be *unsolvable* without it;
  - **13 languages** generated from translation sources, with fonts cut to the
    glyphs actually used, and right-to-left layouts tested;
  - **one build, three surfaces**: web, a Manifest V3 Chrome extension with no
    permissions and no remote code, and Android;
  - **offline and private by default**: analytics is compiled out unless a
    build is given an endpoint, and the extension asks before sending anything;
  - **documentation held to the code**: a CI check fails when a document
    states a level count, language count or file that the code contradicts.
- **How it was built:** with AI agents (Claude Code, OpenAI Codex) working
  under rules that live in this repository — [AGENTS.md](AGENTS.md), a
  [decision log](docs/DECISIONS.md) of 78 entries, a
  [two-agent handoff protocol](docs/agents/PROTOCOL.md) with its own tooling,
  and CI gates. See [How it was built](#how-it-was-built).

## Stack

| | |
|---|---|
| App | Flutter (stable channel; Dart 3.11+), Material, `CustomPainter` for the board |
| Packages | `shared_preferences`, `http`, `intl`, `flutter_localizations` — nothing else at runtime |
| Content | JSON level files under [`assets/levels/`](assets/levels/), versioned schema |
| Art | Raster sprite atlases with mip tiers, composited by the painter; Canvas fallback for every material |
| Localisation | Python translation sources → ARB → `flutter gen-l10n`; Noto fonts subset per script (OFL) |
| Analytics receiver | Python, FastAPI + uvicorn, append-only JSONL ([`server/`](server/README.md)) |
| Tooling | Python 3 (stdlib, Pillow for art metrics, fontTools for font subsetting), Bash build scripts |
| CI | GitHub Actions |

## Engineering notes for the five-minute read

**The simulator is the source of truth.** `lib/game/domain/` holds the rules:
a program (`main` plus procedure `P1`) and a level definition go in, a list of
recorded steps and an outcome come out, and the same inputs always give the
same result. There is no frame-rate dependence and no Flutter import. The
painter in `lib/game/presentation/board_painter.dart` draws one animation frame
as a pure function of its input, and the step-back debugger is a cursor into
the recorded steps rather than a re-run. Failures are typed
(`blocked`, `invalidAction`, `objectiveNotMet`, `carriedInLoop`), and the UI
tells the player which one happened.

**Levels are data, and a solver audits them.** `lib/game/domain/solver.dart`
searches over real programs on the real simulator.
[`test/levels/bundled_levels_test.dart`](test/levels/bundled_levels_test.dart)
runs it over the whole catalogue on every `flutter test`: every level must be
solvable at exactly its declared par, and every level that offers the
procedure or a terrain cell is stripped of it and must then be proved
unsolvable — so no level can teach a mechanic the player can ignore. New kinds
of cell (walls, ice, conveyors, balloons, turntables) arrive on a fixed
ten-level rhythm ([D-024](docs/DECISIONS.md)), and
[`tool/check_docs.py`](tool/check_docs.py) holds the documentation to the
positions they actually arrive at.

**Thirteen languages without hand-edited strings.** English, Chinese, Hindi,
Spanish, French, Arabic, Bengali, Portuguese, Russian, Urdu, Indonesian,
Japanese and German. Translations live in `tool/l10n/translations/*.py`; a
script builds the ARB files and Flutter generates `lib/l10n/`. CI checks every
locale against the English for keys, placeholders and plural forms, and checks
that the bundled fonts — cut down to the characters each script actually uses —
can draw every string. Arabic and Urdu are laid out right to left, Urdu in
Nastaliq, and widget tests assert where the engine actually places characters.

**One build, three surfaces.** The web build is the Flutter web output served
with its own renderer (no CDN). The Chrome extension is that build plus a
manifest: [`tool/build_extension.sh`](tool/build_extension.sh) refuses to pack
anything that would fetch remote code, declare a permission, carry an inline
script (which Manifest V3 silently refuses to run — a lesson recorded in
[D-076](docs/DECISIONS.md)), or skip the daily level calendar. Android is the
same code in the official scaffold; a manual workflow builds a debug APK.

**Privacy is designed, not bolted on.** The game has no account and keeps
progress on the device. Analytics is four anonymous events with no identifiers
and arrival times rounded to the hour, and it is **off unless the build is
given `COURIER_ANALYTICS_ENDPOINT`** — the default is a no-op implementation,
and nothing in this repository passes an endpoint. The Chrome extension asks
before sending anything. The receiver in [`server/`](server/README.md) refuses
anything the game does not send and stores no IP addresses, and a test reads
the Dart event definitions and fails if the receiver's schema drifts from them.
[docs/ANALYTICS.md](docs/ANALYTICS.md) and
[`web/legal/privacy.html`](web/legal/privacy.html) describe it; two tests hold
that page to what the code sends.

**Accessible by default.** Every control is reachable by Tab with a visible
focus ring; the game has its own keys (arrows add commands, `R` runs, `,` and
`.` step); the reduce-motion setting is honoured; layouts are tested down to a
360 dp width and up to 2560×1440.

## Build and run

You need the Flutter SDK (stable channel) and Python 3.

```bash
flutter pub get
flutter run -d chrome                                   # play it locally
flutter run -d chrome --dart-define=COURIER_OPEN_ALL=true   # all 50 levels open now
```

Without the flag, 25 levels open on the first day and one more each calendar
day (D-023), as in the published builds.

```bash
tool/build_web.sh               # release web build in build/web
tool/build_extension.sh         # Chrome extension in build/extension (load unpacked)
flutter build apk --debug       # Android debug APK
```

Optional build-time settings, all off by default:

| Define | Effect |
|---|---|
| `COURIER_ANALYTICS_ENDPOINT=https://…` | Turns on the four anonymous events, posted to that address |
| `COURIER_CONTACT_URL=https://…` | Adds a "Questions, problems or ideas" row on the About screen |
| `COURIER_URL_UNLOCK=true` | Lets `?open=all` in the page URL skip the calendar (test sites) |
| `COURIER_REVIEW_URL=https://…` | Store listing that the review invitation links to |

The analytics receiver runs locally with
`pip install -r server/requirements.txt` and uvicorn; see
[server/README.md](server/README.md).

## Tests and checks

```bash
flutter test                                   # unit, widget and content tests
python3 tool/check_docs.py                     # documents agree with the code
python3 tool/l10n/check_translations.py        # every locale matches the English
python3 -m unittest discover -s server         # analytics receiver
python3 -m unittest discover -s tool -p 'test_*.py'
```

- **About 480 Dart tests in 65 files**: the simulator and solver; every bundled
  level (solvable at par, needs what it teaches, demo still delivers); widget
  tests for the editor, debugger, failure and completion flows; layout at phone
  and desktop sizes; keyboard-only play; right-to-left rendering; persistence
  and the daily calendar; analytics and consent, including that nothing is sent
  before consent and that the privacy page names every field.
- **Python tests** for the analytics receiver (schema, size limits, CORS, no IP
  stored), the report that reads its data, the plural-form parser, and the
  agent handoff state machine.
- **CI** ([`.github/workflows/`](.github/workflows/)): `ci.yml` on every ready
  pull request — documents, translations, fonts, receiver, formatting,
  analyzer, tests; `art-checks.yml` measures art sheets against the thresholds
  in [docs/ART_SPEC.md](docs/ART_SPEC.md) and re-runs every previously rejected
  sheet; `agent-protocol-checks.yml` tests the handoff tool;
  `build-android.yml` and `deploy-web.yml` (GitHub Pages) run by hand.

## How it was built

The code, the art pipeline and the translations were produced by AI agents —
Claude Code sessions and OpenAI Codex — with the owner deciding product
direction, reviewing designs and accepting or rejecting work. What makes that
an engineering process rather than a chat history is that the rules, the
decisions and the checks all live in the repository, where the next session
(which remembers nothing) finds them:

- **Rules first.** [AGENTS.md](AGENTS.md) is the operating manual every session
  reads: scope limits, architecture rules, privacy rules, testing rules and a
  definition of done. It is written for agents and humans alike.
- **Decide before building, and write it down.** Every choice with long-lived
  consequences is a dated entry in [docs/DECISIONS.md](docs/DECISIONS.md) —
  context, decision, what it costs, and what would reverse it. Acceptance
  criteria come before code: milestones carry exit criteria
  ([docs/ROADMAP.md](docs/ROADMAP.md)), art has measurable acceptance
  thresholds ([docs/ART_SPEC.md](docs/ART_SPEC.md)), and defects are pinned by
  a test written to fail first.
- **Review by a second agent.** Work moves between an *implementer* and a
  *reviewer* role through [a written protocol](docs/agents/PROTOCOL.md): a turn
  token in the repository, a handoff tool ([`tool/handoff.py`](tool/handoff.py))
  that generates every message envelope, claims serialised through Git
  fast-forward as a compare-and-swap, capped rework rounds, and an append-only
  journal. The [art review thread](docs/art/HANDOFF.md) is that process in the
  raw, including the reviewer retracting a wrong call. Translations were
  written by one agent and read by another that had not written them.
- **Automatic checks over good intentions.** "A metric may reject, never
  accept" ([D-033](docs/DECISIONS.md)): art is measured automatically, but only
  a person accepts it, and every rejected sheet becomes a regression fixture.
  The documentation checker exists because prose drifted from the code; the
  inline-script check exists because a published build once failed to start.
  Most checks name, in their own comments, the incident that produced them.
- **External audit.** A separate Claude session audited the project cold; its
  findings were accepted, deferred or declined explicitly
  ([docs/EXTERNAL_REVIEW.md](docs/EXTERNAL_REVIEW.md)).

## Repository map

```text
lib/
  game/domain/        simulator, solver, commands, level model (pure Dart)
  game/application/   game session: running, stepping, outcomes
  game/presentation/  board painter, sprites, program strip, layouts
  levels/             catalogue, loader, level list, About screen, language picker
  persistence/        progress repository, daily access clock
  progression/        progression controller
  analytics/          events, consent, HTTP client (off by default)
  review/             store review invitation (off unless configured)
  theme/              colours, materials, focus ring, script fonts
  l10n/               generated localisations (do not edit by hand)
assets/levels/        50 level files (starter + depot packs)
assets/art/           sprite atlases; assets/fonts/ subset Noto fonts + OFL.txt
server/               analytics receiver (Python)
tool/                 build scripts, solver/level tools, l10n pipeline, art metrics,
                      screenshot tools, docs checker, agent handoff tool
web/, extension/, android/   platform shells
docs/                 design, decisions, process
```

## Documentation

Product and planning:

- [docs/STATUS.md](docs/STATUS.md) — what exists, what does not, and the numbers in one place.
- [docs/DECISIONS.md](docs/DECISIONS.md) — the decision log (public copy, redacted where it recorded costs or accounts).
- [docs/PRODUCT.md](docs/PRODUCT.md) — product scope, mechanics and quality bar.
- [docs/ROADMAP.md](docs/ROADMAP.md) — the milestone plan the work followed.
- [docs/EXTERNAL_REVIEW.md](docs/EXTERNAL_REVIEW.md) — disposition of an external AI audit.

Engineering:

- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) — architecture, module map and boundaries.
- [docs/TESTING.md](docs/TESTING.md) — testing strategy.
- [docs/ANALYTICS.md](docs/ANALYTICS.md) — events, privacy design and measurement rules.
- [docs/LEVEL_EDITOR.md](docs/LEVEL_EDITOR.md) — the planned level editor and the solver that gates levels.
- [docs/MECHANICS_BACKLOG.md](docs/MECHANICS_BACKLOG.md) — shipped board cells and candidates.
- [server/README.md](server/README.md) — the analytics receiver.

Visual design and art:

- [docs/VISUAL_DESIGN.md](docs/VISUAL_DESIGN.md) — the visual language, motion rules and how to review a visual change.
- [docs/UI_MATERIAL_SYSTEM.md](docs/UI_MATERIAL_SYSTEM.md) — the iron-and-maple construction for UI surfaces.
- [docs/ART_SPEC.md](docs/ART_SPEC.md) — dimensions, palette and acceptance thresholds for board art.
- [docs/art/BREAKDOWN.md](docs/art/BREAKDOWN.md) — the Canvas/raster split and the asset checklist.
- [docs/art/reference/README.md](docs/art/reference/README.md) and [docs/art/reference/selected/README.md](docs/art/reference/selected/README.md) — what each reference image is normative for.
- [docs/SOUND.md](docs/SOUND.md) — the intended sound design (not built).

Working with agents:

- [AGENTS.md](AGENTS.md) — rules for AI-assisted development.
- [docs/agents/PROTOCOL.md](docs/agents/PROTOCOL.md) — the project-agnostic handoff protocol.
- [docs/agents/ONBOARDING.md](docs/agents/ONBOARDING.md) — what a new agent reads first.
- [docs/agents/IMPLEMENTER.md](docs/agents/IMPLEMENTER.md) and [docs/agents/REVIEWER.md](docs/agents/REVIEWER.md) — the two roles.
- [docs/agents/CHANNEL.md](docs/agents/CHANNEL.md) and [docs/agents/CLAUDE_CHANNEL_PROMPT.md](docs/agents/CLAUDE_CHANNEL_PROMPT.md) — the message channel between them.
- [docs/agents/SESSION_HANDOFF.md](docs/agents/SESSION_HANDOFF.md) — lessons a session leaves for the next one.
- [docs/art/HANDOFF.md](docs/art/HANDOFF.md) — the append-only art review thread between the two agents.

`tool/check_docs.py` fails CI if a document under `docs/` is not linked here.
Pull request and issue numbers cited in the documents refer to the original
private repository.

## Licences

- **Code, tests, tools, level data and documents:** MIT ([LICENSE](LICENSE)).
- **Artwork and screenshots** (`assets/art`, `docs/art`, `tool/store`,
  `tool/shots`, app icons): all rights reserved.
- **Fonts:** the bundled Noto fonts are under the SIL Open Font License 1.1
  ([assets/fonts/OFL.txt](assets/fonts/OFL.txt)).

## Contact

Questions, problems or ideas: open an issue on GitHub.
