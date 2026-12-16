# Architecture

## Goals

The architecture should make the game easy to finish, easy to test, and cheap to extend with levels.

Primary qualities:

- deterministic gameplay;
- offline-first operation;
- small dependency surface;
- data-driven content;
- testable core logic;
- replaceable integrations for billing, analytics, experiments, and persistence;
- no backend in the default MVP path. [Note, 2026-09-17: with one exception
  since D-065, the analytics receiver in `server/`, a small separately hosted
  service, deployed 2026-09-16. Nothing in the game waits on it, and a build
  that is not given its address never contacts it.]

## Technology choice

### Flutter

Flutter is the application shell and UI framework for the Android-first MVP. It provides the screens, navigation, settings, store UI, accessibility semantics, dialogs, and platform integration.

### Board rendering

The board is composed by a Flutter `CustomPainter` (`BoardPainter`) inside an
animated widget (`BoardView`). There is no game engine dependency: Canvas owns
layout, clipping, state and animation, while `BoardSprites` supplies authored
512 px material textures for the paper and floor. Missing or undecodable art
falls back to Canvas so asset loading can never produce a blank board.

Rendering must not become the owner of business/game truth. The painter is a pure function of a frame description, and the command simulator remains usable without rendering. Canonical decision: D-014.

### Pure Dart domain layer

Core puzzle rules should be represented as pure Dart objects/functions whenever practical. This enables fast deterministic unit tests and later tooling such as level validators, solvers, or level generators.

## Current and target module boundaries

The repository already contains the application/game/level/progression/persistence/analytics/localization core. Purchase, experiment, feedback, audio and richer settings modules below are **target boundaries**, not claims that every file already exists; they are marked `planned`. `tool/check_docs.py` fails a pull request in which this map names a file that is not planned and does not exist, or omits a directory that does.

```text
lib/
  main.dart                     # reads the stored locale before the first frame
  app/
    app.dart                    # MaterialApp, locale and theme wiring
    boot_overlay.dart           # conditional export: stub / web
    boot_overlay_stub.dart
    boot_overlay_web.dart       # the loading steps the web build shows (D-047)
  game/
    domain/
      command.dart
      direction.dart
      grid_position.dart
      level_definition.dart     # versioned schema, cells, demo, limits
      program.dart              # main body plus one procedure
      robot_state.dart          # includes burst-balloon board state
      simulation.dart
      solver.dart               # reachability, par, and the forcing check
    application/
      game_session.dart         # run/step/demo lifecycle over step history
    presentation/
      game_screen.dart          # objective, console, transport controls
      game_arrangement.dart     # board in the column or beside it (D-070)
      game_keyboard.dart        # the game's keys, and focus handed on (D-069)
      board_view.dart           # interpolates session steps into frames
      board_painter.dart        # deterministic composition, pure and testable
      board_sprites.dart        # decoded raster materials with Canvas fallback
      board_decor.dart          # deterministic ambient floor decoration
      board_thumbnail.dart      # static board picture for the level list
      coach_arrow.dart          # the pointer over the one live control (D-066)
      paper_background.dart     # the page material behind the plate
      screen_layout.dart        # one measurement of the board, then held (D-051)
      program_strip.dart        # instruction slots
  l10n/
    app_localizations*.dart     # GENERATED from lib/l10n/*.arb -- never edited
    labels.dart                 # non-generated helpers over the generated class
    languages.dart              # the offered languages, each named in itself
    level_text.dart             # level titles and instructions, by id
  theme/
    courier_colors.dart         # semantic colour tokens, one theme
    courier_theme.dart          # token -> ThemeData mapping
    command_glyph.dart          # vector command icons
    material_surface.dart       # the iron-and-maple construction (D-046)
    tactile_press.dart          # the press motion shared by every control
    focus_ring.dart             # where the keyboard is (D-069)
    compact_key.dart            # the small maple key under a sentence: review, consent
    courier_layout.dart         # the column width, applied per screen (#43)
  levels/
    level_catalog.dart          # the catalogue and its order
    level_loader.dart
    level_select_screen.dart
    language_picker.dart        # the globe sheet (D-062)
    about_screen.dart           # version, privacy page, contact, licences
  persistence/
    progress_repository.dart
    local_progress_repository.dart
    progress_state.dart
    access_clock.dart           # daily accrual, and the test site's way past it
  progression/
    progression_controller.dart
  analytics/
    analytics.dart              # the event taxonomy, and a no-op default
    http_analytics.dart         # plain JSON to one endpoint, no SDK, no IDs
    reporting.dart              # whether a session reports, as which surface, and the one gate
    consent.dart                # the extension's Allow / No thanks, under its own key (D-071)
    consent_card.dart           # the question at the top of the extension's level list
  review/
    review_invitation.dart      # the two store invitations and their own key (D-052)
    review_invitation_prompt.dart  # the sentence and two keys, in the console
    review_listing.dart         # which review URLs it links to; the packer runs it too
    open_link.dart              # conditional export: stub / web
    open_link_stub.dart         # no way out of the game yet; Android goes here
    open_link_web.dart          # a new tab through window.open, no package
  purchases/                    # planned M5 boundary
    entitlement.dart
    purchase_service.dart
    google_play_purchase_service.dart
  experiments/                  # planned lightweight seam
    experiment_config.dart
    experiment_service.dart
  feedback/                     # planned M4/release boundary
    feedback_service.dart
  settings/                     # as product needs justify
  shared/

assets/
  levels/
    starter/                    # the opening block
    depot/                      # everything after it
  art/
    bg/                         # quiet paper material
    floor/                      # accepted 512 px marble tiles
    props/                      # parcel, paper, steel, balloon, turntable
    robot/                      # the raster robot, 48-256 px mips
  fonts/                        # cut to the glyphs the ARB files use
  audio/                        # planned M3 boundary
```

Exact paths may evolve, but the boundaries should remain clear. `docs/STATUS.md` is the source of truth for what is actually implemented at a given checkpoint.

## Domain model

Current/near-term domain concepts include:

- `GridPosition`;
- `Direction`;
- robot command/instruction;
- callable procedure/subroutine representation;
- instruction-slot constraint;
- `RobotState`;
- board entities/tiles;
- objective;
- `LevelDefinition`;
- simulation state/result/steps;
- `ProgressState`;
- content grouping/pack identifier where useful;
- paid-content `Entitlement` once billing is implemented.

The simulator takes a `LevelDefinition` plus program representation and returns deterministic state transitions/results.

Rendering observes those state transitions and animates them; it does not decide whether a move was legal.

## Simulation rules

The simulation should support two speeds conceptually:

1. **Logical execution** — immediate deterministic state transitions for tests/validation.
2. **Presentation execution** — the same transitions played with animation delays/effects.

This separation prevents animation code from introducing gameplay bugs and makes it possible to test many levels quickly. It also enables debugger UI such as current-instruction highlighting and, later if useful, step/scrub navigation over deterministic history.

Run cancellation belongs to the presentation/session layer: cancelling animation must not change the deterministic result of the same level/program input.

The result reaches the player through one line. `SessionStatus` is what the
console is doing stated as a fact, with no language in it; `_StatusLine` is
what puts it into words, and it carries one thing at a time. When two things
are true at once it says the news and not the advice: a verdict, a paused run's
position, a stopped run and a program waiting on an empty P1 all outrank "this
section is full", which is what the line says when the console has nothing
else. That order matters because every bundled level's slots are exactly its
par (D-026), so a program long enough to be an answer fills the row being
edited on all fifty of them — a guard that stood down the failure while the row
was full stood it down at the one moment a player runs (D-075).

## Level data

Levels are bundled assets for the MVP and loaded through a versioned schema.

The current schema will evolve for D-012. A representative target shape is:

```json
{
  "schemaVersion": 2,
  "id": "starter-001",
  "packId": "starter",
  "width": 6,
  "height": 6,
  "robot": {"x": 1, "y": 4, "direction": "north"},
  "tiles": [],
  "objective": {"type": "deliver", "targetId": "dock-a"},
  "allowedCommands": ["forward", "left", "right", "action", "procedure1"],
  "instructionLimit": 8,
  "procedureSlots": 4,
  "parCommands": 6
}
```

This is illustrative until the procedure representation is implemented and tested. Freeze the next schema version only with code/tests in the same change.

Level IDs and content/pack IDs become long-lived identifiers used by saves and analytics; after production they must be treated as stable.

## Progression and persistence

The app should persist at least:

- completed level IDs;
- best result/command count if scoring exists;
- current/unlocked progression state;
- settings;
- cached paid entitlement state with timestamp/source metadata as appropriate;
- content/schema version information needed for migrations.

Persistence is accessed through interfaces so storage implementation can change without leaking throughout UI/game code.

The MVP does not require cloud save.

## Purchases and entitlements

`PurchaseService` is the application boundary for Google Play Billing.

For the MVP there is one non-consumable Full Game/paid-content entitlement (D-011), while the abstraction should remain capable of supporting more products later without redesigning gameplay code.

Responsibilities include:

- obtaining configured Play product information;
- starting a purchase;
- exposing purchase state updates;
- querying/restoring existing ownership;
- producing application-level entitlement state;
- acknowledging/completing purchases according to current platform requirements.

The game/UI consumes `Entitlement` state, not raw billing-library objects.

Google Play is the durable authority for non-consumable ownership. Local state is a cache for responsive/offline UX, not the only proof of purchase.

Server-side purchase verification is not part of the initial design. Add it only if fraud/risk, business scale, or platform requirements justify the operational cost.

## Localization boundary

Thirteen languages, and **`lib/l10n/app_localizations*.dart` is generated
output**. Editing it is editing a build artefact; the next `flutter gen-l10n`
discards the change.

The chain runs one way:

```text
tool/l10n/ui_strings.py          the English source of every UI string
tool/l10n/translations/<code>.py one file per language, written and then read
                                 by a second agent that did not write it
        |  tool/l10n/build_arb.py
        v
lib/l10n/app_<code>.arb           the intermediate Flutter understands
        |  flutter gen-l10n  (l10n.yaml)
        v
lib/l10n/app_localizations*.dart  generated; never edited
```

Four rules hold the boundary:

- **A string the player can read lives in the chain, not in a widget.** The one
  deliberate exception is the language names in `lib/l10n/languages.dart`: they
  are identical in all thirteen builds, so putting them through the ARB files
  would ask thirteen translators to copy the same thirteen words. A screen
  reader's labels are read by a player too. The solved-level line and the
  program row's spoken label broke this rule and were English in every build,
  and in Urdu the line came out as ".commands — the shortest there is 13": an
  English sentence in a right-to-left paragraph is laid out in pieces.
- **`tool/l10n/check_translations.py` gates every locale** on the same keys,
  the same placeholders and its own plural forms, and CI runs it. A dropped
  `{count}` is not a typo, it is a hole in a sentence that nobody sees until
  somebody plays in that language. It also holds **English** to the typography
  the other twelve are written in: a multiplication sign rather than a letter
  x, an em dash rather than a spaced hyphen, one ellipsis character rather than
  three full stops. English is the source the translators work from and the
  only language nobody diffs against anything, so it kept "P1 x2" and "is
  full - edit a slot" while all twelve translations were set properly. Three
  patterns, each one a mistake this inventory has made; a hyphen inside a word
  is none of its business. The characters cost the bundled faces nothing —
  every one of them was already in a translated string, so `pack_fonts.py`
  cuts the same glyphs it cut before.
- **A count is a plural, not a number spliced into a sentence.** "{count}
  commands" is wrong for one command in English, for three in Russian and for
  eleven in Arabic. The level list's "{count} slots" and "Opens in {days}
  days" were written that way and read "3 ячеек" and "بعد 11 أيام" until they
  were converted. A string that carries a count is an ICU plural with a whole
  sentence in each branch, and intl picks the branch at runtime.
  `tool/l10n/plurals.py` records which forms each language must write — two in
  English, four in Russian (three that whole numbers reach, plus the `other`
  ICU requires), six in Arabic, one in Japanese — and the checker holds every
  translation to exactly those, because a missing form does not fail: it falls
  back to `other`, which in Russian is the form for fractions. The checker also
  requires every UI string given a number to be a plural in English, unless
  its key is in `NOT_A_COUNT` in `check_translations.py` with the reason no
  word in it agrees with the number: a position such as "Level 3 of 50", a
  slot's index, "P1 ×3". That rule reads the declared types, so every name an
  English string reads must be declared, and no name declared that it does not
  read: gen_l10n builds an undeclared `{count}` as `Object`, and the count rule
  would never see it. `plurals.py` is a hand copy of intl's rules, so
  `test/l10n/plural_forms_test.dart` asks intl itself: every plural in every
  ARB file has exactly the forms intl reaches for 0 to 1000 (plus `other`),
  and a form that covers more than one number shows it. The same test writes
  the forms out for one language of each rule: English, French, Russian,
  Arabic and Japanese. A count beside Arabic-script words needs no bidi
  marks; the words around it give it a direction. A count with no letters
  beside it, such as the level list's "0 / 13", does, and `build_arb.py`
  isolates it.
- **Fonts are part of the boundary.** The engine's font has no Devanagari,
  Bengali, Arabic or Han, and the web build cannot reach a font CDN, so six
  faces are bundled and cut by `tool/l10n/pack_fonts.py` to the glyphs the ARB
  files use. CI runs `pack_fonts.py --check`, which fails when a string has a
  character its locale's face cannot draw; it also holds each language's own
  name to the face for its script, because the picker shows all thirteen
  scripts to every player and two of those glyphs appear in no translated
  string. The faces are under the SIL Open Font License, which has to
  accompany every copy, cut or not: it ships beside them as
  `assets/fonts/OFL.txt`, carrying each file's own copyright line, and `main`
  registers it with Flutter's `LicenseRegistry` so a licence page names the
  fonts as well as the packages. A test fails when a bundled file's copyright
  line is missing from it. Line height belongs to the face too, for one
  script: nastaliq needs 2.5 em a line, so `CourierTheme.forLocale` gives an
  Urdu reader every text style with its line height left to the face -- which
  sets a line of Latin alone in that game at Roboto's own 1.17 em -- and no
  other reader's theme changes. A label on the level screen that stands on one
  line is then held back down, to the least height its strokes were measured
  to need, by a strut `CourierTheme.oneLine` gives only where the theme left
  the height to the face (`docs/VISUAL_DESIGN.md`, Typography). The console's
  growth is measured from one status line, so every status sentence a player
  can reach is written to stand on one line in the narrowest column the game
  supports, and a test holds the translations to that budget (D-073). Because
  taller lines make a taller instruction band, and the board used to be
  whatever the column had left, a board in the column now keeps a floor of
  20 dp a cell while the level stands as it opened
  (`GameArrangement.boardFloor`): the band is offered only the room above it,
  and a pinned instruction that will not stand there shows the folded row the
  other 48 levels show, one tap from the whole of it (D-074).

The player's choice lives in a `LocaleController` over `SharedPreferences` and
outranks the device; `main` reads it before the first frame so the game never
flashes the wrong language. Layout is a consequence and not an afterthought:
the widest translation, not the English one, is what a 360 dp screen has to
hold (D-063).

## Analytics boundary

Gameplay code should depend on a small interface such as:

```text
Analytics.capture(event)
```

Events should be typed or centrally defined rather than scattered string literals.

The provider must be replaceable. Product decisions should be based on stable semantic event names defined in `docs/ANALYTICS.md`, not vendor-specific auto-capture names.

Analytics must fail open: network/provider failure cannot block gameplay, progression, or purchases.

## Experimentation boundary

UI/UX experiment candidates should read from a tiny `ExperimentService` / configuration model rather than directly calling a vendor SDK from widgets.

Requirements:

- safe local defaults;
- stable assignment when an actual experiment exists;
- asynchronous remote fetch must not cause layout flicker where avoidable;
- cached values may be used offline;
- experiment exposure should correspond to actual exposure, not merely app launch.

The MVP needs the seam, not a large experiment platform. The mandatory closed-test cohort is primarily qualitative and too small for most meaningful A/B conclusions.

## Candidate measurement stack

The initial preferred direction is:

- a product-analytics platform behind our abstraction, with **PostHog** a strong candidate;
- crash/reliability reporting through a dedicated mobile crash tool such as Firebase Crashlytics if needed;
- session replay disabled by default until privacy/Data Safety review and explicit value justification.

A final provider choice should be recorded in `docs/DECISIONS.md` before integration. Avoid installing overlapping SDKs without a clear reason.

## Offline behavior

The core game must work without network after installation and entitlement synchronization.

Offline expectations:

- bundled free levels work;
- locally cached purchased content remains usable when reasonable after ownership has been established;
- analytics events may queue/drop safely according to provider behavior;
- remote config/experiments fall back to safe cached/default values;
- lack of analytics network never creates a modal blocker;
- purchase initiation itself may require Google Play/network availability and should fail clearly.

## Error handling

Prefer explicit application states over exceptions as control flow for expected cases.

Critical boundaries needing structured error handling:

- level load/validation;
- persistence read/write;
- purchase initialization/query/purchase/restore;
- remote configuration if present;
- analytics initialization/capture;
- asset loading;
- asynchronous game-session cancellation/disposal.

A corrupt optional integration must not make the entire game unlaunchable where graceful fallback is possible.

## Testing architecture

The architecture is considered healthy if we can:

- run simulator tests without Flutter bindings;
- validate every level in one test command;
- verify slot/procedure constraints deterministically;
- substitute fake persistence;
- substitute fake billing and simulate every purchase state;
- substitute fake analytics and assert semantic events/properties;
- substitute deterministic experiment variants;
- render/test key Flutter flows without live network services;
- prove cancelling presentation execution cannot mutate domain correctness or notify disposed listeners.

See `docs/TESTING.md`.

## Backend trigger conditions

Reconsider a backend only if at least one becomes material:

- server-side purchase verification is justified by fraud/revenue risk;
- cross-device progress sync becomes a real user need;
- content must ship dynamically without app releases and local bundles become insufficient;
- administrative/live-ops workflows need server state;
- cheating materially affects a future competitive feature;
- regulatory/business requirements require server-controlled records.

Until then, a backend is complexity without product value.
