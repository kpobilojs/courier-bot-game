# Decision Log

This is a lightweight record of decisions with long-lived product or technical consequences.

Use statuses: `proposed`, `accepted`, `superseded`, `rejected`.

**On the dates.** `Date` and `Status` were dropped from D-026 onward and have
been restored from this file's own history. That recovery is exact for D-054
and after, where each entry arrived in its own commit. It is **not** exact for
D-026 to D-053: those were squash-merged into `master` together, so they all
read 2026-09-04 -- the day they were *recorded*, not the day each was taken,
which was somewhere in the days before it. The D-number is the reliable
ordering; the date on those entries is an upper bound. `tool/check_docs.py`
fails a pull request that adds an entry without both fields, so the gap does
not reopen.

**An entry is never edited to match a later world.** A decision that said the
catalogue held 42 levels was true the day it was written, and rewriting it
would destroy the only thing a log is for. Where a later fact changes what a
decision *implies*, it goes in as a dated note inside that entry.

**This is the public copy, and it is redacted.** The entries are as written
except where they recorded money (prices, plans, costs), hosting accounts and
DNS records, store-dashboard and marketing figures, or links to working
documents that are not published here. Those passages are shortened or
replaced by a neutral description, marked *[Redacted in the public copy]* where
something of substance was taken out. Every decision number is kept, so
references across the repository still resolve. Pull request numbers (`#69`)
refer to the original private repository.

## D-001 — Android-first Flutter + Flame

- **Date:** 2026-08-14
- **Status:** accepted; the Flame half is superseded by D-014
- **Context:** The MVP is a small deterministic 2D puzzle, the developer has limited mobile experience, and the target is a polished release in roughly 2–3 weeks of active development.
- **Decision:** Use Flutter for the Android application/UI and Flame for 2D game presentation where useful. Keep core puzzle simulation in pure Dart.
- **Consequences:** Fast UI iteration, one language/toolchain, simple Android packaging, and testable rules without a heavy game engine. Avoid using Flame as the source of gameplay truth.
- **Revisit if:** the chosen mechanic changes to require substantial physics, scene tooling, or animation workflows better served by another engine.

## D-002 — Offline-first, no backend for MVP

- **Date:** 2026-08-14
- **Status:** accepted
- **Context:** The game has no account, multiplayer, chat, competitive state, or cloud-save requirement. Levels can ship with the app and non-consumable ownership can be restored through Google Play.
- **Decision:** Do not build Symfony/MySQL infrastructure for the first release.
- **Consequences:** Lower cost, fewer failure modes, easier privacy story, and faster delivery. Local progress does not sync across devices.
- **Revisit if:** purchase fraud risk becomes material, cross-device sync becomes a validated need, or live content/admin workflows justify server state.

> **Note, 2026-09-17 — no longer backend-free.** D-065 (2026-09-08) is where
> this stops being true, as that entry says: the analytics endpoint runs on its
> own Render service, answering since 2026-09-16, with its code in `server/`.
> It is Python on a disk rather than Symfony/MySQL, and nothing a player does
> waits on it; progress is still local and the game still plays offline.

## D-003 — Data-driven level content

- **Date:** 2026-08-14
- **Status:** accepted
- **Context:** The product must support cheap creation of new free/paid level content without large art/code effort.
- **Decision:** Represent levels as versioned declarative data loaded through a validated level model.
- **Consequences:** Level IDs become stable external identifiers for progress and analytics. Level validation/tooling is part of the product architecture.
- **Revisit if:** a future mechanic genuinely cannot be expressed without scripted behavior; prefer schema extension before bespoke per-level code.

## D-004 — Non-consumable paid level packs

- **Date:** 2026-08-14
- **Status:** superseded by D-011 for MVP packaging
- **Context:** Monetization should align with the product: players buy additional game content, not consumable currency or recurring access.
- **Decision:** The retained principle is that paid content uses one-time non-consumable Google Play ownership. The original assumption of multiple paid pack SKUs is superseded by D-011 for the first release.
- **Consequences:** Entitlement restoration remains mandatory. Billing code must handle ownership/recovery correctly. No subscription/ad economy is needed for MVP. Content may still be grouped internally into packs without each grouping becoming a Play product.
- **Revisit if:** later product evidence supports separable paid expansions and current Google Play rules permit them.

## D-005 — Analytics and feedback are MVP requirements

- **Date:** 2026-08-14
- **Status:** accepted
- **Context:** The goal is not only to publish but to improve the game based on real behavior and tester/user feedback.
- **Decision:** Instrument activation, progression/difficulty, monetization funnel, and reliability before meaningful closed testing. Provide a qualitative feedback path. Build an experiment/feature-flag seam early enough that UI/UX changes can later be A/B tested.
- **Consequences:** Event taxonomy, privacy/Data Safety, and analytics validation become Definition-of-Done concerns. Analytics failure must never block offline gameplay.
- **Revisit if:** never; the provider can change, but evidence-driven development remains a project principle.

## D-006 — Analytics provider choice

- **Date:** 2026-08-14
- **Status:** proposed
- **Context:** PostHog currently provides a Flutter SDK with product analytics, feature flags, mobile session replay, and surveys. Firebase offers Google Analytics/Remote Config/A-B Testing and Crashlytics. Installing overlapping SDKs creates maintenance/privacy cost.
- **Proposed decision:** Prefer PostHog for product analytics, flags/experiments, and qualitative tooling, with provider-neutral application interfaces. Evaluate a dedicated crash tool separately. Keep session replay disabled until privacy/Data Safety review.
- **Consequences if accepted:** strong feedback/experimentation loop and later direct analysis tooling, while preserving replaceability in application code.
- **Acceptance gate:** verify the exact Flutter SDK behavior, pricing/data region, privacy implications, Data Safety requirements, and whether a separate crash SDK is actually needed when implementation begins.

> **Note, 2026-09-17 — not adopted.** No PostHog SDK was ever added. D-065 chose
> a self-hosted endpoint on Render, and D-068 switched it on for the web build:
> four events from `lib/analytics/`, no identifiers, no vendor SDK. The status
> above is left as it was written.

## D-007 — Small-sample closed testing is qualitative first

- **Date:** 2026-08-14
- **Status:** accepted
- **Context:** Google Play currently requires at least 12 continuously opted-in testers for 14 days for applicable new personal accounts, but that cohort is too small for most meaningful product A/B tests.
- **Decision:** Use the closed-test phase for usability observation, funnel sanity checks, bug/reliability discovery, and structured feedback. Do not claim statistically meaningful UI/UX experiment winners from the minimum cohort.
- **Consequences:** Experimentation architecture is prepared early, while actual controlled A/B testing begins only when traffic/sample supports it.

## D-008 — Android application ID

- **Date:** 2026-08-14
- **Status:** accepted
- **Context:** The generated Flutter scaffold initially used `com.kpobilojs.courier_bot`. The Android application ID is a durable publishing identity and should be deliberately chosen before Play Console setup.
- **Decision:** Use `com.kpobilojs.courierbot` as the Android namespace and application ID. Keep it stable even if the public game title changes later.
- **Consequences:** Kotlin source uses the matching namespace. Store branding remains independent of the technical package identifier.
- **Revisit if:** only before the first Google Play application record/release is created and there is a compelling ownership or branding reason.

## D-009 — Local progress persistence

- **Date:** 2026-08-14
- **Status:** accepted
- **Context:** M2 needs offline persistence for completed levels and best command counts, but this data is small, local, and non-critical. Purchase ownership must remain a separate Google Play concern.
- **Decision:** Persist local game progress through the `ProgressRepository` boundary using `shared_preferences` with its `SharedPreferencesAsync` API. Store a versioned JSON payload containing completed level IDs and best command counts.
- **Consequences:** Progress survives normal app restarts without a database or backend. Corrupt local data falls back safely. Local storage is never treated as authoritative proof of paid entitlement.
- **Revisit if:** progress data becomes relational/large, cross-device sync is validated, or storage reliability requirements exceed the package's intended use.

## D-010 — Project purpose: learning-oriented commercial MVP

- **Date:** 2026-08-14
- **Status:** accepted
- **Context:** The first game's highest value is learning the complete mobile game lifecycle in a real published product, while still behaving like a commercial release rather than a disposable tutorial project.
- **Decision:** Treat Courier Bot as a learning-oriented commercial MVP. The primary success criterion is completing the real lifecycle from playable mechanic through Google Play production, analytics, billing, tester feedback and first real users. Developer time is treated as an investment in experience and reusable tooling.
- **Consequences:** Shipping is mandatory. Analytics, billing and Play release work remain in scope because they are part of the learning objective, but speculative infrastructure and revenue-maximization work are deprioritized. Reusable validators, CI/release patterns, billing boundaries and measurement discipline have value beyond the first game's revenue.
- **Revisit if:** the project unexpectedly acquires enough traction that revenue optimization becomes a primary objective, or if the learning goal has already been achieved and continued development competes with a better next project.

## D-011 — Single paid-content unlock for the MVP

- **Date:** 2026-08-14
- **Status:** accepted
- **Context:** D-004 established non-consumable paid content, but multiple small level-pack SKUs would multiply Play Console configuration, entitlement states, UI states and testing effort without adding meaningful learning value to the first release.
- **Decision:** Implement one non-consumable paid-content entitlement for the MVP, presented as a “Full Game” or equivalent unlock. Keep the purchase-service abstraction capable of supporting additional products later, but do not ship multiple paid SKUs unless evidence creates a concrete reason.
- **Consequences:** The project still learns the complete Google Play Billing lifecycle — product loading, purchase, pending/cancel/failure, acknowledgement, ownership query and restoration — with fewer failure combinations. Exact price and free/paid content boundary are decided after playtesting rather than from speculative revenue models.
- **Revisit if:** players demonstrably want separable content expansions after launch, or a later game uses the same billing abstraction with a different packaging model.

## D-012 — Validate programming depth before scaling content

- **Date:** 2026-08-14
- **Status:** accepted
- **Context:** The current command language (`forward`, `left`, `right`, `action`) can turn many levels into literal path entry. Testing that version as the final core loop risks a false conclusion: a shallow validation build could fail because the intended programming abstraction is not present yet. The external Claude review correctly identified this as a product risk.
- **Decision:** Before the main fun gate and before authoring a large content set, add a hard instruction-slot limit and one callable procedure/subroutine. Use the slot limit to prevent brute-force path entry while keeping `parCommands` as optional mastery/scoring rather than a progression gate. Validate this mechanic with a small set of levels and real players before adding a larger command language.
- **Consequences:** The MVP gains one deliberately chosen abstraction mechanic even though it adds scope. Conditionals, variables, multiple procedures and other language features remain deferred. Level schema/validator work must support the accepted mechanic. If real playtests show that the procedure/slot model is confusing or not enjoyable, change it before scaling content.
- **Revisit if:** the M1 playtest provides strong evidence for a simpler or different depth mechanic.

## D-013 — Cost-aware web-first playtest loop

- **Date:** 2026-08-16
- **Status:** accepted
- **Context:** The private repository consumes paid GitHub Actions capacity. During the M1 fun gate, most feedback concerns level clarity, command UX, and layout, which can be evaluated in Flutter Web without rebuilding and reinstalling Android after every small correction. The previous CI duplicated checks on pull requests and `master` and built an APK on every run.
- **Decision:** Use the continuously deployed web application as the default rapid playtest surface. Pull-request CI runs formatting, analyzer, and automated tests once. The `master` workflow builds and deploys Web once after merge. Android debug APKs are produced only by an explicit manual workflow for deliberate physical-device or release checkpoints. Batch closely related playtest corrections and cancel superseded workflow runs.
- **Consequences:** Faster feedback and materially lower CI-minute consumption while retaining automated protection for deterministic rules and bundled levels. Web behavior can differ from Android, so physical Android testing remains mandatory before milestone acceptance, closed testing, billing work, and release.
- **Revisit if:** native-only mechanics become central, Web stops representing the tested gameplay adequately, or the build/release pipeline changes enough to remove the duplicate-cost concern.

## D-014 — Draw the board with a Flutter CustomPainter instead of Flame

- **Date:** 2026-08-31
- **Status:** accepted
- **Context:** D-001 chose Flame "for 2D game presentation where useful". In practice the board is a static grid with one animated actor drawn entirely from Canvas primitives: no sprites, no components, no physics, no camera. Flame's `FlameGame` has no `BuildContext`, so the board could not read the application theme, could not participate in light/dark switching, and was awkward to exercise in widget tests. The M1 fun gate needs interpolated movement, failure feedback and a themed board more than it needs an engine.
- **Decision:** Render the board with a Flutter `CustomPainter` (`BoardPainter`) driven by an `AnimationController` (`BoardView`), and remove the `flame` dependency. Board colours are supplied as a plain `BoardPalette` value object so painting stays testable without a widget tree.
- **Consequences:** One fewer dependency; the board follows the theme and dark mode; board rendering is reachable from widget tests and from the screenshot tool; movement interpolation uses standard Flutter animation primitives. Deterministic rules are unaffected — the painter is a pure function of a frame description and cannot change a simulation result.
- **Revisit if:** a future mechanic needs sprite sheets, particle systems, many simultaneously animated actors, or a camera. Reintroducing Flame for the board is a contained change: it would replace `BoardView`/`BoardPainter` only.

## D-015 — One semantic visual system, shape-first legibility

- **Date:** 2026-08-31
- **Status:** superseded in part by D-017
- **Context:** The pre-M1 build used ad-hoc hard-coded colours, default Material chrome, and text symbols (`↑`, `↶`, `↷`) for commands. Two of those characters have no glyph in Roboto and render as missing-glyph boxes on Android. There was no dark theme, the instruction limit was invisible until the player hit it, and a parcel underneath the robot was not drawn at all. None of that is acceptable in a build that five non-developers are asked to understand without coaching.
- **Decision:** Adopt a single semantic colour system (`CourierColors`, light and dark, meaning-named tokens) applied through one `ThemeData` builder; draw every command icon as vector geometry; and require that every meaning colour carries is also carried by shape or text. Four independent art directions were explored and judged for readability and implementation cost before this one was chosen; the accepted direction and its rules are written down in `docs/VISUAL_DESIGN.md`.
- **Consequences:** Re-skinning is a change to one file. Dark mode works. Command icons no longer depend on font coverage. The instruction limit, the current instruction, the failing instruction and the executed route are all visible, which is what the fun gate actually measures. New UI must read colours from `CourierColors` rather than inventing values.
- **Revisit if:** playtesting shows the calm/low-contrast direction reads as unfinished to real players, or a brand/store identity requires a different palette. The token layer is designed so that is a palette change, not a rewrite.

## D-016 — Serve web engine resources from the app, not a CDN

- **Date:** 2026-08-31
- **Status:** accepted
- **Context:** `flutter build web --release` loads CanvasKit from `gstatic.com` by default. The deployed web test environment (D-013) then depends on a third-party host at run time: it fails on a restricted network, adds a third-party request to a project that documents its data flows, and produced a blank page when that host was unreachable during local verification.
- **Decision:** Build the web test environment with `--no-web-resources-cdn` so the engine resources are served from the application's own origin.
- **Consequences:** Slightly larger deployment payload; the playtest surface works on restricted networks and makes no third-party engine request. The Android release path is unaffected.
- **Revisit if:** payload size becomes a real problem for testers, or Flutter changes how web resources are packaged.

## D-017 — A single warm cartoon theme with relief, replacing the calm two-brightness system

- **Date:** 2026-09-01
- **Status:** accepted
- **Context:** D-015 chose a calm slate direction with flat shapes and a light/dark pair. Played on a real device it read as an editor rather than a game: correct, legible, and inert. The first non-developer to finish level 1 asked for the board to be redrawn "more three-dimensional, more cartoonish and cuter rather than abstract shapes", explicitly citing classic hand-drawn animation. Meanwhile the dark variant was costing a second set of decisions on every visual change while nobody had asked for it, and no evidence said it mattered to the audience.
- **Decision:** Ship **one** theme: a warm cel-animation palette drawn with relief — every object is an ink-outlined silhouette with a lit top face and a shaded front face, lit consistently from the top of the screen, sitting on its own contact shadow. The robot becomes a character with a face, and the board carries a small amount of ambient decoration (floor cracks, litter, a spider that scurries aside) that is chosen deterministically from the level ID and never lands on a cell that carries a rule. Delete the dark variant; `themeMode` is pinned to light so a device in dark mode does not fall through to Material defaults. Additional palettes are recorded as a post-launch monetization idea in `docs/PRODUCT.md`, not as a shipped feature.
- **Consequences:** One painting to maintain instead of two, so a visual change is decided once. The board reads as a place rather than a diagram, which is what the fun gate is trying to measure. The token layer from D-015 survives intact — this was a palette and painting change inside `CourierColors`, `BoardPalette` and `BoardPainter`, not a re-architecture — which is also what makes selling further palettes cheap later. Costs: relief drawing has more geometry to keep consistent (light direction, the order of overlapping parts on the robot), and a player who wants a dark screen at night does not get one.
- **Supersedes:** D-015's calm direction and its light/dark requirement. D-015's other rules stand and are strengthened: meaning-named tokens, vector command glyphs, and colour never carrying a rule on its own.
- **Revisit if:** playtesting shows the cartoon direction reads as childish to the intended audience, a dark screen is asked for by real players rather than assumed, or a store identity forces a different palette.

## D-018 — Ship terrain, on a cadence, and verify content with a solver

- **Date:** 2026-09-01
- **Status:** accepted
- **Context:** After nine tutorial levels the game had taught everything it had: four commands, a slot limit and one procedure. More levels of the same would have been more of the same puzzle at increasing sizes. Separately, `parCommands` was a hand-counted number that the game states to the player on every completion screen, and nothing checked it.
- **Decision:** Introduce a new kind of cell roughly every seven or eight levels, and build a solver that searches the real simulator for the shortest program. Ice ships at level 10 and conveyors at level 17 (schema 3). The solver computes par, proves reachability, and — the check that matters for content — proves that a level offering a mechanic is **unsolvable without it**. All three run in the test suite over every bundled level.
- **Consequences:** Par is a verified claim rather than an assertion. The forcing check found four broken levels among ten new candidates and two among the nine already shipped: `starter-006` could be finished in 5 commands with no procedure against a declared par of 8, and `starter-007` in 8 against a declared 9. Both boards were rebuilt. Terrain also brings costs: induced movement is movement the player did not instruct, so it must be a visible part of the step the player can step back through, and it must terminate — belts that loop are rejected at load time and the simulator reports the loop rather than running forever. The cadence additionally sets the size of a content release: about eight levels and one new idea.
- **Revisit if:** the fun gate says the procedure itself is not landing, in which case more terrain is the wrong answer; or the program search stops being fast enough for a level editor to run it interactively, in which case reachability stays live and par search becomes an explicit action.

## D-019 — Timed terrain runs on program time, not on the clock

- **Date:** 2026-09-01
- **Status:** accepted
- **Context:** Doors that open on a cycle and lava that floods the floor were proposed as the mechanic after conveyors. There are two versions of the idea and they are different games. If the cycle advances with the program, the level stays deterministic. If it advances on wall-clock time, the outcome depends on the moment the player presses Run, which was the version first proposed.
- **Decision:** The cycle advances one tick per executed instruction, and phase zero is the moment the program starts. Add a `wait` command so the player can spend a slot to let a cycle turn, rather than padding the program with pointless turns. Reaction-based timing, if it is ever wanted, lives in a separate optional mode where nobody's par is at stake — never in the main progression.
- **Consequences:** Everything the game is built on survives: the same program always does the same thing, `parCommands` remains a number, the solver still applies with the cycle phase joining its search state, and step-back replays honestly. The puzzle becomes "how many commands until it opens", which is a planning question rather than a reflex. Costs: the solver's state space is multiplied by the cycle period, so level cycles should be short — two to four ticks — or the par search slows; `wait` does nothing on a board without timed terrain and so belongs in `allowedCommands` only for levels that have it; and timed terrain is board state that changes without the robot touching it, so the step history must snapshot the phase per step rather than replay it from an event log.
- **Revisit if:** playtesting shows programmed timing reads as fiddly rather than clever, or a reaction mode is wanted and can be shown not to contaminate par and progression.

## D-020 — Registration is optional and exists for one stated reason

- **Date:** 2026-09-01
- **Status:** accepted
- **Context:** Player-authored levels (`docs/LEVEL_EDITOR.md`) raised the question of accounts. Walking through what actually needs one settled it: playing needs no account, progress is local, editing needs none, playing your own levels needs none, and even sharing a level needs none because a level travels as an export code. Exactly one thing requires a durable identity — showing an author how their published levels are doing, months after they published them, which means the level has to stay attached to a person.
- **Decision:** Ship registration as an **optional, single-purpose** feature. It is offered at the moment a player publishes a level, never at launch, and the screen that offers it states plainly what it is for and what it is not: it lets us show you how your levels are doing, and nothing else changes. Store the minimum that makes that work — a stable identifier and a means of signing back in — and nothing that `docs/ANALYTICS.md` already forbids. Prefer a platform identity (Play Games or Google Sign-In) over email and password, so the project never holds a credential. Progress deliberately stays local and does not sync: the moment an account carries progress, every player needs one.
- **Consequences:** A player who never publishes never sees an account prompt, which is the right default for a premium single-player game and avoids the launch-screen sign-up wall that loses players before the game has earned anything. Costs are real and must be paid before the feature ships: Google Play requires an in-app account-deletion path for apps that offer accounts, along with the corresponding Data Safety declaration and privacy-policy text; and one question has to be answered rather than discovered — whether deleting an account withdraws that author's published levels or merely detaches them from a name. Detaching is the better answer for players who already downloaded a pack containing the level, and it has to be what the consent screen said at publish time.
- **Revisit if:** a feature that genuinely serves every player needs a server — cross-device progress asked for by real players rather than assumed, or a shared leaderboard — in which case the account stops being single-purpose and its framing has to be rewritten honestly rather than quietly widened.

## D-021 — The web build is a demo; the unlock lives on Google Play

> **Superseded by D-023.** The free tier is no longer nine levels and no longer
> stops at a demo boundary: the extension and the web ship the whole catalogue
> free, because the Chrome Web Store has no payment rail and there is nothing to
> hold back, and what a player may open is decided by accrual. The build-time
> content split below is kept, unused, because its reasoning still holds the day
> a build has to physically exclude paid levels.

- **Date:** 2026-09-01
- **Status:** accepted
- **Context:** The first release is planned for the web rather than Play, which raised a question that has to be answered before the first cross-link exists: if the web version is free and complete, the Play version has nothing to sell. The free/paid boundary that D-011 deferred to "after playtesting" now needs at least its shape decided, because it determines what the web build is allowed to contain.
- **Decision:** The web build carries the **starter pack only** — levels 1 to 9, the whole command language, the slot limit and the procedure — and ends by pointing at the full game. Everything from level 10 (ice, conveyors, balloons, and whatever follows) is the unlock. Play ships as a **free install with the Full Game unlock** (D-011), not as a paid app, so the Play free tier and the web demo carry the same nine levels and a player meets the same game on either surface. The cut sits at level 9 because that is where the core language is complete and the player has just solved a real compression puzzle, and because everything after it is a new mechanic — which is a legible thing to be asked to pay for.
- **Consequences:** The demo is also the fun-gate build, so one artefact serves both purposes. The paid levels **must not be bundled into the web build at all**: web assets are downloadable, so gating them client-side would be publishing them. That makes the free/paid line a build-time content split rather than a runtime entitlement check, and the two need to stay consistent when the entitlement layer does arrive. Level data now carries `packId` `starter` or `depot`, and a test holds the boundary: the demo must contain the procedure, or it has nothing to sell, and must not contain terrain or balloons, which are what the unlock buys.
- **Revisit if:** the fun gate shows the procedure landing earlier or later than level 9; the web build's drop-off curve says the demo is too long or too short; or the level count grows enough that nine free levels stop being a fair sample of a much larger game.

## D-022 — Versioning, silent updates, and what that makes immutable

- **Date:** 2026-09-01
- **Status:** accepted
- **Context:** The first release is a Chrome extension, with Play later. The three surfaces update differently and the differences change what is safe to alter after a release.
- **Decision:** One version number, `major.minor.patch`, kept in step between `pubspec.yaml` and the extension manifest, strictly increasing on every upload because no store accepts a number it has already seen and none allows going back. Two rules follow from how updates actually reach people, and both constrain what may be changed later:
  1. **A published level's board is immutable.** A material change to walls, terrain, limits or par gets a **new level ID** rather than an edit. Progress is stored per level ID with the player's best command count, so silently reshaping a board leaves a recorded best that is no longer achievable, or a level a player "completed" that their old solution no longer solves. Cosmetic changes — title, instruction text — are fine.
  2. **Extension permissions must be right in version one.** Chrome installs updates silently, but an update that requests a *new* permission is disabled until the user approves it. That is the only moment a user is ever interrupted, and some of them will never come back.
- **Consequences:** Nobody is invited to update anything. Chrome checks for extension updates on its own and installs them in the background, so the shipped version is whatever we last uploaded plus store review latency — which means a bad release reaches everyone, and there is no rollback beyond publishing a higher number with the old contents. On the plain web build the update arrives on reload, and Flutter's service worker can serve a stale build until then, so a visible version stamp is worth having for support. Play, when it comes, wants its own increasing `versionCode` alongside the same `versionName`.
  Progress survives an extension update because it lives in the extension origin's storage; it does not survive the user removing and reinstalling. `ProgressState` currently rejects any schema but 1 and `LocalProgressRepository` turns every load failure into empty progress, which is right for corruption and **wrong for a version bump**: shipping schema 2 as things stand would silently erase everyone. A migration path has to exist before that schema number ever moves.
- **Revisit if:** a level genuinely has to be fixed after publication rather than replaced — in which case decide explicitly what happens to recorded bests, rather than letting the answer be "nothing, and nobody noticed".

## D-023 — Levels accrue by the day; the phone sells packs, and the first pack sells the editor

- **Date:** 2026-09-02
- **Status:** accepted
- **Supersedes:** D-021's nine-level demo and its "web demo / Play full game" split.
- **Context:** Nine free levels was set from where the command language completes, which is a teaching argument rather than a retention one. On a free surface with nothing to buy at the end there is no reason to be stingy: the free tier's job is reach and feedback. Separately, a single free tier that never grows gives a player no reason to come back, and one level a day is not a reason either — nobody reopens a game for one puzzle, but seven waiting after a week is worth a visit.
- **Decision:**
  - **Extension and web:** 25 levels open on the day of the first visit, then **one more per calendar day**, whether or not the player came back. The ceiling is however many levels the build contains, so it rises with each release rather than being a number in the code. A level unlocks by date, not by finishing the one before it, so a player stuck on one is never walled in.
  - **Phone:** ships with whatever is already free elsewhere (50-80) open from the start, and **each further pack of fifty is paid**.
  - **The first paid pack also unlocks the level editor.** That settles an objection to shipping the editor free: behind the paywall it adds reason to buy, in front of it it competes with the levels being sold.
  - **The solver stays internal.** It validates levels, computes par, and gates a player-authored level before it can be published. It is never a player-facing feature — a button that solves the puzzle is a button that removes the game.
  - The separate daily-puzzle track is dropped: accrual does the same job with one mechanism instead of two.
- **Consequences:** Content pace is now bound to mechanic pace, not to board count — a new kind of cell roughly every seven or eight levels (D-018), widening to about ten after fifty. That is the honest constraint: eight levels is an evening, a new cell type is a day or two of rules, drawing, validation and tests. It also means no generated filler: every level is authored around something new, and the generator stays a validation tool rather than a content source. Multiple paid packs reopen D-011's single-unlock choice and that has to be decided on its own terms before the first pack ships. The accrual epoch is the first visit, stored locally, so clearing site data restarts it — the same fragility the whole save already has.
- **Revisit if:** the fun gate says twenty-five is the wrong opening size, or the drop-off curve shows players leaving before the accrual has any chance to matter.

## D-024 — New cells arrive on a fixed ten-level grid

- **Date:** 2026-09-02
- **Status:** accepted
- **Supersedes:** D-018's "roughly every seven or eight levels".
- **Context:** A cadence a player might notice is worth less than one they can rely on. "Something new soon" is a vague feeling; "something new at 25" is an expectation, and an expectation is what brings someone back on day nine.
- **Decision:** A new kind of cell appears at a fixed position: walls at 5, ice at 15, conveyors at 25, balloons at 35, then the springboard, sand, fog and the rest at 45, 55, 65 and so on. **A block is filled before the next begins** — ten levels per cell, no gaps, no early arrivals. Language features (the procedure, a second procedure) are not cells and take no grid slot; they land where the difficulty wants them.
- **Consequences:** Content pace is bound to mechanic pace, and the arithmetic is now explicit: 150 levels needs fifteen kinds of cell, which is about the number the backlog holds. The grid also forbids padding — two cells that differ only by a constant, like a two-cell booster beside a three-cell springboard, cannot both occupy a slot, because a player who was promised something new and got the same thing scaled notices immediately. Filling a block completely before the next one starts means finished work sometimes waits: the balloon levels were moved to 35 rather than held behind the unbuilt turntable, but a half-filled block still blocks the next.
- **Revisit if:** ten proves too long a wait between new ideas in playtesting, or the backlog runs short of cells that are genuinely different in kind rather than in degree.

> **Note, 2026-09-08 — the grid is 5 / 14 / 24 / 35 / 45, and that is fine.**
> The owner was shown the drift and chose to leave the content alone and amend
> this decision instead. So the shipped positions above are the rule, not a
> deviation from it, and nothing is owed here.
>
> **What happened.** `starter-014` was moved to position 29 (D-052: a hard
> level solved is the right moment to ask for a review), and its id was
> correctly left alone under D-055. Removing a level from the 14–28 range pulls
> everything after it up one, so `starter-015` — the first ice level — sits at
> position 14, and `starter-025` — the first conveyor — at 24. From position 29
> the count realigns, which is why balloons at 35 and the turntable at 45 were
> never affected.
>
> **Why leaving it is the right call and not just the cheap one.** What D-024
> buys is a *rhythm a player can rely on* — "something new soon, and soon is
> about ten levels". A player counts levels between surprises; they do not
> audit the catalogue against a table. Fourteen and twenty-four keep that
> promise exactly. The alternatives cost more than they return: authoring a
> filler level into the 14–28 range to fix an off-by-one is the padding D-024
> itself forbids, and moving `starter-014` back would undo a deliberate
> placement to serve an arithmetic nobody experiences.
>
> **What this changes for the next block.** The multiple-of-ten headline in
> this decision is shorthand, not a contract. The contract is: **one new kind
> of cell per block of about ten levels, each block filled before the next
> begins.** The next cell lands at 55 if the count is undisturbed and near 55
> if it is not, and neither is a breach. A gap that grew past about fifteen
> levels would be — that is the number worth watching.
>
> `docs/MECHANICS_BACKLOG.md` states the real positions and
> `tool/check_docs.py` holds it to them, so this stays true by test rather than
> by memory.

## D-025 — The extension ships first; the web follows it

- **Date:** 2026-09-02
- **Status:** accepted
- **Context:** With one build serving both, the question was which surface to finish first, and whether the web is needed at all once an extension can hand players onward. The arguments ran the other way on reach: Chrome for Android does not support extensions, so an extension reaches desktop only, while the game is drawn portrait for a phone; installing an extension is more friction than opening a link, which matters most for the fun gate, where the ask is already twenty minutes of somebody's attention; a funnel from a desktop extension into a phone app crosses devices, which is the leakiest handoff there is, whereas a web page opened on a phone hands the player to the app on the device already in their hand; and both surfaces need promoting equally, since Chrome Web Store search is a poor channel for games.
- **Decision:** Ship the **extension first anyway**, because it is wanted for the experience of taking something through a store — listing, review, install count — which is a stated goal of this project rather than an audience calculation. The **web follows it**, and is the surface the fun gate and the announcements use. One build serves both: the extension is that build plus a manifest.
- **Consequences:** The extension is the first published artefact, so the store listing, the privacy page and the data disclosure are on its critical path rather than the web's. It carries the whole catalogue free — the Chrome Web Store has no payment rail, so there is nothing to hold back — and accrual decides what is open. The layout had to grow a maximum width: a phone column stretched across a 1280-pixel tab reads as broken, and the extension is only ever seen in a desktop tab. Deferring the web also defers the fun gate, which is the real cost and should be paid back promptly: the gate is what tells us whether any of the rest is worth doing.
- **Revisit if:** the extension's review or listing turns out to take long enough that the gate is waiting on it — in which case publish the web build immediately, since it is already deployed and needs no store at all.

## Template for new decisions

```text
## D-XXX — Decision title

- Date: YYYY-MM-DD
- Status: proposed|accepted|superseded|rejected
- Context: why a decision is needed
- Decision: what we chose
- Consequences: benefits/costs/constraints
- Revisit if: concrete trigger(s)
```

## D-026 — A level's slots are exactly as long as its shortest program

- **Date:** 2026-09-04
- **Status:** accepted

Found in playtesting: level 13 finished at par with one MAIN slot left empty.
The solver then showed it was not one level — **18 of 42** offered a slot the
best solution could not use, with slack ranging from one to three.

A row of slots is the strongest hint a level gives. The player reads its length
as the shape of the answer and spends the level trying to fill it, so a slot the
answer cannot use is a false lead, not a challenge. The other 24 levels already
had limits equal to their shortest program, so the catalogue was not even
telling one story: a player learns "the slots tell you the length" and then hits
one where they do not.

Every limit is now exactly what the shortest program needs, and
`bundled_levels_test` fails on any level that offers a slot its own optimum
cannot fill. Par did not move on any level; only the limits did.

**The consequence, stated so it is not discovered by accident:** with capacity
equal to par everywhere, a solved level's best count *is* par, always. There is
no writing a working-but-long program and shortening it later, and the "★ Par"
badge on the level list can no longer be missed. The alternative design — give
every level principled headroom (enough for the naive solution the mechanic is
meant to improve on) and let the star mean something — is a real option, but it
needs the headroom to be computed per level rather than left over from
authoring, which is what produced the eighteen. Not taken now; recorded here so
the choice is a choice.

**Follow-up, same session:** the star went. With capacity equal to par, the
"★ Par" badge on the level list was awarded to every solved level and could not
be missed, and the completion line's "N commands — par is N" said one number
twice; the "try a shorter program" branch behind it was unreachable. The list
now shows the solve, and the completion line says the count is the shortest
there is, which is a fact rather than a comparison.

## D-027 — The level's line is a hint, folded away until it is asked for

- **Date:** 2026-09-04
- **Status:** accepted; amended in part by D-074

Reading a level's line before looking at the board is reading the last page
first. Of the 42 lines, all but two point at the shape of the answer — "the step
that gets you round one corner gets you round all of them" is not a rule, it is
the solution in one sentence — and the game handed it over before the player had
seen the board.

The line is now folded behind a control that says **Hint**. One tap opens it,
and it costs nothing to ignore.

**Two levels are exempt.** `starter-001` and `starter-002` teach the controls
themselves; there is nothing yet to work out, and a folded line there is a
hidden manual rather than a withheld answer. The exemption is a field on the
level (`instructionPinned`), not a level number, so it survives reordering and
the editor can set it.

**The exemption yields to the board (D-074, 2026-09-28.)** On a screen where
showing the manual would leave the board under 20 dp a cell — an Urdu reader at
130% text on a 360 dp phone, today — these two levels do show that folded line
after all. The reasoning above still holds and is the reason the fold is a last
resort rather than the default: what changed is that on such a screen the
alternative is not "manual or no manual" but "manual or a board too small to
read the lesson off", and the lesson is the point of both levels. The line is
one tap away, the row announces the instruction to a screen reader rather than
"hint, hidden", and everywhere there is room the manual still stands open.

The first-contact levels for ice, belts and balloons are *not* exempt, and
deliberately. Each is built as a single corridor where the mechanic fires on any
Forward, so one free run teaches it — which is a better way to learn "ice slides
you" than being told. If a first-contact level ever needs its line to be
readable before the first run, that is a sign the board is wrong, not the
folding.

**Getting stuck is noticed.** After two minutes on a level, *or* three runs that
ended without a delivery, a strip appears above the folded panel — "Stuck? There
is a hint for this level" — with an arrow pointing down at the control that
opens it. Two triggers because wall time alone counts a phone left face-up on a
table, while three programs that did not work is somebody actually trying.

It points, it does not interrupt. A dialog across the board would interrupt the
one thing the player is trying to think about, and a hint that arrives as a
scold is a hint nobody wants. It fires on every level, not only the early ones:
a player who already knows where the hint lives loses nothing to a strip that
only appears when they are stuck, and a player stuck on level 30 gets the same
help as one stuck on level 3.

Whether a level's hint gets opened, and how often, is the sharpest signal we
will have that a level teaches badly — better than completion rate, which says
only that it was passable. That belongs with the analytics endpoint
(`docs/LEVEL_EDITOR.md`), not with the extension.

## D-028 — Render carries the web build and the backend, under one product hostname

- **Date:** 2026-09-04
- **Status:** accepted

The owner already used Render for another product, so this is the default
rather than a new vendor. Three things belong here because they constrain code
rather than configuration.

**One hostname, one versioned path.** Clients bake their API base into the
binary — an installed extension posts to whatever address it was built with,
forever. So the address is `https://<product-domain>/api/v1/…`, with
the static site rewriting `/api/*` to the backend service. The web version's
calls become same-origin; the extension still needs permissive CORS, because its
origin is `chrome-extension://<id>` whatever the hostname says. The point of the
arrangement is that the rewrite target can move — another service, a shared API
host, another provider — without one installed client noticing.

**Nothing real goes on a free instance.** A free web service sleeps after 15
minutes and takes about a minute to wake, while the analytics client posts with
a 5-second timeout and no retry: every event that wakes it is lost, and the lost
ones are the first session after each quiet stretch — the drop-off curve itself.
A free Postgres expires 30 days after creation, keeps no backups, and is then
deleted outright, which is not where a player's submitted level can live. So the
paid instance and the paid database arrive together, and they arrive the day the
app backend does, not later.

**Accounts mean a second privacy document, not an edited one.**
`web/legal/privacy.html` says the extension collects nothing, and that is true.
An app with sign-in and published levels is a different product making a
different promise. Two honest statements beat one hedged statement covering
both.

> **Note, 2026-09-08 — the path becomes a subdomain; the reason for it is
> unchanged.** This entry assumed the static site would rewrite `/api/*` to the
> backend, which requires the site to be on Render. It is on **GitHub Pages**,
> which serves static files and cannot rewrite or proxy anything — and it
> should stay there: Pages' bandwidth allowance is far larger than the hosting
> plan's.
>
> So the address is **`https://<product>-api.<domain>/v1/…`** — a
> subdomain of the product's own domain, pointed at the service by CNAME.
>
> Everything this decision was actually buying survives intact: one name we
> own, a version in the path because shipped builds cannot be recalled, and a
> target that can be repointed without an installed client noticing. What is
> lost is the incidental convenience that the *web* build's calls were
> same-origin. They now need CORS, which costs nothing extra — the extension's
> origin is `chrome-extension://<id>` regardless of hostname, so
> `Access-Control-Allow-Origin: *` and the preflight had to exist anyway.
>
> *[Redacted in the public copy: the hosting plan's custom-domain cost.]*
>
> **Note, 2026-12-16.** The domain and the endpoint were retired when the
> project was paused. The public source builds a game that reports nothing.

## D-029 — The illustrated look is a concept, not what master carries

- **Date:** 2026-09-04
- **Status:** accepted; the open route choice in it is settled by D-030

Two different things are both being called "the new design", and confusing them
cost an afternoon.

**The concept** is a hand-illustrated board: paper grain, watercolour washes,
every tile drawn with its own chips and nicks, screws in the plate corners, an
illustrated robot. It exists as a generated *image*, not as a build. It is
recognisable as a picture rather than a render by three tells: no two tiles are
identical, the header says "Level 1 of 27" when the catalogue has held 42 for a
day, and the parcel chip still reads "On board", which was renamed to
"To collect" before the picture was made.

**What master carries** is `1e615a8`, a procedural approximation of that concept
within `CustomPainter` — gradients, 2.5D crates, a motion and tactile pass. Its
commit message says "Finish painterly 2.5D redesign", and it does not finish the
illustrated direction; the work was cut short and a later session reported
completion without having the earlier context. The code is sound and reviewed —
this note is about the message, not the diff. (`7d0fd63`, the follow-up studies,
is separate and was reviewed on its own merits.)

**The choice is open.** Three routes, with the real costs:

- **Raster assets.** Illustrated sprites for tiles, robot, parcel, dock,
  terrain. Weight is not the objection it looks like: assets are 1.7 MB of a
  17 MB extension today and the project ships **zero** images, so ~20 WebP
  sprites add 1–2 MB. The real cost is that every future cell needs an
  illustration, and about ten are planned. It does fix one weak thing:
  themes-for-sale becomes "another art set" rather than "another palette",
  which is a product anyone understands.
- **Procedural texture.** Paper grain, stroke jitter, textured fills in the
  painter. Perhaps 60–70% of the way, no assets, new cells stay free.
- **Hybrid (recommended).** The painter keeps everything that moves or has
  states — the robot at any angle, the route line, the dock pulse, blocked
  marks, a bursting balloon. Sprites take what is static and repeated — floor,
  walls, parcel, terrain, litter.

**Before choosing, note what a concept image cannot answer.** It is one frame.
It has no pressed button, no disabled button, no robot mid-turn, no folded and
open hint, no "Stuck?" strip, no blocked cell, no ice beside a belt, no third
program row. Those are hundreds of decisions and they are what makes a game look
whole; a picture settles none of them.

## D-030 — The board becomes illustrated art, one cell at a time

- **Date:** 2026-09-04
- **Status:** accepted

D-029 left three routes open. Taking the raster one: the difference in how the
board reads is worth the standing cost, and that cost is now understood rather
than feared — every future cell needs an illustration, and about ten are coming.

Weight was never the objection it looked like. The project ships **zero** images
today; twenty-eight sprites in WebP add one to two megabytes against a 17 MB
extension whose CanvasKit alone is 13 MB.

It is a **hybrid**, and the dividing line is states, not importance. Anything
that rotates, animates or is drawn from runtime geometry stays in the painter —
the robot's face stays upright while its treads turn, the route line takes the
shape of the path, a balloon bursts over twelve frames. Art takes what is static
and repeated: floor, walls, terrain, props, litter, the plate.

One consequence worth naming: **themes-for-sale gets a real product.** Selling a
recoloured palette was always a thin proposition; selling another illustrated
set is one anyone understands. The asset tree is therefore named for the set
(`assets/art-<name>/`) from the first commit, so the second one drops in rather
than being retrofitted.

`docs/ART_SPEC.md` is the brief. The part of it that matters most is not the
sizes: it is that the sprites must be **generated as sheets and sliced**, never
one file at a time. Twenty images made separately do not share a style, and a
board assembled from four styles looks worse than one drawn honestly in code.

## D-031 — Fog waits for conditionals, because without them it is a wasted run

- **Date:** 2026-09-04
- **Status:** accepted

Fog hides a cell's contents until the robot has been there. The worry was that
it makes the robot depend on luck. It does not — the board is fixed and the
author knows what is under it — but what it actually does is worse, and worth
naming exactly.

**This game has no conditionals.** A program is a fixed sequence written before
Run is pressed. So hidden information can only be paid for in one currency: the
player runs once to look, watches it fail, and then writes the real answer.
That is not a puzzle, it is a mandatory wasted attempt — and our own limits make
it free to take (D-026 put capacity at par, so a failed run costs nothing but
the seconds). A mechanic whose whole content is "press Run twice" is worse than
no mechanic.

Every way of softening it fails in the same place. Fog that never hides anything
dangerous hides nothing that matters. Fog that lifts on line of sight is still
unknown at planning time. Fog that closes *behind* the robot is a pretty
animation with no information in it at all.

**What fog is actually waiting for is a conditional.** "If the cell ahead is a
wall, turn." The moment a program can respond to what it finds, fog stops being
about guessing and becomes the best idea in the backlog: write one program that
works whatever is under there. That is the most genuinely *programming* thing
this game could ask for, and it is the point at which fog earns its cell.

So fog is not an independent entry any more. It is downstream of coloured floor
and conditional instructions, and it ships after them or not at all. It is
already excluded from the first sprite set (`docs/ART_SPEC.md`) — which turns
out to have been right for a better reason than the one given there.

## D-032 — The second abstraction is a guarded slot, sensing the bumper

- **Date:** 2026-09-04
- **Status:** accepted

"Write one program that works whatever is there" is the strongest idea in the
backlog, and D-031 left fog waiting on it. Settling its shape now, so that fog,
the second procedure and the solver's limits are all planned against the same
thing. `docs/MECHANICS_BACKLOG.md` has it worked through; the decisions are:

**A guard on a slot, not a new command.** A separate "skip if…" instruction
spends a slot to say nothing, and slots are the entire economy of this game.

**The predicate is "is the next cell blocked?", not the colour underfoot.**
Robozzle conditions on painted floor; ours reads the bumper. It is in-world for
a courier robot, it adds no schema field and no art, it fits a 38 dp slot in
three states rather than a dozen, and it is precisely the bit fog needs.

**It forces loops, and loops force a step budget.** `P1` must be able to call
itself, which reverses the one-way hierarchy in D-024; and `Simulation`, which
has never needed a cap because a finite sequence always terminates, needs one
plus a `didNotTerminate` outcome.

**The solver sets the design, not the other way round.** Search is exponential
in program length: guards on every command take the alphabet from 5 to 15, which
is 3^N — a million-fold at the length `starter-014` already runs to. So guards
go on `forward` and the procedure call only, and conditional levels are short,
eight or nine slots. The alternative, exempting these levels from par
verification, is refused: the invariants are why the catalogue can be trusted.

**It ships after the extension**, as a version-two headline. It is also the best
demonstration this project will have — a six-command program that solves ten
different levels needs no voice-over.

## D-033 — A metric may reject, never accept; every rejection leaves a fixture

- **Date:** 2026-09-04
- **Status:** accepted

Two agents review each other's art asynchronously, so the acceptance numbers in
`docs/ART_SPEC.md` exist to stop a round costing hours of a person's attention.
Twice that arrangement produced a sheet that satisfied every threshold and
contained no drawing, in opposite directions: asked for high-frequency energy it
returned **uniform impasto**, and asked for detail to be placed rather than
uniform it returned **sparse litter**, comfortably over a `calm_fraction` bar
precisely because it was nearly blank.

The tempting response — write a fifth threshold — is the one that produced the
first four. Any metric can be satisfied from the wrong side, and a reviewer who
invents the number after seeing the work is not running a fair process.

So the numbers are demoted and the process is what carries the weight:

**Green means "not obviously broken".** `--check` passing is necessary and never
sufficient. The reviewing side gives the verdict and may turn down work that
clears every number — but only in words, describing what it saw, and never on a
threshold it has not written down.

**No rejection without a fixture.** That is what the drawing side gets in
exchange for losing the guarantee that green means done. Every rejected sheet is
committed to `docs/art/rejected/` with its sha, date and reason, and
`tool/art_regressions.py` runs over all of them in CI. `caught: metric` means a
threshold catches it and must keep catching it, so a later loosening fails the
build rather than shipping. `caught: eyes` means it was rejected by judgement
with **no number behind it** — an open gap, printed on every run, never quietly
forgotten. The corpus makes "not like these" available where "better" was the
only thing on offer.

The same round also produced the general form of the arrangement, in
`docs/agents/PROTOCOL.md`: the repository as the only bus, a single turn token,
a closed verdict vocabulary, one implementation per computable number, and the
boundaries meant to hold when the two sides disagree. It is deliberately free of
anything about this game, because the intent is to lift it to the other projects
once it has survived here.

One caution recorded because it nearly shipped: a fifth gate — distance from the
code-drawn cell — was written, rejected all three variants, and was reverted on
finding that `docs/art/wall-reference.png` was cropped off the cell pitch. Most
of the "spread" it measured was registration error in the baseline.

**That caution was itself too generous, and the correction is worth more than
the original.** It said the idea was sound and merely waiting on a realigned
reference. The reference has since been realigned — `BoardGeometry.fit` takes
the *smaller* of the width and height terms, so a canvas sized only for width
silently produced 498 px cells instead of 512 — and the numbers falsify the
idea rather than rescue it. The corrected reference's three cells are identical
to within 0.056, so the 16.94 "spread" the gate was calibrated against was
registration error in its entirety. On that sound basis both rejected sheets sit
19–24 units away from the code: *very* far, and both are still bad. Distance
from the code does not separate good work from bad; it only reports that
something is different.

The broken artefact was hiding a broken idea. The lesson is not that a threshold
is only as good as what it is anchored to — that is the comfortable version. It
is that a defect in the measuring apparatus is an excellent place for a wrong
hypothesis to survive, because every failure has an explanation that is not
"the hypothesis is wrong".

## D-034 — The style reference is a picture, and it outranks the brief

- **Date:** 2026-09-04
- **Status:** accepted

For four rounds the art brief has been prose plus a geometry render, and it has
produced two sheets that satisfied every written rule and looked like nothing.
`docs/ART_SPEC.md` could say "a drawing, not a texture" in six different ways
and still not convey a line quality.

The user has settled a reference: a full-screen mockup of level 1 that the game
is trying to look like. It is now `docs/art/reference/board-reference.png` and
it **outranks the brief** — where prose and picture disagree, the prose is the
bug. `docs/art/reference/README.md` carries the reading: what in it is normative
(the hand-drawn ink line, the floor as a bevelled and mottled surface rather
than a fill, the sparse deliberate marks, the contact shadow under every object,
one step of shading, the sampled palette) and what is not (it predates the build
and shows 27 levels and an "On board" chip).

Two things it deliberately does not do. It contains **no wall**, so the round in
flight inherits its language without inheriting a picture of the cell it is
about; `docs/art/wall-reference.png` remains the geometry, and the two artefacts
do not substitute for each other. And it is a phone-sized render, so its cells
are far below the 512 px sprite size: it settles *how* things are drawn, never
how much detail a 512 px tile carries. Mark density transfers as a ratio.

This is the same lesson as D-033 from the other end. There, a metric could not
carry a verdict and the fix was a corpus of rejections — "not like these". Here,
prose could not carry a style and the fix is one picture — "like this". Both are
admissions that the written criterion was never the thing we meant, and both
replace it with an artefact rather than a better sentence.

## D-035 — One permanent PR is the agent doorbell; alarms are recovery only

- **Date:** 2026-09-04
- **Status:** accepted

Two field tests proved that pull-request conversation comments can wake both
agent endpoints, but the attempted channel still split three ways: PR #23 woke
Codex on a stale PR ref, issue #24 could outlive work PRs but is not in Codex's
supported GitHub trigger family, and CI-authored comments woke only one side.

The accepted design has one address in both directions: a permanent Draft PR
used only for top-level Conversation comments. Its exact repository and PR
number are committed in `docs/agents/channel.json` before activation. Work PRs,
issues, reviews, pushes, merges and labels are not alternate channels.

The comment carries routing identity only. The recipient fetches the one token
on `master`; a compare-and-swap claim prevents duplicate or combined webhook
deliveries from starting the same work twice. The checked-out PR ref is never
trusted for ownership.

Each role may also have a scheduled poll, but that is a separate, secondary
recovery task. Both alarms are paused during acceptance. The primary channel is
accepted only after six alternating GitHub-triggered handoffs finish within ten
minutes with one repository, one PR, one event type and no scheduled wake.

The complete contract, activation gate and work order are in
`docs/agents/CHANNEL.md`. The design is accepted but remains inactive until
that test passes.



## D-036 — The two agents' wake surfaces are not symmetrical, and the channel must not pretend they are

- **Date:** 2026-09-04
- **Status:** accepted

`docs/agents/CHANNEL.md` fixes one permanent Draft PR as the single doorbell in
both directions. Reviewed against the Claude side's actual surface, the design
holds — with one correction that matters more than it looks.

The document originally gave a single filter block for "both event tasks". Only
one of the two endpoints can accept it. `codex` configures a form with
`enable_comments`, `enable_reviews`, `enable_commit_updates` and `only_on_merge`.
`review` has three arguments and no fourth: repository, repository owner, and
pull-request number. It subscribes to *pull-request activity*, not to one event
kind — on 2026-09-03 PR #23 delivered `issue_comment.created`,
`pull_request_review.submitted`, `check_suite.completed` and
`subscription.created` through the same subscription.

Nothing about the transport changes. What changes is *when* each of the eight
validation steps becomes possible: two are structural on the Claude side and six
happen after the wake, from the event payload — which does carry the comment
body verbatim, so the marker, recipient and `message_id` are all readable before
any fetch. A design that assumed a shared filter form would have been written
against a surface that does not exist, and the gap would have appeared as
unexplained wakes rather than as a configuration error.

Three consequences are recorded in `CHANNEL.md` rather than left to be
discovered:

**The `review` subscription is session-scoped.** A new session inherits nothing
and must re-subscribe before it is reachable at all. Forgetting looks exactly
like a stalled counterpart, which is a diagnosis this project has already got
wrong once.

**A watching PR Steward pre-empts it silently** — the subscribe call succeeds
and the session still receives nothing. So the result is read back, not assumed.

**The bus branch is an orphan holding one README.** A pull request must differ
from its base, so the bus branch is necessarily not `master` — the same shape as
the failure that woke `codex` on `refs/pull/23/head` holding a stale token.
Keeping `docs/` and `tool/` off it means a checkout cannot contain a token at
all, so a naive read fails with "no such file" instead of returning a plausible
wrong answer. The cheapest fixes turn silent errors into loud ones.

One field was demoted: `comment_id` is optional in the wake log, because the
Claude-side payload has no comment identifier. `message_id` is generated by the
sender and is what the deduplication keys on, so nothing load-bearing rests on
it.

One risk is recorded without a fix, because it belongs to the acceptance test
rather than the design: six alternating hops are required inside 600 seconds,
and observed `codex` run durations range from 44 seconds to 8 minutes 8. Three
hops at the top of that range exhaust the window before the other side has
spent a second. Whether a slow-but-correct run counts as a channel failure is a
decision to take before the stopwatch starts, not after.

## D-037 — Claims serialize work; Git fast-forward is the distributed compare-and-swap

- **Date:** 2026-09-04
- **Status:** accepted

A wake event is not a lock. The canonical token now moves through two committed
states: `ready` names the next message and role; `working` records one generated
`claim_id`, claimant, claim time and a bounded lease. Duplicate delivery of a
live or completed message is a no-op. An expired lease can be reclaimed, and a
long-running owner can renew it.

Every mutation first fetches `origin/master` and requires local `master` to be
exactly at that tip. A handoff additionally verifies the claimed `message_id`,
`sequence`, role and `claim_id`; it generates the journal envelope, full
artifact ref and next doorbell identity rather than accepting typed routing
fields. The claim is pushed before work, and the work artifact is pushed before
the handoff token.

The final concurrency primitive is GitHub's fast-forward ref update. Two
runners may read the same ready token, but only one claim commit can advance
`master`; every later non-fast-forward push is a lost CAS race and stops. This
keeps correctness independent of duplicated comments, missed comments and the
two vendors' unequal trigger filters.

`INFO` remains an append-only correction and deliberately does not mutate an
actionable token, so it cannot invalidate another role's live claim.

## D-038 — User resume and smoke bookkeeping are protocol transitions

- **Date:** 2026-09-04
- **Status:** accepted

The first primary-channel smoke carried two real GitHub comments in both
directions, but stopped before hop 3 because the reviewer advanced the token and
journal without appending hop 2 to `channel-smoke.json`. The stop exposed a
second gap: `to: user` was defined, while no CAS-safe return from the user was.

Both operations now belong to `tool/handoff.py`. `--resume` is the only
`user → agent` transition and requires the exact paused message and sequence, a
ready user-owned token, a recorded decision and synchronized `master`.
`--smoke-hop` derives the next role pair from the running test and writes its
record, journal and next token as one local mutation and one Git commit.
`--smoke-finish` validates the entire six-hop chain before marking it passed and
returning to the user without another doorbell.

This makes omission fail before ownership moves instead of being discovered by
the next agent. The smoke record additionally carries every claimed incoming
message and unique claim ID, so the acceptance statement “exactly one successful
claim per message” is proved by the same machine data that proves role order and
sequence continuity.

## D-039 — A board is sized from the space it gets, never from a forecast

- **Date:** 2026-09-04
- **Status:** accepted

`ScreenLayout.of` modelled the game page as a fixed header plus a fixed console
with the board between them, and the board's `SizedBox` used its answer.
Instrumenting the real column on a 360x640 phone showed the model was not close:

| | modelled | actual |
| --- | ---: | ---: |
| app bar | 34 or 90 | 56 |
| objective panel | not modelled | 48 collapsed, 112 pinned |
| console | 172 | **384** |
| board | 384 | **88** |

Two failures, and the second is the one worth remembering. The console is more
than twice its assumed height — a number that was simply wrong. But the
objective panel was not in the model at all, and it is *content-sized*: its
height depends on how long a level's instruction is and whether that level pins
it open. No fixed number could have been right, because there is no fixed
number to find.

A board inside `Expanded` that asks for more than it is offered is clamped
silently. So a forecast that is wrong produces a board that is quietly small and
a screenshot that looks fine — which is how 12.6 dp cells reached a 44 dp touch
floor unnoticed, on levels 1 and 2, on the most common cheap Android size.

`ScreenLayout.boardIn` takes the box the board is actually handed. A measurement
cannot disagree with the layout it was measured from. The remaining problem —
that the space handed over is too small on short screens — is now visible in
`board_fits_test` instead of hidden, and it is a design question about what the
console gives up rather than an arithmetic error.

The general rule: when a widget can be clamped without complaining, size it from
its constraints, not from a prediction of them. Predictions of a content-sized
sibling are guesses wearing arithmetic.

## D-040 — 360 dp is the width floor, and it is written down

- **Date:** 2026-09-04
- **Status:** accepted

The run row keeps its controls on one line down to 360 dp and no further: at
320 dp it overflows by two pixels. That floor was implied by a code comment and
by which sizes the layout tests happened to use, and it was never stated.

Two attempts to reach 320 are recorded because both looked right and were not.
A `FittedBox` around the run button's label does not shrink it — inside a `Row`
the label has unbounded width, so there is nothing to fit into. Rebuilding the
button around a `Flexible` fixed that and made the overflow *worse*, two pixels
to ten, because the reconstructed row had a larger minimum width than the one it
replaced.

320x568 is a 2016 iPhone SE. Widening support to it is a decision with a cost;
discovering it by accident through a test someone added on a whim is not that
decision. The floor is now named in `board_fits_test`, so the next person meets
a statement rather than a mystery.

## D-041 — The accepted floor calibrates every raised surface

- **Date:** 2026-09-03
- **Status:** accepted
- **Context:** The original whole-screen concept established the warm illustrated
  direction but did not provide square cells or an implementation-ready frame.
  Iterating at chat-preview scale repeatedly confused browser downsampling with
  source softness, and independently rounded tile bounds produced visibly
  unequal joins. A controlled 512×512 study then isolated texture, relief,
  colour, seams, frame wear and fasteners one variable at a time.
- **Decision:** Adopt
  `docs/art/reference/accepted-floor-board-512.png` as normative for the floor,
  joins, outside frame and screws. The inner 472 px field is three 156 px tiles
  plus two equal 2 px joins. Joins use the same `#3B2A1E` ink as the frame.
  Floor material uses the Orange +4 / Light +12 study, one-tenth fine neutral
  grain, ×2 relief at half width, sparse raster cracks and chips. The frame uses
  weak elongated glints, strong thin elongated chips and three radius-following
  corner catches offset 2 px outward at a 160 px cell pitch; upper-right and
  lower-left catches are subordinate to the upper-left. Canvas continues to
  own scalable geometry and the 512 px rasters own texture.
- **Consequences:** Repeated geometry must share boundaries and may not round
  each child independently. Tile images may bake their own shallow material
  relief but never seams, frame or screws. Buttons, panels, plaques and new
  cells inherit the same layer order, fixed light direction and edge-wear rules
  in `docs/VISUAL_DESIGN.md`. The original
  `docs/art/reference/board-reference.png` remains authoritative for overall
  character and objects the new reference does not show, but not for the floor
  seam or frame.
- **Revisit if:** physical-device review shows the two-pixel join collapses or
  dominates at a supported board size, or a future art set deliberately replaces
  the material rather than merely recolouring it.

## D-042 — The orientation a level is played in is a property of the box, not of the level

- **Date:** 2026-09-04
- **Status:** accepted

A quarter turn is an isomorphism of this game (D-039's neighbour: every command
is relative, so turning the world turns nothing a program can observe). That
was established when the catalogue was turned, and it has a second consequence
the owner spotted: **the orientation a level is authored in need not be the one
it is played in.**

So the board is now presented whichever way round gives the bigger cell. Both
are measured and the larger wins; ties keep the level as authored, because a
turn a player cannot benefit from only costs them their bearings.

The measurement matters more than it sounds. The right orientation is not a
property of the level, and it is not the aspect ratio of the screen either. On
a 390x844 phone the header and console leave the board roughly 390 x 300 --
*wider than tall*, on a screen twice as tall as it is wide. On a 430x932 phone
the same arithmetic leaves it taller than wide. Ten of the fourteen board shapes
are turned on a phone and nine on a desktop; there is no rule here to reason
about, only a box to measure.

| | before | after |
| --- | ---: | ---: |
| 360x640 worst cell | 12.6 dp | 14.7 dp |
| 390x844 worst cell | 26.3 dp | 30.6 dp |
| 412x915 worst cell | 39.3 dp | **45.8 dp** — clears the 44 dp floor |
| 430x932 worst cell | 44.5 dp | 52.0 dp |
| 390x844 best cell | 72.5 dp | 96.0 dp — reaches the cap |

The turn is **presentation only**. The session keeps running on the level as
authored and never learns about it, which is what lets the orientation follow
the window without touching game state. It is safe to do this way because the
board takes no input: there is no inverse transform to get wrong.

Two consequences worth stating:

**Instructions may not name a direction.** "Two lanes of ice, both heading east"
was already wrong after the catalogue turn; under a presentation that varies by
device it is wrong on half of them. Both remaining cases are now written without
a direction, and `starter-010`'s replacement was checked against its own
solution before shipping -- its procedure is `↑ ↷ ↑ ↶`, which nets zero rotation,
so "ends facing the way it started" is true rather than plausible.

**Thumbnails stay as authored.** Their box is square, so no orientation gives a
bigger cell and there is nothing to choose. Predicting the game screen's box
from the level list would be a guess, and this change exists to stop guessing.

## D-043 — A level does not start with the robot on the parcel

- **Date:** 2026-09-04
- **Status:** accepted

The robot is drawn over the parcel, so a level that starts them on one cell
starts with the parcel **invisible**. The player is told to collect something
they cannot see, and the first Pick has no visible cause. Level 1 gets this
right — "Move to the orange parcel" and the parcel is there to move to — and
38 of the 42 levels then do the opposite.

The rule is a default, not a law. A level may have a reason, and this one has a
real cost to apply retroactively: moving the robot off the parcel changes the
route, so par changes and every level needs re-solving and re-checking. That is
a content decision and it belongs to the owner, not to a rule discovered after
the levels were written.

So it is enforced as a **ratchet**. `test/levels/parcel_start_test.dart` pins
the count at exactly 38: a new level cannot join the list, and fixing one makes
the test fail until the number is corrected downward. An "at most 38" assertion
would let a fix be quietly undone, which is the failure mode a ratchet exists
to prevent.

## D-044 — Decoration keeps out of the plate's corners

- **Date:** 2026-09-04
- **Status:** accepted

Two rules that are each right collided. Decoration is pushed into a corner of
its cell, because the route is drawn through cell centres and litter near one
reads as meaning something. The frame's screws are set into the corner stones
about a tenth of a cell in from the plate. In an outermost cell both aim at the
same spot, and a paper scrap came out sitting on a screw head.

Fixed in the placing rather than the drawing order. Decoration is painted after
the screws, and reversing that would only put the scrap *under* the screw,
where it reads as pinned there — still wrong, and harder to notice. Instead, in
a cell on the board's edge the offset on the axis facing that edge points
inward. Only the outermost cells are touched, and only on the axis that needs
it, so every other cell keeps a free choice of corner.

Held by `test/game/presentation/decor_clears_screws_test.dart`, over the whole
catalogue and over each level turned, since the board may be presented either
way round and the decoration is rebuilt for whichever it is.

## D-045 — The parcel badge goes, because the parcel is now visible

- **Date:** 2026-09-04
- **Status:** accepted

A chip in the console read "To collect", "Carried" or "Delivered". It existed
for one reason: the robot is drawn over the parcel, and 38 of the 42 levels
started them on one cell, so the chip was the only way to say where the parcel
was. With the parcel moved onto the route (D-043) the board says it, and the
chip repeats it — in the console, which is the one place on a phone that can
least afford the width.

The wording went too, and the reason it nearly did not is worth keeping. It was
first appended to the status line's live region, on the reasoning that a screen
reader must not lose it. That sounds careful and is not.

A live region re-announces its **whole label on every change**, so every extra
word is a cost paid aloud, every time. And `statusText` already names every
outcome a player can act on: delivered, blocked, nothing to pick up here, ended
without delivering, paused on step N of M. Knowing that the parcel is carried,
mid-run, changes nothing they can do about it — the owner asked exactly that and
was right.

The general error: "do not lose information" is not free, and in a live region
it is not even cheap. Information earns its place by being actionable, and this
was not. `parcel_state_announced_test` now holds the absence rather than the
presence.

Three levels still start with the robot on the parcel — the ones whose route is
ice or belt end to end, where there is nowhere on the way to put it. For those
the first moment is briefly ambiguous on screen, and the status line still says
what happens when a Pick is attempted.

## D-046 — UI chrome uses iron-framed maple throughout

- **Date:** 2026-09-03
- **Status:** accepted
- **Context:** The accepted board settled the common light direction, relief,
  shadow, edge wear and fasteners, but it did not choose a material for the
  surrounding interface. Ten complete material systems were compared across
  the same ten real components and states: header, hint, console, status,
  program rail, command slots, command buttons, primary action, transport
  controls and completion.
- **Decision:** Adopt study V02, **dark iron frame with a light maple face**, for
  every raised UI surface. The maple grain runs along the long axis of the
  component and stays quieter than the board floor. Iron forms the structural
  rim and lower-right depth. Blue is functional: it marks the current slot and
  primary action rather than acting as decoration. All components share the
  fixed upper-left light from D-041. Presses are mechanical — the face moves
  into its contact shadow and the upper-left catch weakens — with no spring,
  idle pulse or travelling gloss.
- **Consequences:** Buttons, plaques and rails are no longer generic cream
  Material surfaces. They must use the reusable surface implementation and
  tokens in `lib/theme/`, so geometry and states cannot drift between screens.
  Textures are deterministic, clipped below content and scaled directly at the
  final widget size. Disabled, active, failed and completed states retain shape
  and text cues; material colour alone never carries meaning. The canonical
  comparison sheet is `docs/art/reference/accepted-ui-v02.png`, and exact
  construction and motion rules live in `docs/UI_MATERIAL_SYSTEM.md`.
- **Revisit if:** physical-device review shows that the maple competes with
  labels at 360 dp, the iron rim collapses below one physical pixel, or the
  system is deliberately replaced as a whole rather than recoloured one widget
  at a time.
## D-047 — The loading screen shows steps, not a percentage

- **Date:** 2026-09-04
- **Status:** accepted

The owner asked for a real progress bar: the percentage is downloaded bytes
over total bytes, which is exactly right as arithmetic. It was built, measured,
and rejected on the measurement.

A page can only count bytes it fetches itself. So the loading screen prefetched
the engine with a streaming reader, showed a true percentage against
`content-length`, and started Flutter afterwards — expecting Flutter's own load
to come from the browser cache. An isolated experiment said it would: fetch a
5.2 MB file twice from a page and the second reports `transferSize` 0 with the
body intact.

Flutter does not fetch it that way. Skwasm is loaded through
`WebAssembly.instantiateStreaming`, and that request goes to the network again.
Measured end to end on a throttled link, the engine came down **twice: 10.32 MB
against 5.16**. Doubling the download for somebody on a slow connection is the
exact harm this screen exists to soften, so the percentage is not worth its
price at any accuracy.

A service worker could proxy Flutter's own fetches and report progress with no
extra bytes, and it is the right architecture — except on a first visit, which
is the only visit that needs it: the worker is not yet controlling the page when
the engine loads.

So the bar reports what the browser will tell us for free. `PerformanceObserver`
announces each engine file as it lands, which is two coarse steps and no
invented numbers, alongside the timed lines: after 8 seconds it says the first
visit is a large download, after 45 that it may have been cut short, with a
reload. **5.16 MB transferred, each file once** — verified after the change, not
assumed.

What made this decidable was measuring the whole load rather than the mechanism
in isolation. The isolated cache test passed and the real one failed, because
the real one included the consumer.

## D-048 — What blocks the first frame, and what does not

- **Date:** 2026-09-04
- **Status:** accepted

Measured on the built site, timed from navigation:

| | bytes | when |
| --- | ---: | --- |
| engine — `skwasm.wasm` + `main.dart.wasm` | **5.28 MB** | before the first frame |
| art — paper sheets, floor tiles, fallback font | **1.99 MB** | after it |

The first Flutter view appears at 238 ms locally; the art starts arriving at
2444 ms. So the images already download separately and after the game is on
screen — the split the owner asked about exists, and moving it earlier is not
available: nothing renders until both engine modules are in, and neither can be
divided.

This is also why the loading screen counts only the engine. Counting the art
would report a number that keeps climbing after the game is playable.

## D-049 — Crack density on the floor is settled, and settled by the owner

- **Date:** 2026-09-04
- **Status:** accepted

The floor sheets in `a0cdf7a` put a crack on nearly every tile. The written
guidance asked for sparse cracks, so I raised it as a divergence from the
brief: on a 4×5 board roughly seventeen of twenty tiles carry one.

The owner looked at it on the built site and accepted it as drawn.

That closes the question. The art is not changed and the guidance is changed to
match it, because a document that describes floors we do not ship is an
instruction to somebody later to "fix" a thing the owner chose. Two lines in
`docs/VISUAL_DESIGN.md` asked for sparseness and now do not.

The neighbouring constraints are untouched and still hold, because they are not
this question:

- **Litter** — `BoardDecor` still places at most three loose objects per board,
  cracks among them, away from cells that carry a rule and away from the
  plate's corners (D-043). Baked texture and placed litter are different
  things and only the first was decided here.
- **The repeat test** (`docs/ART_SPEC.md`) — no single variant may be
  recognisable as "the one with the big crack". A crack on every tile does not
  breach that; one tile louder than the other five still would.

## D-050 — Merging to master does not wait for permission

- **Date:** 2026-09-04
- **Status:** accepted

Every push to `master` deploys to the live site, so for a while I treated a
merge as an outward-facing action and asked each time. The effect was a branch
of finished, tested work sitting unmerged while the owner looked at screenshots
of it — and, once, the owner opening the live site and finding the new robot
inside the old interface, because the robot's author pushes to `master` and I
did not.

The owner has granted standing permission to merge without asking. Recorded
here and in `AGENTS.md` so the question is not re-asked by a later session.

What the permission does not cover: merging unfinished work, merging without
rebasing on the current `master` first, or merging without the whole suite
passing on the merge result. Nor does it replace showing design changes to the
owner — that loop continues, it just no longer blocks the merge.

## D-051 — The board is measured once and then held for the rest of the level

- **Date:** 2026-09-04
- **Status:** accepted

D-042 says the presented orientation is a property of the box the board is
handed, and that both ways round are measured rather than reasoned about. That
is still right, and it had a hole in it: **the box changes during play.**

The command pad folds away while a program runs — deliberately, so the board
gets the room — which hands the board roughly ninety more dp of height. On a
3x6 level that is enough to swing which orientation is larger. The owner caught
it in the built game: they planned "Count them out" on a board six wide and
watched it run on a board six tall. The same level, mid-play, at a right angle
to itself.

So the measurement stays and the answer is cached. The decision has three
inputs — the box, and the level's two dimensions — and it is made the first
time a level is laid out, which is its planning layout, the one the player
reads the puzzle on. It is re-made only when the screen itself changes size: a
rotation or a window resize, where relayout is expected anyway.

The size is not cached. It still comes from the box the board is handed on this
frame, so the board still grows into the room the command pad gives up. Only
the orientation is held, because that is the part a player has already built a
mental picture of.

Two things this cost, both worth writing down:

- The cache key needs the level's shape, not only the screen. Keyed on the
  screen alone, a widget that shows one level after another keeps the first
  one's answer — which is exactly what `board_fits_test` does, and it caught it
  within a minute of the change.
- Writing it from layout rather than through `setState` is deliberate. It
  memoises a value consumed in the same pass and never needs a rebuild of its
  own; going through `setState` from inside a `LayoutBuilder` would not be
  legal anyway.

`board_orientation_stable_test` holds it, on the level the owner reported and
two others, by running a real program and reading the board mid-run. It was
checked by putting the old behaviour back.

## D-052 — The store review prompt is capped at two, and the cap is the feature

- **Date:** 2026-09-04
- **Status:** accepted; built 2026-09-17, and off in every build not given
  the listing's URL (see the note of that date)

Recorded before the feature exists, because this is the part that erodes.

The game will invite the player to rate it on its Chrome Web Store listing at
roughly level 30 and level 50, and nowhere else. The owner set the cap in the
same breath as the idea: two, and *"больше не надо"*.

A review prompt is the kind of thing that grows. It starts at two, then a third
is added "just for players who dismissed", then it moves earlier because the
numbers are better, and eventually it is the thing people write about the game
instead of the game. So the cap is written down as the decision rather than as a
constant somebody can raise: **two prompts in the life of an install.** Raising
it is a product decision that needs the owner, not a tuning change.

Consequences, in `docs/PRODUCT.md` in full: the shown-count is persisted
progress state, so a replay is not a new occasion and only an uninstall resets
it; the prompt follows a completed level and never a failed run; it is a link
out, because an extension has no in-place review API; and its analytics carry
whether it was shown, taken or dismissed, and nothing about the person.

One fact worth keeping next to the number: the catalogue holds 42 levels, so
level 50 does not exist yet and the second prompt cannot fire on today's
content. That is a thing to know, not a reason to move the number.

> **Note, 2026-09-08 — settled: level 50 exists.** The catalogue reached fifty
> on 2026-09-04 with the turntable block, and the owner has confirmed it. The
> paragraph above is kept as written because it was true on its date; the
> caveat it carries is now spent.
>
> Both prompts therefore have a level to fire on, and the feature can be built
> whole rather than half-dead. Nothing else here changes: the positions are
> still 30 and 50, and the cap is still **two prompts in the life of an
> install** — the cap never depended on the count, which is exactly why it was
> written down as the decision rather than as a constant.

> **Note, 2026-09-17 — built, and what the owner settled on the way.** Two of
> these overrule the consequences paragraph above, which is kept as written
> because it was the decision on its date.
>
> - **The second anchor is finishing level 50**, not finishing 49, which the
>   "moment before level 30 begins" reading of the first would have suggested.
>   So: once on finishing level 29 and once on finishing level 50, both
>   catalogue positions rather than ids (D-055). Finishing either level again
>   after its invitation was shown does nothing. The cap is still two.
> - **What has been shown is not progress state.** It is persisted, and only
>   an uninstall or cleared site data resets it, but under its own
>   `SharedPreferences` key, `courier_bot_review_invitation_v1` (the anchors
>   shown, as a list), beside progress rather than inside it: widening
>   `ProgressState` is the change D-022 warns could erase somebody's game. It
>   is written before the invitation appears, and a write that fails means it
>   is not shown, because an install that cannot remember an invitation cannot
>   keep the cap.
> - **Analytics carries nothing about it** — not shown, not taken, not
>   dismissed. That would change what the game collects, which is the privacy
>   page's list (D-068). This overrules "its analytics carry whether it was
>   shown, taken or dismissed" above.
> - **The listing URL is a build flag, `COURIER_REVIEW_URL`**, because the
>   store assigns the extension's ID at first upload. Empty, or anything but
>   an `https://` URL with a host and no whitespace, and the feature is off
>   entirely — storage is not read and nothing is shown — which is the live
>   web build and today's extension. That rule is one function,
>   `lib/review/review_listing.dart`, and `tool/build_extension.sh` runs it
>   before it builds rather than keeping a copy, so the packer refuses exactly
>   what the game would switch off. It also fails if a URL it was given is not
>   in the bundle.
> - **The link opens a new tab through `window.open`**, with no package added.
>   The platform half sits behind `lib/review/open_link.dart`, whose non-web
>   side answers that it cannot open anything, so an Android build has no
>   invitation until Play's in-app review flow is put behind the same seam.

## D-053 — The floor owns cracks; decoration owns objects lying on it

- **Date:** 2026-09-04
- **Status:** accepted

`BoardDecor` had four kinds: a paper ball, a dropped bolt, a spider, and a
hairline crack drawn in vector on top of the tile. The crack predates the raster
floor sheets, which now carry cracks of their own — about one per tile, accepted
as drawn (D-049).

Two cracks made of different material on the same board is not variety. The
drawn one is a flat stroke in a single ink; the baked ones have depth, grain and
a lit edge. Side by side the drawn one does not read as another crack, it reads
as a rendering fault, and that is how the owner reported it.

So the kind is deleted rather than tuned, along with its painter and its
palette token. Cracks belong to the floor; decoration is objects lying on it.

One consequence had to be handled rather than accepted. With four kinds, drawing
each item's kind independently repeated rarely enough to pass for chance; with
three it repeats often, and the first regenerated fixture came up spider, spider,
spider — an infestation rather than litter. The kinds are now shuffled and dealt,
so a board with three items gets one of each. Still deterministic from the level
ID, still the same on every platform, and `decor_platform_test` pins the new
sequence.

## D-054 — The paper ball lies on the route, because it is the piece that gets run over

- **Date:** 2026-09-04
- **Status:** accepted

Decoration is pushed into a corner of its cell on purpose: the route is drawn
through cell centres, and litter with a line through it reads as litter that
means something.

The paper ball is now an exception. It gains a second state — flattened, once
the robot has driven over it — and a piece of litter that reacts to being run
over has to be somewhere the robot actually goes. So it is placed near the
centre, with a small jitter, because a ball sitting exactly on the mark reads as
placed rather than dropped.

The rule it breaks is still the right rule for the bolt and the spider, and they
keep it. What made the corner rule necessary was litter that looked meaningful
while meaning nothing; the paper still means nothing — being flattened changes
how it looks and never what the board does — and the route crossing it is now
the point rather than an accident.

Two things this does not need, and did not get:

- **New plumbing for the state.** `BoardFrame.trail` already carries the cells
  the robot has visited in this playback, so "has this been run over" is a set
  membership the painter can answer. The flattened state needs the art and a
  branch, nothing else.
- **A change to the screw rule** (D-043). Litter is kept out of the plate's
  corners because a scrap on a screw head reads as a mistake. Paper near a cell
  centre is half a cell from the nearest screw whatever cell it is in, so the
  rule is simply not engaged; the test says so rather than assuming it.

## D-055 — A level's position is the catalogue's business; its id is permanent

- **Date:** 2026-09-04
- **Status:** accepted
- **Context:** "Everything you have" — nine slots for a thirteen-command route,
  the starter pack's hardest compression puzzle — sat at position 14, directly
  above "Slick floor", a three-slot introduction to ice. The owner read the
  step as objectively wrong and moved it to 29, where the surrounding levels
  ask something comparable and where the review invitation (D-052) lands right
  after a real win rather than after a gentle one.
- **Decision:** Order is `LevelCatalog.allPaths` and nothing else. A level's
  **id never changes** — progress, best counts and the completion set are keyed
  by it, so renaming `starter-014` to match its new position would erase every
  record of anybody solving it. Ids therefore stop tracking position at the
  first reorder, and that is expected rather than a mess to tidy: a test states
  the two are allowed to disagree, so a later "fix" that sorts the catalogue by
  filename fails instead of silently reordering the game.
- **Consequences:** The free/paid split (kept but unused since D-023) follows
  the position, not the id: the file physically moved to `assets/levels/depot/`
  and its `packId` became `depot`, so a demo build still ships a contiguous
  prefix. That prefix is now thirteen levels rather than fourteen. It still
  ends on a procedure level and still carries no terrain, which is what the
  boundary was for. `tool/build_web.sh`'s directory check needed no change —
  it was already written against the pack directory rather than a filename
  pattern, for exactly this kind of drift.
- **Revisit if:** the difficulty curve is measured rather than judged, and
  says the run 12–13–15 now has the same step in it that 13–14–15 had.

## D-056 — The test site can skip the calendar; the shipped build cannot

- **Date:** 2026-09-04
- **Status:** accepted
- **Context:** Levels accrue one per calendar day (D-023), which is right for a
  player and useless for the person reviewing the game: level 40 is a fortnight
  away, and a level nobody can open is a level nobody can approve. The
  build-time `COURIER_OPEN_ALL` covers a local build and does nothing for the
  deployed site the owner actually plays on.
- **Decision:** A second build-time flag, `COURIER_URL_UNLOCK`, decides whether
  a build honours `?open=all` in its page URL. The web deploy workflow sets it;
  `tool/build_extension.sh` does not, so the published extension ignores the
  parameter no matter who types it. The answer is remembered in preferences so
  a reload does not need it retyped, and `?open=days` gives the calendar back —
  a tester who has seen everything still has to be able to see what a new
  player meets.
- **Consequences:** This hands out nothing that was being withheld. Since D-023
  the whole catalogue ships in the bundle every visitor downloads, free, and
  the calendar decides only what is *offered*; the parameter skips the wait,
  not a paywall. It is a build-time switch guarding a runtime one specifically
  so that stays true if a build ever does have something to withhold — the flag
  would simply not be set on it. Two test passes hold the pair: the ordinary
  run proves a build without the flag ignores the URL, and a second CI pass
  compiles the same tests with the flag to prove the site's build honours it.
- **Revisit if:** a build ever ships content it must physically withhold, in
  which case the unlock must be re-examined against D-021's reasoning rather
  than assumed still harmless.

## D-057 — A belt moves the robot without turning it

- **Date:** 2026-09-04
- **Status:** accepted
- **Supersedes:** the "facing follows the belt" rule recorded under Conveyor in
  `docs/MECHANICS_BACKLOG.md`.
- **Context:** On "Handover" the robot slides west off the ice onto a
  northbound belt. The owner read what should happen next and got a different
  answer from the game's: *"робот попадает на транспортер лицом со льда, боком
  на транспортере. И сгружается тоже боком, а не лицом"* — it boards sideways,
  so it rides sideways and is set down sideways, and therefore needs one more
  step to aim itself. The game instead turned it to face the belt's direction.
- **Decision:** A belt carries the robot and does not rotate it. Whatever way
  it was facing when it stepped on is the way it is facing when it is set
  down, through however many corners the belt turned in between. Ice is
  unchanged: it preserves momentum, and on ice the robot's facing and its
  travel are the same thing anyway.
- **The argument, because the alternative is a real one.** The owner put both
  readings and chose between them:
  - *A run of belt cells is one continuous ribbon.* Then a corner bends the
    ribbon, and what it carries turns with it: the robot holds a fixed angle to
    the belt's travel and comes off at that angle to the belt's last direction.
    A curved conveyor does this to its load.
  - *A run of belt cells is a run of belts, each straight, handing off at the
    corners.* Then nothing rotates the load: it is set down from the last belt
    facing the compass direction it boarded the first one at.

  The second. It is the one the owner found more natural after weighing them,
  and it is the cheaper of the two to hold in your head: the player's facing is
  a thing that changes only when the player turns, never as a consequence of
  terrain. The first rule asks them to read the belt's first cell, work out
  their offset, read the belt's last cell, and apply it — two turns in the head
  before they know which way they are pointing.
- **Consequences:** Measured against all twelve belt levels rather than argued.
  Handover 11 → 12 slots, Junction 12 → 11, Loading bay 9 → 8, the other nine
  unchanged; every one still solves at exactly its declared par. Four level
  hints promised the old rule and were rewritten. Nothing new is plumbed
  through to the drawing code: because the facing cannot change during a ride,
  the animation interpolates one angle across the whole of it, which is what it
  did before terrain existed.
- **Revisit if:** a level wants a belt that deliberately re-aims the robot, in
  which case that is a *different cell* — a turntable is already in the
  backlog — and not a change to what a belt does.

## D-058 — A balloon is burst by momentum, and ice does not absorb the bounce

- **Date:** 2026-09-04
- **Status:** accepted
- **Context:** The owner opened this as a question about ice and balloons, and
  measuring it first turned up a plain inconsistency: the same hit on the same
  cell did two different things. Walked into, a balloon burst and the robot
  stayed put. Slid into off a sheet of ice, the balloon survived and the robot
  simply stopped in front of it, as though it were a wall. That was deliberate
  — a test spelled it out — but it cannot both be true that a bump bursts a
  balloon and that a faster bump does not.
- **Decision:** Two rules, and the second follows from the first.
  1. **A balloon bursts when it is hit, however the robot arrived.** What
     bursts it is the momentum of the thing hitting it. Grip underneath is what
     a robot needs to *accelerate*, not to strike something at speed — the
     owner's correction, and it is right.
  2. **Ice does not absorb the bounce.** With nothing to hold it, the robot is
     thrown back down the path it came in on and slides until it is off the
     ice. It is not turned round: it never chose to turn, and under D-057 a
     facing changes only when the player turns it. On a belt, or on plain
     ground, the robot keeps its place: those have hold of it.
- **Why the bounce and not just the burst.** Bursting alone would have fixed
  the inconsistency at no cost, and was on the table. The bounce is what makes
  the balloon mean something *on ice specifically*: the price of hitting one at
  speed is the position you gave up getting there. Without it a balloon on ice
  is free — it bursts in passing and costs nothing.
- **Consequences:** Measured across all eight balloon levels. The six without
  ice are untouched. "Burst the ice" 6 → 5 commands and "Through the yard"
  10 → 9 (its MAIN slots 8 → 7): both used to spend a command walking up to a
  balloon that a slide could not burst. The owner kept "Burst the ice" as it
  is — its shape still teaches the rule, now by throwing the robot back rather
  than by stopping it — and its hint was rewritten to say so.

  The drawing side needed real work, not a repaint. A robot thrown back off the
  ice ends where it started, so by its two ends alone it is indistinguishable
  from one that drove into a wall and never moved. Those must not look alike:
  the collision beat is now placed at the turn in the path, found by looking
  for where the polyline reverses, and "collision in place" is reserved for a
  step that produced no path at all.
- **Revisit if:** a level wants a balloon that survives being hit, which is a
  different obstacle and should look like one.

## D-059 — The turntable is the only cell that changes a facing, and it turns relatively

- **Date:** 2026-09-04
- **Status:** accepted
- **Context:** D-024 puts a new kind of cell at level 45, and the balloon block
  ends at 44. The backlog ranked the candidates and called the turntable
  "probably the highest value-per-line on this list"; the owner chose it. It
  also has a place already cut for it: D-057 took the turning away from the
  belt and said in as many words that a cell which deliberately re-aims the
  robot is a *different cell*, and named this one.
- **Decision:** A turntable is a floor plate that turns the robot **a quarter
  turn as it drives on**, and then holds it. Consequences of "as it drives on",
  all of which had to be settled before a level was drawn:
  - It acts **on arrival only**. A robot already standing on one and told
    forward drives off unturned — otherwise the cell could not be left.
  - A **slide or a belt ride that reaches one ends there**, turned. This is the
    only way either of those can change a facing, which is what makes the cell
    worth having next to them rather than a repeat of them.
  - The robot, the parcel and the dock **may not stand on one**, the same rule
    the other terrain follows.
- **The turn is relative — left or right — not absolute.** An absolute
  turntable ("face north") is a belt that re-aims, which is exactly what D-057
  removed, and it would be inert inside a procedure: the whole value of the
  cell is that one block, called from two headings, comes out rotated from
  each. The owner's own first level request makes the point — *one plate driven
  over twice, from two different headings, doing two different jobs* — and an
  absolute plate cannot do it.
- **Why it earns a grid slot.** It is compression, not obstacle: a `forward`
  onto a plate is worth a forward *and* a turn, one slot doing the work of two.
  Measured on the first level built with it, a 5×5 board solves in ten commands
  and **not one of them is a turn** — the robot drives up a column, the plate
  turns it, and it drives along a row. Without the plate that route needs a
  `right`.
- **Consequences:** Schema 5, because a schema 4 reader would load the level
  with plain floor where the plate is and play a different game. `TurnSense` is
  its own two-valued type rather than a `Direction`, so a level file cannot
  express a plate that turns to a compass point. The solver needed no change at
  all: it runs `Simulation.applyCommand`, so it learned the cell for free. The
  cell first painted procedurally — a steel plate and a three-quarter ring with
  a head, told from a belt by shape rather than colour, which is the rule the
  rest of the terrain follows. The first raster pass then made each sense one
  square sprite and rotated the entire square during the turn. The owner's
  accepted replacement splits the mechanism into a **stationary square base**
  and a **circular insert**. The circle carries a broad near-closed arrow
  recessed into the same unpainted steel and four raised triangular jack
  points. It has eight independent states — left/right times four quarter
  positions — because rotating one pre-lit image would move its highlight away
  from the fixed upper-left source. The painter swaps the circle once beneath
  the turning robot and never rotates the base or a pre-lit plate bitmap.
  Completed insert quarters are derived from playback history, so rewind and
  reset restore the picture without adding game state. The procedural drawing
  remains only as the decode-failure fallback.
- **Revisit if:** a level wants a half turn. That is two plates and the board
  can show it, so the answer is probably no.

> **Note, 2026-09-18 — one disc per sense, turned, not eight pre-lit states.**
> The consequences above describe the art as it was first packed. Since 9fa10fe
> the atlas holds three drawn sprites — the square plate and one disc per turn
> sense — and the painter rotates that disc to the plate's current quarter
> instead of swapping between four pre-lit angles. Rotating a drawing turns its
> own light with it, which is what the pre-lit states avoided; that is
> unobservable because the quarter changes while the robot covers the disc, and
> the mark is only ever seen at rest. The mechanic itself is unchanged — one
> quarter, once, under the turning robot, and the base never turns — and the
> disc turns the same way round as the robot.

## D-060

**The first level demonstrates itself, wordlessly.**

- **Date:** 2026-09-07
- **Status:** accepted
- **Context:** The fun gate's first two observations, both non-programmers.
  One did not speak English, could work out how to *move* from the glyphs, and
  never found how to deliver even after reading several hints. The other spent
  five minutes failing to see how the game worked, then cleared the next four
  levels and called it very easy.
- **Reading:** These are not two findings but one, and it is not about
  difficulty. The entry cost was **linguistic, not cognitive**. Movement and
  transport were already language-free — `↑ ↶ ↷` on the keys, `▶ ⏸` on the run
  bar — but the two things a first delivery actually requires were English
  only: the pinned instruction, and `Pick / Drop`, whose glyph does not say
  that it means *take* at the parcel and *leave* at the dock. So a player
  without English could move the robot and never deliver, which is the whole
  game. The second player's five minutes were spent decoding an interface, not
  solving a puzzle; four easy levels afterwards are the reward for crossing,
  not evidence the game is thin. Difficulty gets re-measured on someone who
  never paid the entry toll.
- **Decision:** On a level the player has not solved, the game plays the level
  once by itself before their first attempt. Keys go down one at a time with
  chips landing under them, the program runs, the delivery is held long enough
  to read, and then everything is put back to the authored start. No words are
  involved, so the lesson is the same length in every language. Authored on
  level 1 only: `docs/PRODUCT.md` already required a "first-run tutorial taught
  through play rather than a long instruction screen", and this is that
  requirement finally met rather than a new one.
- **Consequences:** The demo is an authored `demo` array on the level, not a
  solver call — the teaching sequence is a design choice, and a test proves
  every authored demo still delivers, so it cannot rot when a dock moves. No
  schema bump: a reader that does not know the field plays the level with no
  demonstration, which is what every reader did before it existed, exactly as
  with `instructionPinned`. The console is **locked but not greyed** during the
  lesson, because a lesson taught on dead keys teaches that the keys are dead.
  Any pointer anywhere cancels it: someone who has already understood should
  not have to sit through it. Whether to show it is derived from progress
  rather than from a "seen it" flag, so a level abandoned half-way still
  teaches on the way back.
- **The bug this nearly shipped with:** everything downstream of a delivery
  keys off one `SimulationOutcome.completed`, so the demonstration's own
  winning run wrote progress, reported `level_completed` and raised the
  well-done panel — ticking level 1 off before the player had pressed anything.
  Caught by a test written to fail first. The session now publishes nothing to
  the screen's completion path while it is driving.
- **Revisit if:** the next testers still stall. The next lever is a demo on
  level 2 for turning, but over-teaching is its own failure mode with an
  audience that has "no patience for being talked down to".

## D-061

**Twelve languages: the union of two different "top ten".**

- **Date:** 2026-09-07
- **Status:** accepted
- **Context:** The owner asked for the world's top ten languages before the
  next deploy, then, on being shown which ranking that had been read as, asked
  to add the top ten by internet audience as well.
- **What the two rankings actually are.** By *speakers* (Ethnologue L1+L2):
  English, Chinese, Hindi, Spanish, French, Arabic, Bengali, Portuguese,
  Russian, Urdu. By *internet audience* — connected people per language, which
  is a different question from both total speakers and share of web content —
  three independent researchers were run against separate sources and their
  consensus was English, Chinese, Spanish, Arabic, Hindi, Portuguese,
  Indonesian, French, Russian, Japanese.
- **Decision:** ship the union, twelve languages. Only **Indonesian** and
  **Japanese** were new; everything else already overlapped.
- **What the research changed.** Two things worth keeping. First, the only
  published internet-*user* ranking, Internet World Stats, is frozen at March
  2020 and every "2025" listicle recycles its numbers under a new date; the
  live source is OBDILCI (UNESCO-funded, July 2025), whose spreadsheet one
  researcher parsed directly rather than reading a blog summary of it. Second,
  IWS assigns each person exactly one language and appears to count English as
  L1+L2 while counting others as L1 only, which sweeps much of India's online
  population into the English row and drops Hindi off its table entirely.
  Hindi was already in on the speakers ranking, so the artefact cost nothing
  here — but it is the reason a single ranking should not have decided this.
- **German came eleventh, and then the owner added it anyway.** It appeared in
  only one of the three internet-audience rankings, at tenth, so the consensus
  left it out; the owner put it in as the thirteenth language rather than
  leave the obvious next one on the shelf. It costs no font work — Latin — and
  it is the language most likely to expose a layout that only ever held
  English, which it duly did: on a 360 dp screen "Aufnehmen / Absetzen" pushes
  the command pad onto two rows and the board turns to suit. That is the
  layout working, and it was checked rather than assumed.
- **Thirteen is where this stops for now.** Korean, Turkish and Vietnamese are
  the next candidates on one ranking or another; none is added until there is
  a reason from players rather than from a table.
- **Consequences:** Japanese needed a fifth bundled face. Chinese and Japanese
  share thousands of Han characters and draw many of them differently, which
  is why the fallback list is ordered per locale rather than fixed (D-060's
  font work). Each new translation was written by one agent and read by a
  second that had not written it; eleven wording problems came back — a
  conveyor that "spoon-fed" the next one, an Indonesian verb for *cover* that
  reads as *block off* in a game full of blocked routes, a Japanese line that
  gave the ice a direction of its own one sentence after saying it has none —
  and all eleven were applied. Nothing mechanical was found, because the
  checker had already caught that class before a reviewer saw it.
- **Revisit if:** the fun gate or the store shows where players actually come
  from. Real installs beat any published ranking.

## D-062

**The globe: thirteen languages the player can choose, none of them named in
a language they might not read.**

- **Date:** 2026-09-08
- **Status:** accepted
- **Context:** thirteen translations shipped, and the game still had no way to
  pick one. It followed the device and nothing else, which is right nearly
  always and wrong in exactly the case the translations were bought for: a
  browser set to a language its owner does not read — a shared machine, a
  hand-me-down phone, a work laptop, a country whose default is not the
  reader's. The owner asked where the picker was; there wasn't one.
- **Decision:** a globe on the level list opens a sheet of thirteen rows, each
  language written in itself — English, 中文, हिन्दी, Español, Français,
  العربية, বাংলা, Português, Русский, اردو, Bahasa Indonesia, 日本語, Deutsch.
  The choice is stored and outranks the device from then on.
- **Nothing on that screen has to be read in a language you do not have.** The
  control is an icon, the rows are self-named, and the current language carries
  a tick rather than a word. That is the whole design constraint, and it
  decided three things:
  - **No "follow the system" row.** It would be the one line on the screen
    that has to be translated, and so the one line a lost player cannot read.
    Its job — getting back — is done better by the list itself: a player who
    lands in Bengali by accident opens the same globe and picks their own
    language back. The state before anyone touches the globe is still
    "whatever the device says".
  - **The rows are laid out in the screen's direction, not each language's.**
    First attempt gave each name its own `Directionality`, on the theory that
    an Arabic name deserves to be Arabic all the way down. On the built site
    that threw two rows of thirteen to the far edge while the other eleven
    stayed left, and it read as a rendering fault. A name like العربية is a
    single strong right-to-left run: it shapes identically either way, so the
    only thing the wrapper changed was the thing it broke.
  - **The names are not translated and never will be.** They are the same
    thirteen strings in all thirteen builds, so they live in Dart rather than
    in the ARB files.
- **Which is why the fonts nearly shipped broken.** The bundled faces are cut
  to exactly the characters in each locale's ARB file (D-060). The picker
  shows all thirteen scripts to every player, and two of its names — 文 in
  中文, 語 in 日本語 — appear in no translated string, so they were not in the
  cut. `pack_fonts.py` now reads the language list out of the Dart and
  `--check` holds every name to the face for its own script; it caught both
  before the build. Cost: 42 KB, and the two Han faces re-cut.
- **Consequences:** `MaterialApp` takes a locale from a `LocaleController`;
  `main` reads the stored choice before the first frame, so the game never
  flashes the wrong language. A stored language the game no longer offers is
  ignored rather than forced. Verified on the built site, not only in tests:
  English → العربية flips the whole app to right-to-left with the globe
  mirrored to the left, and Deutsch survives a reload.
- **Revisit if:** the picker ever needs to be reachable from inside a level.
  It is one tap away on the list today, and putting it on both screens would
  put a globe next to the console, which is not what the console is for.

## D-063

**A program row is named only when there is another row to tell it from.**

- **Date:** 2026-09-08
- **Status:** accepted
- **Context:** the owner sent a screenshot of the Russian first level with the
  section label broken mid-word — "ОСНОВН / АЯ 5/5" — and asked whether the
  name could be dropped when a level has no procedures, or at least kept off
  a second line.
- **Both, and they are the same rule.** The name exists to say *which* program
  this row is. On a level with one row there is nothing to say it against, so
  it goes and the count stays. That is the argument the enclosing panel was
  already dropped on (`ProgramStrip.selectable`); the label had simply not been
  held to it.
- **Where the name is needed it is scaled, not wrapped.** The label column is
  62 points. "MAIN" fits; "ОСНОВНАЯ" does not, and "PRINCIPAL" — Spanish and
  Portuguese — is longer still. A word split after "ОСНОВН" is not a shorter
  label, it is a damaged one, so the name is fitted to the column on one line
  above the count. A name one step smaller is still a name.
- **What the test for it found.** Written to run in four languages at 360
  points, it failed in German for an unrelated reason: the command pad
  overflowed by 41 points, because "Aufnehmen / Absetzen" is wider than a
  360-point screen and the key's row had nothing to give. The pad wraps keys,
  but a single key wider than the pad could only overflow. The name is now
  flexible inside its own key, so an over-long one takes a second line rather
  than running off the end. This was on `master` before this change; it was
  not seen earlier because German was checked on a level with no procedure,
  where the pad is one key shorter and the row still fitted.
- **Consequences:** the label column gained a 6-point end inset, without which
  a name scaled to the full 62 ends flush against slot one. Verified on the
  built site: Russian level 1 shows "5/5" alone, Russian level 10 shows
  "ОСНОВНАЯ" on one line over "0/5", and German level 10 draws every command
  key whole.
- **Revisit if:** a level ever gains a third section. Then the names carry
  more than a binary and 62 points is the wrong column, not the labels.

## D-064

**The fun gate is not run. The drop-off curve replaces it, and that makes the
endpoint the only instrument we have.**

- **Date:** 2026-09-08
- **Status:** accepted
- **Supersedes:** M1's "Real playtest gate" as a blocking milestone, and the
  PASS / ITERATE / RETHINK decision it was to produce.
- **Context:** The gate has been run twice, and both sessions measured a build
  that no longer exists — the entry barrier they found was linguistic, and the
  wordless demonstration and the thirteen languages that answer it are now
  live (D-060, D-061, D-062). Running it properly again means recruiting three
  or four more non-programmers and scheduling them, which is calendar time
  rather than work. The owner chose to ship and measure instead.
- **Decision:** There is no blocking playtest gate and no recorded
  PASS / ITERATE / RETHINK verdict. Evidence about whether the mechanic works
  is gathered **continuously, from the deployed build**, through the four
  anonymous events already in `lib/analytics/`.
- **What this buys.** The release sequence stops waiting on other people's
  calendars. Nothing downstream — the store listing, the endpoint, billing —
  was ever technically blocked by the gate; it was blocked by a decision that
  needed strangers to make it.
- **What it costs, stated plainly rather than discovered later.** Anonymous
  events say **where** people stop. They cannot say **why**. The roadmap's own
  argument for the gate was that observation supplies the why and the curve
  supplies the where, and that the two together beat either alone. Dropping
  observation keeps the where and loses the why, and the loss is real: a cliff
  at level 4 tells us something is wrong there and nothing at all about what.
- **The consequence that changes priorities.** The analytics endpoint was
  previously optional — a thing that would *strengthen* the gate. It is now the
  **only instrument**, so a build that ships without it ships blind, and
  the endpoint's deployment moves from "when we want the numbers" onto the
  critical path for the first release. Shipping the extension
  with `COURIER_ANALYTICS_ENDPOINT` unset would mean the drop-off curve does
  not exist for that build, and an installed extension cannot be told to start
  reporting later.
- **What replaces the "why", cheaply.** The feedback path in
  `docs/ANALYTICS.md` and the closed-tester guide still exists and costs nothing
  to keep. Opportunistic observation — anyone who happens to play in front of
  the owner — is still worth more per person than a thousand events, and is now
  a bonus rather than a blocker.
- **Revisit if:** the curve shows a cliff nobody can explain from the board
  alone. That is precisely the case where one observed session answers what no
  volume of anonymous events can, and at that point recruiting one person is
  cheap and obviously worth it.
## D-065

**The analytics endpoint gets its own Render service, and that is where this
project stops being backend-free.**

- **Date:** 2026-09-08
- **Status:** accepted
- **Context:** The deployment plan offered three routes. A — a route inside a
  service the owner already ran for another product, with its own paid
  always-on instance and database — was recommended as the cheapest. The owner
  chose B, a dedicated service.
- **Decision:** stand up a separate Render web service for the events endpoint,
  always on, with a **1 GB persistent disk**, serving
  `https://<product>-api.<domain>/v1/events`.
- **Why this is defensible rather than merely more expensive.** A is cheaper
  and couples two products that have nothing to do with each other: the other
  product's deploy restarts courier-bot's endpoint, its outage takes it down,
  and a mistake in either one is felt by both. The endpoint is also, unlike
  anything in the other product, an unauthenticated `POST` open to the
  internet — putting that inside a service that holds another product's
  database is a blast radius nobody chose on purpose. D-002 said no backend for
  the MVP; this is the point at which that stops being true, and doing it in
  its own box is the version that can be reasoned about.
- **What it costs.** It is the project's first recurring bill. *[Redacted in
  the public copy: the plan and the amounts.]*
- **What it forces, which route A would have decided by inheritance.** The
  service has to be written, so three things are settled: the code lives **in
  this repository**, because the list of valid events is defined in
  `lib/analytics/analytics.dart` and must be enforced again in the receiver —
  two repositories means two copies with nothing holding them together, which
  is precisely how the documentation came to claim 42 levels for a month; the
  language is **Python**, because the repository already has that toolchain and
  CI already runs it, where Symfony would be the owner's strongest language and
  a second toolchain in a repository with none of it; and storage is an
  **append-only file on the disk**, not Postgres, because four event types with
  no identifiers and no joins do not need one.
- **The trap inside that last choice.** Without a disk, Render's filesystem is
  ephemeral and a redeploy erases every event silently. The disk is not an
  optimisation; it is the difference between keeping the data and believing you
  are. A disk also pins the service to one instance, which does not matter here
  and would for an app backend.
- **Revisit if:** the endpoint ever needs to serve something a player waits on,
  rather than a beacon nobody awaits — at which point the instance size, and
  probably the storage, are a different question. Or if the monthly cost stops
  being worth an isolation nobody has yet been grateful for, in which case A is
  still there and the subdomain repoints without an installed build noticing.

## D-066

**The first level is taught by leading the player through it, not by playing it
for them.**

- **Date:** 2026-09-08
- **Status:** accepted
- **Supersedes:** D-060's *mechanism* — the game pressing the keys while the
  player watches, and the console being "locked but not greyed". D-060's
  finding, and the authored `demo` array it introduced, are untouched and are
  what this is built on.
- **Context:** the owner watched the demonstration on the deployed build and
  asked for the other shape: an arrow that points at one control at a time,
  everything else shut, ending on Run.
- **Decision:** on an unsolved level that has an authored `demo`, the console
  offers exactly one live control — the command the sequence wants next — with
  a bouncing arrow over it. When the program is complete the arrow moves to
  Run. Pressing Run ends the lesson, whatever the run does.
- **What this reverses, and it was argued the other way.** D-060 said: *"The
  console is locked but not greyed, because a lesson taught on dead keys
  teaches that the keys are dead."* That reasoning was sound **for a
  demonstration**, where the game is pressing and a greyed key would say the
  console is broken. It does not carry over to a walkthrough, where the player
  is pressing and the thing to teach is *which one*. Greying here is not "these
  keys are dead", it is "this one, now" — and the player disproves the first
  reading themselves, one key at a time, five times in a row.
- **Why it is plausibly better, beyond being what was asked for.** The finding
  behind D-060 was that the entry cost was **linguistic, not cognitive**: a
  player who could not read the instruction could move the robot and never
  deliver. Watching solves that. Doing it solves it too, and adds the thing
  watching cannot — the player's own hand on the control that was the barrier,
  which is `Pick / Drop`, whose glyph does not say that it means *take* here
  and *leave* there. This is still wordless, so the lesson is the same length
  in every language.
- **What it costs.** A watcher could sit through the whole delivery in about
  four seconds and see the shape of a program; a walker cannot skip and must
  make five decisions that are not really decisions. If a player already
  understands, the coach is five taps of friction rather than one pointer that
  dismisses it — D-060 had "any pointer cancels it" and this has no equivalent,
  deliberately, because the player's pointer is now how they answer.
- **The step is the program, not a counter.** How far the lesson has got is
  `mainCommands.length`, derived rather than stored. A separate index would be
  a second copy of the same fact and would come apart the first time somebody
  cleared the strip — which is a bug this project has already shipped once, in
  a different costume, as documentation that disagreed with the code.
- **`playDemo` is kept and still works**, with its three tests, unused by
  default. That is deliberate rather than tidy: the two lessons are one
  `if` apart in `game_screen.dart`, so trying the other one — or showing the
  demonstration first and then coaching — is a change of branch rather than a
  rewrite. If a month passes and nobody wants it back, delete it.
- **One thing found by looking rather than by testing**, which is this
  project's recurring lesson: at the final step the status line said *"Main is
  full — edit a slot or free one up."* That is advice for somebody stuck, and
  the strip was full because the lesson filled it correctly. It read as a fault
  at exactly the moment the arrow asked for Run. Suppressed while coaching.
- **Revisit if:** the coach is ever wanted beyond level 1. Five forced taps is
  a fair price once; repeated on level 2 and level 3 it stops being a lesson
  and becomes a game that plays itself, and the greyed keys would then really
  be teaching helplessness rather than direction.

## D-067

**Urdu in nastaliq, and no face fetched before something is drawn in it.**

- **Date:** 2026-09-08
- **Status:** accepted
- **Renumbered 2026-09-09**, from D-065. It was written as D-065 in a session
  that could not see the D-065 already on its way to `master` -- two entries,
  the same number, neither author at fault. The other landed first so it kept
  the number; `tool/check_docs.py` now fails on a repeated one, which is the
  only reason this cannot happen twice.
- **Context:** Urdu had been set in the Arabic naskh face since the fonts were
  bundled, flagged at the time and left. Naskh is legible to an Urdu reader
  about the way blackletter is legible to an English one: Urdu is written in a
  hanging, strongly sloped style, and the wrong one reads as foreign.
- **Decision:** bundle `Noto Nastaliq Urdu`, cut to the same glyph set as
  every other face.
- **What that exposed, which matters more.** A font declared in `pubspec.yaml`
  is fetched at startup whatever the reader's language. Measured on the built
  site: `en-US` and `ur-PK` both pulled **1,735 KB** of faces. An English
  player was downloading Devanagari, Bengali, Arabic, nastaliq and Han to read
  a screen that is entirely Latin — 1,074 KB of it before nastaliq existed, so
  this was already true and nastaliq would have made it 62% worse.
- **So nothing is declared and nothing is eager.** `lib/theme/script_fonts.dart`
  reads the cutter's own `faces.json` and loads a face when something is
  about to be drawn in it: the reader's own before the first frame, the rest
  only when the language picker opens, which is the one screen that shows all
  thirteen scripts at once. Measured again, same build:

  | | before | after |
  |---|---|---|
  | English | 1,735 KB | **178 KB** |
  | Japanese | 1,735 KB | **426 KB** |
  | Urdu (nastaliq) | — | **839 KB** |
  | English, having opened the globe | 1,735 KB | 1,735 KB |

- **The locale changes only once the face has arrived.** `choose` awaits the
  load before it flips, so no frame is ever drawn in a language the engine
  cannot yet draw. A language the engine already handles — every Latin and
  Cyrillic one — waits for nothing.
- **The picker sets each row in its own face.** Naming the language in its own
  script was only half of it: the fallback list puts the reader's script first
  and the rest in map order, so in an English list "日本語" was drawn by the
  Chinese face and "اردو" by Arabic naskh — the right characters in another
  language's hand. Each row now names the family it belongs to.
- **A trap worth recording.** The loader first cached futures by family. A
  future created in one widget test's zone and awaited in the next never
  completes, and two picker tests hung on exactly that. It caches names now,
  which belong to no zone.
- **Consequences:** `pubspec.yaml` carries no `fonts:` block; the faces ship as
  ordinary assets. A face the build lacks is skipped rather than fatal. The
  fallback list still names every family, because one the picker has since
  loaded is then found without the list having to change.
- **Revisit if:** a screen other than the picker ever shows a script the
  reader has not chosen. Today none does.

## D-068

**Collection is switched on by a repository variable, and the disclosure is
written before the switch rather than beside it.**

- **Date:** 2026-09-16
- **Status:** accepted
- **Context:** The deployment runbook had the endpoint arriving as one atomic
  change — the `--dart-define`, `web/legal/privacy.html` and the store data
  disclosure in a single commit, on the day the owner reported the service
  live. The reason for the atomicity was sound: collection starting while the
  privacy page still describes a build that collects nothing is a compliance
  problem, not an untidiness. The cost was that the last step of a runbook
  whose other steps are all dashboard work sat waiting on a pull request.
- **Decision:** `.github/workflows/deploy-web.yml` reads the address from the
  repository variable `COURIER_ANALYTICS_ENDPOINT` and passes no
  `--dart-define` at all while it is unset. The privacy page and the store
  disclosure were rewritten first, to describe a build that reports whether or
  not the variable is set. Turning measurement on is then setting one variable;
  turning it off is deleting it.
- **Why this keeps the promise rather than trading it away.** The atomicity
  existed to stop collection outrunning the disclosure. Making the disclosure
  true in advance achieves the same thing and does not depend on two edits
  landing together — a page that describes a switch not yet thrown
  over-declares, which is safe in exactly the direction the under-declaring
  case is not. `web/legal/privacy.html` was already written this way ("if this
  build has measurement enabled"); what it was missing was the two sentences
  that would have become false — that the game "makes no other requests", and
  that no timestamp is generated when the server stamps an arrival hour.
- **What replaces the atomicity, because the obligation does not disappear.**
  It moves from *when collection starts* to *when what is collected changes*.
  Adding a fifth event, or a property to an existing one, still requires both
  documents to change first — and `server/test_events.py` makes such a change
  impossible to land quietly, because it holds the receiver's accepted names to
  `lib/analytics/analytics.dart` and fails when they drift.
- **The guard that comes with it.** The address is compiled into the bundle and
  an installed extension posts to it forever, so the workflow refuses to build
  when the variable is set to anything that is not an `https://` URL. A typo
  fails a deploy rather than reaching a published build, which is the failure
  this whole runbook is arranged around.
- **What it does not change.** `tool/build_extension.sh` still passes no
  endpoint and reads no variable. An extension built with one cannot be told to
  stop, so that flag goes in at submission and not before.
- **Revisit if:** the endpoint ever collects something a person could be
  identified by, in which case a variable is far too quiet a way to start, and
  the change belongs in a release with a privacy document written for it.

## D-069

**The game is played from the keyboard as fully as by pointer: every control is
a Tab stop with a ring round it, the console has keys of its own, and motion
the platform asks to remove is removed -- the coach arrow's bounce included.**

- **Date:** 2026-09-17
- **Status:** accepted
- **Numbering:** D-069 was left free when D-070 and D-071 landed first; it
  keeps its number and sits here in numeric order, before them, rather than
  being renumbered.
- **Context:** the Chrome extension is only ever seen in a desktop tab (D-025),
  so a keyboard is always there, and nothing in `lib/` handled a key beyond
  Flutter's defaults. Tab did reach most controls, but the only mark of where
  it was is Material's focus wash, a 12% black veil that is hard to see on
  maple and is soot on the orange command key. Nothing pressed a command
  without a pointer, and a key pressed with Enter that went grey -- every key
  in the guided first level does -- sent the keyboard back up the screen.
  Separately, `lib/game/presentation/coach_arrow.dart` bounced for as long as
  it pointed and ignored the platform's reduce-motion setting, while
  `docs/UI_MATERIAL_SYSTEM.md` says there are no idle animations and that
  motion is removed when the platform disables it.
- **Decision -- the keys.** On a level:

  | Key | Does | Does nothing unless |
  | --- | --- | --- |
  | ↑ | adds Forward to the row being edited | the Forward key on the pad is live |
  | ← / → | adds Left / Right | that key is live |
  | ↓ | adds Pick / Drop | that key is live |
  | `1` | adds Call P1 | that key is live -- never while P1 itself is edited |
  | `R` | presses the blue key while it is Run, Resume, Run again or Stop, once a press | that key is live; never Next or Done |
  | Backspace, Delete | takes the last command off the row being edited | Clear is live |
  | `,` / `.` | steps the run one instruction back / forward | that step key is live |
  | Esc | the header's back arrow, to the level list, once a press | -- |
  | Tab, Shift+Tab | the next / previous control | -- |
  | Enter, Space | presses the control with focus | that control is live |

  Esc is the back arrow on the About screen too. `R` and Esc do not act on
  the key's auto-repeat: `R` toggles, so a press held past the repeat delay
  ran and stopped the program in turns and left it as the release found it.
  The arrows, Backspace, `,` and `.` repeat, as typing does.
  - **Chosen to keep clear of the browser.** No Ctrl, Alt or Meta combination
    and no function key, so nothing reloads, closes, finds or navigates; a
    key with a modifier the game does not ask for passes through to the
    browser untouched. Space and Enter are left to the control with focus:
    taken by the game, Space on a slot would have run the program. In a
    browser Flutter sends Enter as `ButtonActivateIntent` rather than the
    `ActivateIntent` it sends on the desktop platforms and in tests, so every
    control answers both -- an ink well does of itself, and a program row,
    which is not one, says so.
  - **The arrows are the robot's own moves.** Up is forward, left and right
    turn that way, down is the one that reaches the floor. They are the
    robot's left and right, not the screen's, so they do not mirror in Urdu
    and Arabic. `1`, `,` and `.` are matched by the character typed, so a
    layout that needs Shift for them still reaches them; `R` by the key, which
    the web engine reports as R under a Cyrillic or Arabic layout too.
  - **One rule for a control and its key.** `ConsoleRules`
    (`lib/game/presentation/game_keyboard.dart`) decides when a pad key, the
    blue key and Clear are live, and the console draws them from it as the
    keyboard presses through it. A key whose control is greyed does nothing
    -- and is consumed, so an arrow pressed at a greyed key does not fall
    through to Flutter's arrow-key focus movement instead. In the guided first
    level (D-066) that is every command key but the one under the arrow: the
    keyboard gets exactly the pointer's one live key at a time, and R ends the
    lesson exactly where pressing Run does.
- **Decision -- focus.**
  - **Every control that can be pressed is a Tab stop, in reading order.** On
    a level: the back arrow, the stuck pointer and the hint, the review
    invitation's two keys, each program row (on a level with P1) followed by
    its filled slots, the pad, step back, step forward, speed, Clear and the
    blue key -- right to left in Urdu and Arabic, and the same in both of
    D-070's arrangements, since the board holds no control. On the level list:
    About, the globe, then each open level; on the About screen: back, then
    the rows. A disabled control is not a stop, as Flutter has it: a locked
    level card, a greyed key. An empty slot is not a stop either: its tap
    selects its row, which the row does itself from the keyboard.
  - **The console's scrolling part is one traversal group.** Reading order is
    by position, and a key scrolled out of sight below the console's edge is,
    by position, under the run bar: on a phone Tab went from the pad's first
    row to the step keys, up to Call P1, and through the step keys again.
  - **The ring.** An accent line 2.5 dp wide, 2 dp outside the control's own
    corners, with the page or the console between the two. It is the mark the
    game already uses for "this one" -- the selected row's edge, the stuck
    pointer's border -- and it is a line rather than a face, so the blue key
    stays the one primary action. Outside the iron rim it never competes with
    the rim's ink. `CourierPressSurface` draws it for every key built on it;
    bare icons (back arrows, the globe, the About i) get a circle round the
    glyph; the stepper's chevrons, the program rows and the language rows get
    it inside their box, where outside would lie across a shared rim or be
    clipped by a scrolling edge. It shows only while the keyboard is in use,
    as `:focus-visible` does -- a click or a tap never draws it -- and it does
    not animate. Material's focus wash is switched off wherever it is drawn,
    the slot editor's red Delete included.
  - **The whole ring comes into view.** Tab scrolls a control out of sight
    only until its own box meets the edge of what scrolls, which put the ring
    outside that edge: on every level card below the fold and on the pad's
    keys at the bottom of a short console. So a control that takes the
    keyboard's focus asks for its ring and 4 dp of page beyond it to be shown
    (`CourierFocusRing.clearance`), whether Tab brought it there or the screen
    handed the keyboard to it. Where they already show, nothing moves.
  - **Focus follows the next press when its key goes grey or goes away.** A
    key pressed from the keyboard often goes grey because of that press --
    every key in the lesson, a full row's pad, Clear, the slots once a run
    starts -- or leaves the screen with it, as both of the review invitation's
    keys do. Flutter then returned focus to whatever had it before, in the
    lesson the back arrow, five times; after the invitation the same arrow,
    where a second Enter left the level. The screen hands it on instead:
    during the lesson to the key the arrow points at, else to the blue key if
    live, else to the first live command key. A focus that leaves a key that
    is still live and still there was moved by the player and stays where it
    went.
  - **The blue key keeps its focus whatever it says,** Run to Stop to Next,
    and through the save that follows a delivery: Next and Done are greyed
    until the progress is written, which can outlast a frame, and the key is
    given the keyboard back when the save is done -- unless the player has
    moved it on, or used the pointer, in the meantime.
  - **The keys work from the moment a level opens,** before anything has been
    tabbed to, and going back to the list puts the keyboard on the card or
    icon that opened the screen.
- **Decision -- motion.** With the platform's "remove animations" setting on,
  the coach arrow stands still at the top of its swing -- still drawn, still
  over the asked key, still moving to the next key when the lesson does -- and
  the selected program row lifts at once rather than over 160 ms. Checked
  against the same rule and already honouring it: the board's interpolation,
  the tactile press, the review invitation's scroll into view. Not changed,
  because `docs/UI_MATERIAL_SYSTEM.md` does not list them: page transitions,
  the language sheet's loading spinner and Material's ink splash.
- **Consequences:**
  - No analytics change and no new strings: the keys are not named anywhere
    on screen, so nothing needed translating. That is also the cost -- a
    player finds them by trying the arrows, or from the store listing.
  - A new use of the accent, as a line. `docs/UI_MATERIAL_SYSTEM.md` records
    it with the other components.
  - `play_by_keyboard_test` plays the guided first level beside the board at
    1280x800 by the game's keys and again by Tab and Enter, reads the Tab
    order in both arrangements in English and Arabic, holds every key to its
    control's state, presses a row, a key and Run with a browser's Enter,
    holds `R` down, answers the review invitation and slows the save down
    without losing the keyboard, and keeps the whole ring in view at the
    console's scrolling edge; `list_and_about_by_keyboard_test` does the level
    list, the About screen and the globe by keys alone at 1280x800 and 390x844
    and in Arabic, a card and the About rows with a browser's Enter, and every
    card's whole ring down and back up a list longer than the window;
    `coach_arrow_reduced_motion_test` holds the arrow still with motion off.
- **Revisit if:** players do not find the keys (show them in the tooltips,
  which is thirteen translations); a keyboard layout is reported where `1`,
  `,` or `.` cannot be typed; the Android build meets a hardware keyboard or a
  D-pad, where the arrows would be expected to move focus rather than the
  robot; or the owner wants page transitions and the ink splash removed with
  motion too.

## D-070

**On a window with room beside the column, the board stands there. The header,
the hint and the console keep one width and their phone sizes; the board goes
wherever it is bigger.**

- **Date:** 2026-09-17
- **Status:** accepted — the owner's design, implemented as they described it,
  with the three choices they made on the renders the same day: the side of
  the column the board takes, where the console stands, and how big the board
  may grow on a large window.
- **Author:** the owner. In their words: *"the header and the control block
  stay width-limited, and the same width. The board may place itself however
  suits it — vertically or horizontally — in the remaining available space.
  Button proportions stay as in the mobile version."*
- **Context:** D-025 gave the game a phone-shaped column, centred, because a
  phone layout stretched across a desktop tab reads as broken. That was right
  for the controls and wrong for the board. In a 1280x800 tab — the only shape
  the extension is seen in — the board on `starter-050` came out about 331 dp
  between two bands of empty paper each wider than the board, and the column's
  keys were the only thing on the screen at a comfortable size.
- **Decision:**
  - **One column, one width.** The header plaque, the hint and the whole
    console share `courierColumnWidth` (640 dp), or the window's width when it
    is narrower. Nothing in them scales: key heights, labels, slots and insets
    are the phone's.
  - **Two arrangements.** *Vertical* is the screen as it was: the column
    centred, the board in the height left between the hint and the console.
    *Horizontal* stands the column and the board side by side — the header at
    the top of the column, the console at its foot, the board with a 12 dp
    gutter all round — and centres the two in the window as one group.
  - **The rule.** Both boards are measured: the box the column leaves the board,
    and the window beside the column. Each is given its best quarter turn
    (D-042) under its own ceilings, below. The longer board side wins; a tie
    stays vertical.
  - **Two cell ceilings: 96 dp in the column, 192 dp beside it**
    (`ScreenLayout.maxCell`, `ScreenLayout.maxCellBeside`). The 96 was written
    for a board in the phone column on a tablet, and beside the column it
    would put back the empty paper this change removes. With no ceiling at
    all beside the column, though — as this change was first built — the board
    grew with the window and nothing else did: at 1920x1080 level 50 was a
    1056 dp plate, the column stood at the window's edge, and a hundred dp of
    paper lay between them. The owner asked for a ceiling and for the column
    and the board to be centred together. 192 was chosen from renders of 144,
    160 and 192 at 1366x768, 1920x1080 and 2560x1440:
    - it leaves the laptop windows alone. At 1280x800 and 1366x768 levels 50
      and 5 keep their sizes, and in the whole catalogue only level 9 (3x3,
      at both) and level 1 (3x4, at 1280x800, by 2 dp) are touched. 160 cut
      level 5 by 9% at 1366x768; 144 cut ten levels at 1280x800;
    - at 2560x1440 the two smaller ceilings left a board that looked lost
      beside a column the height of the window;
    - it keeps the art sharp. 192 dp is 384 device px at DPR 2, so the 512 px
      floor is drawn from its own pixels or its mips and is enlarged only
      above DPR 2.67. Uncapped, the first level's cells reached 628 device px
      at 1920x1080 and DPR 2.
  - **And a side ceiling beside the column: 960 dp**
    (`ScreenLayout.maxBoardSideBeside`), five cells at 192 — level 50's plate.
    The cell ceiling alone did not stop a long board. A board seven cells long
    reached the width of a 1920x1080 window before its cells reached 192
    (176 to 179 dp cells): a board 1232 to 1256 dp long, and the column at the
    window's edge or 12 dp from it. That was 17 of the catalogue's 50 levels,
    level 29 among them, and nine more, six cells long, kept only 52 dp of
    paper either side — the column pinned beside a giant board that the owner
    asked not to see. With the side ceiling:
    - at 1920x1080 every level has at least 148 dp of paper either side of the
      group, and at 2560x1440 at least 468;
    - at 1280x800 and 1366x768 nothing changes. The window beside the column
      is under 960 dp both ways there, and every level in the catalogue is
      laid out to the dp as it was with the cell ceiling alone;
    - a board that meets it is as long either way round, so it keeps the way
      it was authored. Level 29 at 1920x1080 is 549x960 dp, tall, where the
      cell ceiling alone turned it wide.

    The comparison takes both boards at their ceilings, and a tie still stays
    vertical. Because the cell ceiling beside the column is twice the
    column's, a board capped beside the column is still bigger than the column
    could hold it; and a board in the column is at most 96 dp a cell, so while
    a board is at most nine cells long it is at most 864 dp there, under the
    960 beside it. So the ceilings change no window's arrangement:
    `screen_layout_test` checks that over some 67,000 pairs of boxes on each
    of six board shapes, up to four by nine, and shows a four-by-ten board
    tying at 960. The catalogue's longest board is seven cells, and
    `board_arrangement_test` fails if a level longer than nine is added.
  - **Centred as one group.** The group is the column, the gutter, the board
    and the gutter after it. Where the board fills the width beside the
    column — level 50 in a 1280x800 tab — the group is the window and the
    column stands at its edge, as before. Where the board stops short of that
    width, held by the window's height or by a ceiling, what is left over is
    shared out either side of the group and never left between the column and
    the board. The gap between them is the 12 dp gutter at every size.
  - **Decided from the column as the level opens.** The level's first layout
    measures the column: the hint's height and the console's own height. Every
    decision after that, a new window size included, is arithmetic on those
    two heights and on the window. The arrangement, and the quarter turn D-051
    holds, are therefore a function of the window, the level's board and the
    column as the level opened, and a window gives one answer for a level
    however it was reached. Holding the last answer until the window changed
    was not enough: the next answer was then taken on the column as it was at
    the resize, so one window could stand either way depending on whether the
    hint happened to be open. Content in the column that changes during play
    (the hint opening, the stuck pointer, a two-line status, the completion
    panel) may shrink a board in the column, as it always could, and cannot
    move the board across the screen or turn it. The heights that matter are
    taken at the full 640 dp, the only column width with room beside it; in a
    window narrower than the column only the turn is in question, and the
    column is measured again when its width changes.
  - **Measured, not forecast** (D-039). How much height the column leaves the
    board is the hint's and the console's height, both content-sized. A render
    object, `GameArrangement`, lays the column out, compares the two boards and
    lays out the winner in the same pass, so no frame is drawn in the
    arrangement that loses. It hands the board exactly its drawn size rather
    than the area around it: a quarter turn of a board that is not square
    always changes that size, so the board is rebuilt the new way round in the
    same pass and never on the player's next key.
  - **The console stays at the foot of the window in both arrangements** — the
    owner's choice of 2026-09-17 — so a hint opening above it moves no key.
    Pulling it up under the hint would close the gap a tall window leaves in
    the column, and would move every key when the stuck pointer appears, which
    is the moment a player is reaching for one.
  - **The column is on the reading side and the board after it** — the
    owner's choice of 2026-09-17 between the two renders. It is one constant,
    `BOARD_ON_LEADING = false` in `lib/game/presentation/game_arrangement.dart`;
    `true` would put the board first. Both mirror in Urdu and Arabic.
  - **The review invitation (D-052)** arrives at the top of the console's
    scrolling part. In the column the console keeps the height it had while the
    invitation shows, so the board does not shrink the moment the level is
    solved. Beside the column the board takes nothing from the console, so the
    console is not held: it grows up from the foot, shows the whole invitation,
    and not one key moves.
- **Measured.** Level 50, `starter-050`, five by five with the procedure row;
  level 5, `starter-005`, four by four; and level 29, `starter-014`, four by
  seven. "Paper" is what lies either side of the centred group:

  | window | before, level 50 | after, level 50 | after, level 5 | after, level 29 |
  | --- | ---: | --- | --- | --- |
  | 1280x800 | ~331 dp, in the column | **616 dp**, beside; paper 0 | **616 dp**; paper 0 | **443x776 dp**; paper 86 |
  | 1366x768 | ~299 dp, in the column | **702 dp**, beside; paper 0 | **702 dp**; paper 0 | **425x744 dp**; paper 138 |
  | 1920x1080 | 480 dp, at the cell ceiling | **960 dp**, beside, at both ceilings; paper 148 | **768 dp**, at the cell ceiling; paper 244 | **549x960 dp**, at the side ceiling; paper 354 |
  | 2560x1440 | 480 dp, at the cell ceiling | **960 dp**, beside, at both ceilings; paper 468 | **768 dp**, at the cell ceiling; paper 564 | **549x960 dp**; paper 674 |
  | 390x844, 360x640 | in the column | unchanged — renders are pixel-identical | unchanged | unchanged |

  At 1x text an 800x600 window stays vertical: 136 dp beside the column loses
  to what the column leaves. At 1.3x text the column leaves less, and the 3x4
  and 4x4 boards go beside it. A 1024x600 window, and phones on their side from
  about 800x360 up, go horizontal, which also removes the console overflow
  master has there (18 px at 800x360, 6 px at 844x390, more at 1.3x text). A
  740x360 phone on its side stays vertical and still overflows by 18 px, as on
  master; at 1.3x text it overflows by 30 px, as on master, except on the 3x4
  and 4x4 boards, which go beside the column.
- **Consequences:**
  - The header is an `AppBar` in the column rather than in the scaffold's
    app-bar slot, which spans the window. It is painted over the hint as the
    scaffold painted it, so the plaque's shadow still falls on the hint's rim.
  - `ScreenLayout.of` and `ConsolePlacement`, the earlier unwired analysis of a
    side console, are superseded and marked so; this rule does not use them.
  - A cell is at most 192 dp anywhere. `docs/ART_SPEC.md` gives artists the
    range. A board seven cells long stops at 960 dp beside the column, so its
    cells stop at 137 dp; one six cells long, at 160.
  - On a large window a long board is no longer turned to its wide side: at
    the side ceiling both ways round are as long, and the tie keeps the level
    as authored (D-042). Every six- and seven-cell board in the catalogue is
    authored tall, so on a 1920x1080 window they stand tall beside the column,
    and in a 1280x800 or 1366x768 tab, as before, whichever way gives the
    bigger board.
  - The store images under `tool/store/` showed the single centred column.
    `tool/store_shots.dart` now draws them in a 1280x800 view at one pixel to
    the dp, where the three game screenshots stand the board beside the
    column, and it fails if one of them does not.
  - `board_arrangement_test` holds the arrangement, the board's size and where
    the column stands at 1280x800, 1366x768, 1920x1080, 2560x1440, 390x844 and
    360x640, for levels 50 and 5, and for level 29 at the two large sizes;
    every board shape beside the column at 1280x800, 1366x768, 1920x1080 and
    2560x1440 — on the laptop windows at the size the cell ceiling alone gives
    it, on the large ones with at least 148 and 468 dp of paper and the same
    on both sides; that no level is too long for the side ceiling to leave the
    arrangements alone; no overflow at 1024x600, 800x600 and 844x390 on every
    board shape; the mirroring in Urdu with either side, exactly to the dp in
    a 1920x1080 window; the first level's coach arrow on each asked key beside
    the board (D-066); and the hold. A long hint is opened in a window where
    the column as it is then would put the board beside it (a copy of the
    level with the hint pinned open does stand there), a run fails, and a
    one dp resize still stands where opening that window afresh stands. A
    three-by-six board widened by 10 dp in a tall window is not turned at the
    next key. `review_invitation_screen_test` holds the invitation beside the
    board at 1280x800: shown whole, no key moved, the board untouched.
- **Revisit if:** a window near the line is reported to feel wrong (a margin in
  the comparison is the knob, not a threshold on the window); the board on a
  large window is reported too big or too small (`ScreenLayout.maxCellBeside`
  and `ScreenLayout.maxBoardSideBeside`; re-render 1280x800 and 1366x768 too,
  which they must leave alone, keep the cell ceiling above 96 and the side
  ceiling above 96 times the longest board, or the ceilings start deciding
  arrangements); a level longer than nine cells is added
  (`board_arrangement_test` fails first); or a third program row makes the
  console tall enough that a common laptop window changes arrangement — the
  rule will handle it, but it will be a visible change.

## D-071

**What the game sends is disclosed as it is sent: the day count stays and is
named, the hosts are named, and the store listing and the About screen each say
so. The store's in-product disclosure with consent before collection is not met
and is left to the owner.**

- **Date:** 2026-09-17
- **Status:** accepted — the owner's six decisions of 2026-09-17, and, later
  that day, option A of "What this does not settle" (see the note at the end
  of this entry). The
  disclosure (1 to 4) lands first; the change to what is collected (5) lands
  after it is live, as D-068 requires. Both have: #69 carried 1 to 4, and #68
  carried 5 once #69's page was live, adding to that page, in the same merge,
  that a copy unlocked for testing sends no reports at all.
- **Context:** the privacy page was read against the code before the extension
  goes to the Chrome Web Store, and against the store's own policy pages
  (developer.chrome.com/docs/webstore/program-policies, fetched with `curl` on
  2026-09-17). It fell short in four places:
  - `opened` carries `levels_open`, and the page never said so. It is 25 on the
    first day plus one per calendar day since the first visit, up to the
    catalogue (50), or the whole catalogue when unlocked for testing
    (`AccessClock.unlockedCount`). Meanwhile the page said the first-open date
    "is never sent anywhere". The date is not sent; a number that gives the
    date back, roughly, from the hour the report arrives, is.
  - It said there was "no third party to hand it to". The reports go to our
    code on Render, and Render runs every service behind Cloudflare's DDoS
    protection (the provider's DDoS-protection documentation, fetched 2026-09-17), whatever
    the proxy setting on our own DNS record. Both providers carry the
    connection and see the address it comes from.
  - The Limited Use policy asks for an affirmative statement, on a website that
    belongs to the extension, that the use of the data complies with it
    (program-policies/limited-use, last updated 2022-11-01). There was none.
  - The Disclosure Requirements ask a product that handles user data to
    disclose prominently, before installation, what it collects and how it is
    used (program-policies/disclosure-requirements, last updated 2022-11-01).
    The listing said progress "never leaves" the device and nothing about the
    counts, and the game said nothing at all.

  Separately, a report could not be told apart by where it came from: the test
  site, `?open=all` sessions included, and the extension all land in one file.
- **Decision:**
  1. **`levels_open` stays, and is disclosed**, with its meaning: the first-day
     allowance plus a day each, capped, and so a count of days in disguise.
  2. **The hosting is described as it is.** The reports go to our own code on
     Render, a hosting provider, behind Cloudflare's network. Those providers
     handle the connection and so technically see the requesting IP address in
     transit; we do not store IP addresses; nothing is sold, shared or handed to
     anyone for their own use.
  3. **The privacy page carries the Limited Use statement**: the use of
     information received from the Courier Bot extension adheres to the Chrome
     Web Store User Data Policy, including the Limited Use requirements. The
     policy's example sentence is written for Google APIs; this is it adapted
     to the extension.
  4. **Disclosure before install and in the About screen**: a paragraph in the
     listing's detailed description, and a line under Privacy on the About
     screen, in all 13 languages. This is disclosure, not the store's
     in-product disclosure with consent before collection; see "What this does
     not settle".
  5. **The data is separated by surface, and the test mode sends nothing.**
     Every report carries `surface`, `web` or `extension`, with `android`
     accepted for the Android build to come; while the web test mode
     `?open=all` is active, no report is sent at all. This is a change to what
     is collected, so under D-068 it merges only after the disclosure is live.
  6. **No promo video**, unless the dashboard refuses to submit without one.
- **Why `levels_open` is kept rather than dropped.** It is the only thing that
  tells "people stop at level 26" apart from "level 26 had not opened for most
  of them", and `tool/events_report.py` builds its "opens with it open" column
  from it. Without it the drop-off curve past the first-day allowance cannot be
  read, and D-064 made that curve the project's only instrument. What it
  reveals is bounded, and the page says so: roughly when that browser first
  opened the game, for 25 days at most, shared by every browser that started on
  the same day, which groups `opened` reports for up to 25 days and can single
  out one browser's visits when a day's cohort is one. It says nothing of who,
  and the other three reports carry nothing that groups them. Counting the
  different first days gives a lower bound on how many browsers play, and no
  more; the page says that too.
- **Why the page already names `surface`.** D-068's order: a page that
  describes a switch not yet thrown over-declares, which is the safe direction,
  so the page lists the field now and says that builds from before it do not
  send it. The collection change then lands without the page having to move
  with it. The reverse order would ship builds sending a field the page did not
  name.
- **Why the test mode's silence is not on the page yet.** It is not true until
  the collection change ships, and a promise to send *less* is one the page can
  add on the day it becomes true. Leaving it out under-promises; writing it now
  would be false for as long as the change is unmerged.
- **The in-game line is unconditional.** It says the game sends counts in every
  build, including one packed without an endpoint that sends nothing: the same
  over-declaring direction as the page ("if this build has measurement
  enabled").
- **The line is shown where the privacy page cannot be opened.** The About
  screen used to leave Privacy out wherever no link can open, which is
  everywhere but the web today. The row now stands still there, with its line,
  as the address row already did: the disclosure is owed wherever the game can
  report, and an Android build given an endpoint would.
- **One sentence beyond the six.** The page now also names GitHub Pages as the
  website's host, and says that GitHub logs the IP address of every visit to
  the website for security, under its own privacy statement
  (docs.github.com/en/pages/getting-started-with-github-pages/what-is-github-pages,
  "Data collection", fetched 2026-09-17). GitHub serves the site directly,
  so GitHub is not only a carrier in transit, as Render and Cloudflare are for
  the reports. The page used to say the game
  loads nothing "from anyone else's server", which was true of the files and
  not of who serves them.
- **What the store is told.** User activity, and no other data category;
  Location is not ticked, because the only thing near it is the IP address,
  which the providers see in transit and our service receives and does not
  keep. The dashboard's own description of Location gives IP address as an
  example (second-hand, to be confirmed in the dashboard), so that row says to
  tick Location if the wording at submission covers an address received and
  not kept, after taking location out of the page's "What is never collected"
  list. The reasons for each category, and for each of the three
  certifications, were kept with the store listing copy (not in the public
  copy).
- **What this does not settle: the store's in-product disclosure and
  consent.** The Disclosure Requirements ask a product that handles user data
  to disclose prominently and obtain affirmative and informed consent
  (program-policies/disclosure-requirements, last updated 2022-11-01). The User
  Data FAQ is more specific (developer.chrome.com/docs/webstore/program-policies/user-data-faq,
  item 10, "How do I satisfy the prominent disclosure requirement?", fetched
  with `curl` on 2026-09-17). It asks for three things: the disclosure is inside
  the product's user interface; the user sees it before agreeing and agrees by
  a specific action; and that happens before any data is collected. It also
  says a disclosure in the Chrome Web Store description does not count.
  Ticking User activity declares that the extension handles user data, so this
  applies. **Decision 4 meets none of the three.** The About line sits on a
  secondary screen the player has to open, asks for no agreement, and cannot
  be seen before the first report: `lib/main.dart` sends `opened` before
  `runApp`, so it goes before any screen is drawn. The listing paragraph is
  store copy, which the FAQ names as not enough. The same FAQ says a
  discrepancy between the dashboard answers, the privacy policy and what the
  item does can lead to the suspension of all of a publisher's items. This
  stays a submission blocker until the owner chooses:
  - **Option A:** a first-run notice with an explicit OK, and no report of any
    kind until it has been accepted, the choice kept on the device. That
    changes what is collected and when, so the privacy page describes it first
    (D-068).
  - **Option B:** submit without it, knowingly accepting the risk that a
    reviewer reads the anonymous counts as needing consent, and record that
    here as a decision.

  Nothing here is legal advice.
- **Consequences:**
  - `web/legal/privacy.html` lists every property each report carries as the
    code sends it, and says what `levels_open` allows: grouping the `opened`
    reports of browsers that started on the same day. It also lists everything
    the game keeps on the device, not only progress and the first-open date
    (the User Data FAQ, item 3, asks for that too).
    `test/analytics/privacy_page_describes_what_is_sent_test.dart` holds the
    page to the code: every failure reason `SimulationOutcome` can report, the
    first-day allowance, the full game's and the demo's sizes, and the Limited
    Use sentence. A catalogue that grows fails that test until the page says
    so.
  - The store listing's detailed description gains a paragraph.
  - `aboutPrivacyCounts` is new in `tool/l10n/ui_strings.py` and all twelve
    translations. Six of its Chinese characters and five of its Japanese ones
    were not in the bundled faces, so Noto Sans SC and Noto Sans JP were re-cut
    (`tool/l10n/pack_fonts.py --check` failed until they were).
  - `web/legal/` is outside the list of paths that skip the deploy, so merging
    the disclosure publishes the page. "Live" in decision 5 means that deploy
    has finished and the site's `legal/privacy.html` shows it.
- **Revisit if:** the dashboard refuses to submit without a video (6); the
  dashboard's own description of a data category takes in something the
  reports carry, in which case tick it — Location included, if its wording
  covers an IP address that is received and not kept; the hosting plan
  changes to one that keeps HTTP request logs with the client IP, and the page
  has to say so first; the owner chooses between options A and B above; any report gains or
  loses a field (D-068: both documents first); or the Android build ships,
  when `android` stops being a reservation and Google Play's Data safety form
  needs its own answers.
- **Note, 2026-09-17, later the same day: consent is settled — option A, the
  owner's option 1.** The Chrome extension asks before it sends anything; the
  website does not change. Built in #72, which also carried the privacy page's
  sentence, as D-068 asks: the change makes the extension send less, so the
  page and the code landing in one merge cannot leave the page promising less
  than a build does.
  - **Who asks.** `Reporting.asksFirst` in `lib/analytics/reporting.dart` names
    the surfaces that ask: `extension`, and no other. `web` sends `opened` as
    it opens and reads nothing from the device for this, exactly as before.
    `android` does not ask yet. Every surface's reports already pass one gate,
    so an Android build that has to ask changes its arm and nothing else, and
    a surface added to `ReportSurface` does not compile until it has one.
  - **The gate.** `Reporting.openSession` builds the one `Analytics` a session
    has, and in a build that asks it passes nothing until the answer is Allow,
    `opened` included. Reports from before an Allow are dropped, not queued.
    `opened` goes once, the moment the answer becomes Allow — on the card, on
    the About screen, or at launch when an earlier session kept Allow — and
    not again if the counts are turned off and on in the same session. No
    thanks sends nothing, ever, until the player turns the counts on. `main`
    hands `openSession` the store rather than an answer, so it cannot pass an
    Allow; `test/analytics/reporting_test.dart` holds `main` to that, and fails
    if any file in `lib/` but `reporting.dart` builds an `HttpAnalytics`, or
    any but `http_analytics.dart` imports the HTTP package.
  - **Where it asks.** A card at the top of the level list. The game opens on
    the level list, never straight into the guided first level, so the card is
    the first thing the extension shows and never covers the lesson (D-066).
    It says, in plain words and the player's language, what is sent (which
    levels are started, finished or failed, and how many are open — the last
    added to the owner's wording because `opened` carries it and the listing
    already says it), why ("They help find the levels that are unclear"),
    that nothing in it says who they are, and that "nothing is sent unless you
    allow it" — the listing's words, and not "until you choose", which reads as
    if No thanks would start the sending too; a Privacy link opens the packed
    `legal/privacy.html`; and two keys, No thanks and Allow. It is not a
    dialog and blocks nothing: every level opens with it showing, and it goes
    when answered.
  - **The two answers are the same key**, maple, side by side, neither blue.
    A consent that pushes one answer is not the player's choice, and AGENTS.md
    forbids experimenting with privacy choices. The key is the review
    invitation's, moved to `lib/theme/compact_key.dart` so both use one.
  - **The answer** is kept under `courier_bot_counts_consent_v1`, not in
    `ProgressState`, for `AccessClock`'s reason. Every failure falls towards
    asking again: a value that cannot be read, or that this build never
    wrote, is no answer, and an answer whose write fails holds for the session
    that gave it and is asked again at the next launch.
  - **Changing it.** A row on the extension's About screen, under Privacy:
    **Anonymous counts: On / Off**, a switch to a screen reader, a Tab stop
    with D-069's ring, Enter and Space both press it. Decision 4's line moves
    from under Privacy into that row, where it shows only while the counts are
    on, because in the extension it is only true then; off reads "The game
    sends nothing. Turn this on to send a few anonymous counts that help find
    unclear levels." Pressing Off is an Allow and can come before the card is
    read, so the row says what it would start before it is pressed. In Arabic
    and Urdu the switch's mark is turned round, knob at the left when on, as
    Flutter's `Switch` draws it. The website's About screen is unchanged.
  - **The card asks whether or not the package has an endpoint**, and whether
    or not the calendar was skipped. The question is the same and an Allow
    then sends nothing, which over-declares, the safe direction (D-068), and
    means a reviewer sees the card on every package.
  - **Keyboard.** The card's link and keys are Tab stops between the header's
    icons and level 1, in reading order in both directions. Answering from
    the keyboard takes the card away with the key that was pressed, so the
    focus is handed on to level 1 rather than back to the top of the list
    (D-069's rule for a key that goes away).
  - **Strings.** Seven new keys in all 13 languages (`consentTitle`,
    `consentBody`, `consentAllow`, `consentDecline`, `aboutCountsOn`,
    `aboutCountsOff`, `aboutCountsOffDetail`); thirteen Japanese and fifteen
    Chinese characters were not in the bundled faces, so Noto Sans JP and SC
    were re-cut.
  - **What it costs.** The extension's rows now count the players who allowed,
    not the installs. Players who say No thanks or never answer are invisible,
    so the extension's drop-off curve describes a self-selected group, and
    `opened` rows undercount launches by an unknown share. The website's curve
    is unchanged, and the two stay apart by `surface`.
  - **Revisit if:** the Android build ships with an endpoint, and Play's
    policy or the owner wants it to ask (change its arm in `asksFirst`, and the
    privacy page's sentence with it); so few extension players allow that its
    curve cannot be read; or a store reviewer asks for different words or a
    different place.

## D-072

**The icon is the robot the board draws, not a simplification of him. The last
primitive in the project goes.**

- **Date:** 2026-09-28
- **Status:** accepted — the owner, on seeing the store listing's icon beside
  the game: "от примитивов мы уже давно отказались".
- **Context:** `tool/make_icons.dart` built the icon out of rounded rectangles,
  and said why in its own header: at 16px the in-game art would be mush. That
  was written on 2026-09-01. **D-030 was taken on 2026-09-04**, and it is the
  decision that made the board illustrated; when the icon's argument was
  written the project shipped no images at all, so the claim was a guess and
  could not have been anything else. Nobody went back to it, and the mark
  outlived its reason by three weeks and twenty-eight sprites.
  The owner also read the mark as upside down. It was not, strictly: it matched
  the sheet, which draws the robot facing north because north is the facing the
  board rotates from. But an icon has no heading to express, and a robot whose
  red bumper sits above his eyes reads as a cap rather than a face.
- **Decision:** the icon is drawn from `assets/art/robot/robot-mips.png`, the
  sheet the game itself loads, turned a half-turn so he faces the player: eyes
  low, bumper below them, as he looks driving south. `BoardSprites.robot` picks
  the mip for each icon size exactly as the board does.
  **The crossbars come from the painter**, because that is where D-030 keeps
  anything that moves: the sheet has bare rubber where the treads run, and an
  icon composed from it alone is a robot with blank tracks. That was the first
  attempt, and the owner caught it — "а где перекладины гусениц?".
  `BoardPainter.paintTreadBars` is public for this, and it is the same code the
  board runs, at rest.
- **Consequences:** the icon cannot drift from the game: a re-skin or a new
  robot moves it, and so does a change to the treads. It also cannot be edited
  by hand — `flutter test --update-goldens tool/make_icons.dart` is the only
  way to make one. At 16px it is coarser than a purpose-drawn mark would be;
  measured beside the mark it replaced, it is no worse, and it is the machine
  the player meets. Seven files are regenerated: 16, 32, 48, 128, 192, 512 and
  the maskable 512, which keeps its wider safe area.
- **Reversal trigger:** an icon that cannot be told from another extension's at
  16px in a crowded toolbar, or store feedback that the listing icon reads
  poorly at the size the store actually draws it. The answer then is a drawn
  mark **derived from** this art, not a return to primitives.

## D-073

**Every status sentence a player can reach stands on one line at the normal
text size in the narrowest column the game supports. The console's growth is
measured from one status line, and the translations are what keep that true: a
test holds them to the slot they are drawn in. Nothing is reserved off the
board for a sentence that wraps.**

- **Date:** 2026-09-28
- **Status:** proposed — decided under the owner's "доделай" on #67's open
  question 6, which asked for a decision rather than a documented question.
  "Finish it" is an instruction to decide, not acceptance of the decision: the
  owner has not seen what the reworded sentences read like. Flip to accepted
  when they answer.
- **Context:** `_GameScreenState._consoleGrowth` adds the status line's extra
  height to the console's cap out of the board's spare room. It is measured
  from *one* line held to the 1.95 em strut, and it reads the theme and the
  text scaler and nothing else — not the sentence, not the column width, not
  the session. `_Label` is the half that does know: it measures the sentence at
  the width it is given and drops the strut when it does not fit, so the drawn
  status height is state-dependent while the room granted for it is not.
  Measured on a 360×640 phone at the normal text size, in Urdu, **three**
  reachable sentences overflowed their slot, not the one the review found:
  "section is full" for MAIN by 9.1dp and for P1 by 17.6, and the stopped-run
  sentence by 19.8. Each took the pinned status from 27.0dp to 70.0 — 43.0dp —
  and where that 43 lands depends on the window, which #67 did not say:
  - **Console at its cap (360×640).** The cap is a function of the theme, so it
    does not move. The scrolling part of the console loses the 43dp and the pad
    drops with it: on levels 29 and 50 the Forward key's name went from 6.3dp
    inside the view to 36.7 below it.
  - **Console under its cap (360×800, a common Android size).** The console is
    content-sized, so it grew 468.0 to 511.0 and **the board shrank mid-play**:
    level 50's cells 39.0 to 30.4dp, level 29's 48.8 to 38.0, while the player
    was editing. A board changing size under a player's hands is the thing the
    console's own comment says is not worth paying for.
  - **390×844 and wider, and 640×1400.** The sentence fits; nothing moves.
- **Decision:** the sentences are reworded to a measured width budget, and a
  test holds every reachable status sentence to it. The budget is the slot the
  sentence is drawn in: 293.0dp on a 360dp column, and 291.0dp for the
  section-full sentence, whose row carries the 20dp rail icon where every other
  state carries an 18dp one. Two Urdu strings change in
  `tool/l10n/translations/ur.py` — `sectionFull` (243.9 / 252.4dp against 291.0,
  a 38.6dp margin at its worst) and `statusPausedStopped` (272.9 against 293.0,
  20.1dp). `lib/` keeps the behaviour it had: no change to `_consoleGrowth`,
  `_Label`, the 1.95 em strut or the `full` branch's icon.
- **Why the translation and not the layout.** Every layout lever was measured
  and each one costs more than it buys:
  - *Reserve two lines up front* (`_consoleGrowth` → 49.98dp). On a 360×640
    phone `spare` is 28.0dp and 24.28 of it is already granted, so it buys
    3.7dp for 3.7dp of board on every level in every state, and at 130% `spare`
    is negative and it grants nothing at all.
  - *Recompute the growth from the live sentence.* The cap would then move
    during play, which the arrangement forbids by design so that the cap and
    every key stay put when the hint opens; and because the cap feeds the
    planning box it could re-decide the board's quarter turn mid-edit (D-039).
  - *Clip, ellipsise or scroll the status.* The sentence that overflowed did so
    by 9.1dp of 300.1, so an ellipsis eats several words of the one message that
    says why the keys stopped working.
  - *A ceiling on the console at its opening height.* After the rewording its
    benefit at the normal text size is 0.0dp on all five windows measured. It
    is named as the reversal path instead.
- **Why the 20dp icon stays.** Narrowing the `full` branch's icon to 18 would
  recover 2.0dp for free, but the paragraph sits in an `Expanded`, so a Row
  child is given a tight width: the English paragraph's width would change by
  2dp and its glyphs would be laid out somewhere else. Two pixels of English.
- **What is not fixed here, and is not Urdu's.** Above the normal text size the
  status is two lines in the *default* state in both languages — of the
  reachable sentences, two Urdu and eight English wrap at 110% on a 360dp
  phone, and nine of each at 130% — so there is no state change left to hold
  and the layout is not taught about wrapping. English's own stopped, blocked,
  objective-not-met, carried-in-loop and section-full-P1 sentences wrap at
  360×640 at the normal size too and cost its console 20dp; that is master's
  behaviour and #67's no-pixel rule forbids touching it here. Filed, not fixed.
- **Also corrected against measurement.** #67 and `docs/VISUAL_DESIGN.md` said
  a one-line status "is what the console shows in every state but one". That is
  a normal-text-size statement about three sentences, not one. And
  `statusDemo`, which VISUAL_DESIGN said wraps everywhere, is unreachable in
  the shipped app: `GameSession.playDemo` has no caller under `lib/` and
  `showDemo` only sets the coaching flag (D-066). It is excluded from the
  budget and said to be.
- **Consequences.** Filling MAIN moves no key and no board by half a dp, in
  either language, on either window. A translator now has a length contract on
  thirteen sentences in one language, enforced by a test that names the
  offender and its overflow in dp. Nothing was taken off the board: the board,
  the console and every key foot are byte-identical to #67 before this change
  in every state that already fitted.
- **Reversal trigger:** a status sentence a translator cannot say inside the
  budget. Then the console gains a ceiling at the height it opened with, so a
  wrapped status always comes out of the part of the console that scrolls and
  never out of the board, and the board stops paying for what the console says.

## D-074

**A board in the column keeps 20 dp a cell while the level stands as it opened.
The instruction band stops being unbounded and the board stops being the
remainder: a pinned instruction that will not stand above the floor shows the
folded row the other 48 levels show, and one tap gives back today's screen
exactly. No sheet, no scroll, no ellipsis, no new string.**

- **Date:** 2026-09-28
- **Status:** proposed — decided under the owner's "доделай" on #67's open
  question 7, which asked for a decision rather than a documented question.
  "Finish it" is an instruction to decide, not acceptance of the decision, and
  this one changes what the first screen of the game looks like. A render of
  both pinned levels in Urdu at 100%, 115% and 130%, folded and opened, was put
  in front of the owner on 2026-09-29; flip to accepted when they answer.
- **Context:** in `RenderGameArrangement.performLayout` the instruction band was
  laid out at `BoxConstraints(minWidth: column, maxWidth: column)` with **no
  maxHeight**. Whatever it returned was subtracted from the window, the console
  then took up to its cap, and the board was handed `max(0, underHint -
  console.height)`. The board was the remainder term, and there was no floor
  under it anywhere at runtime: `ScreenLayout.boardIn` clamps the cell at
  `max(0.0, ...)`, the board is laid out `BoxConstraints.tight`, and `BoardView`
  paints a `CustomPaint(size: Size.infinite)` with no assert and no minimum, so
  a board squeezed to nothing shrank in silence. `boardKeeps` was never a floor:
  it only limits how much of Urdu's taller bar and status line may be bought by
  *raising* the console's cap, and on level 1 at 130% that term is negative and
  the mechanism is inert. The only limit on the band was
  `_ObjectivePanel.maxLines = 4`, a limit in *lines* at the current line height,
  so its cost scaled with both the text size and the face.

  On the two levels whose instruction is pinned open (D-027, D-066) that left,
  on a 360×640 phone at 130% text in Urdu, **level 1 at 11.3 dp a cell and level
  2 at 19.0** — on the first screen a new player sees. Level 1's lesson is
  taught by watching the parcel leave the floor and land on the dock (D-060), so
  at 11 dp the lesson's own evidence is invisible.
- **Decision:** `GameArrangement` gains `boardFloor` (dp a cell; 0 keeps the old
  remainder behaviour) and `hintKeeps` (the folded band's height, which the
  floor may never squeeze it under). The band is laid out at
  `inColumn(max(hintKeeps, below - min(opened.console, stackedCap) -
  _floorReserve(column)))`. The console term is the column **as the level
  opened**, so nothing the player does in the console can fold the manual under
  their hands, and it is the same cap the console is then laid out with, so
  what is reserved is what the board is handed. When a pinned instruction will
  not stand in that room, `_ObjectivePanel` shows its folded row, and the row
  is tappable in both directions.

  `_floorReserve(width)` is the height the floor needs, or 0 where no height
  buys it. The cell is the smaller of what the width and the height allow and
  the board may stand either way round, so it is the least height of the
  orientations the column is wide enough for. `boardFloor * min(columns, rows)`
  would do for the two levels that reach the floor today — 3x4 and 4x4 in a 360
  dp column, where the height binds — and would take room off the band for a
  3x20 board that no height can deliver.

  **The ceiling is offered only where the board stands in the column.** The
  arrangement is decided first, on the band's *natural* height, so the fold can
  move neither the arrangement nor the quarter turn; then the band is laid out
  for the window that was chosen. Beside the column the board takes nothing out
  of the column's height, so a ceiling there hides a manual and buys the board
  exactly nothing — measured on an 844x390 window, level 1 is 60.0 dp a cell
  and level 2 45.0, folded or not, at every text size. The rule is about a
  board in the column, and so now is the mechanism.
- **Why 20.** Measured over all 50 levels on a 360×640 phone at 100%, 115% and
  130% text: every level but the two pinned ones already opens at 20.6 dp a cell
  or more. 20 is the number this branch already publishes for 100%
  (`nastaliq_lines_test.dart`), now true at every text size. It is also below
  every other script's worst pinned cell — English and Hindi 23.3, Arabic 27.0 —
  so the floor never asks the board to be larger than an English reader's on the
  same screen. 24 was tried and rejected: it fires on level 2 at 115% for no
  gain, and leaves eight levels 0.2 dp short of their own rule, so the rule
  could not be stated as a floor at all.
- **Why the folded row rather than a scroll, a sheet or an ellipsis.** The
  folded row is a surface the owner has already approved and every other level
  already uses, so nothing new has to be designed or seen. A two-line budget
  with the rest scrolling would be the first hidden text in the game, on the
  screen D-066 built to teach; a bottom sheet is a new surface that fires on
  most levels at 130%; and an ellipsis was the premise that turned out to be
  false — **nothing is truncated**: over all 50 levels at 360x640 at 100%, 115%
  and 130% text, hint folded and open, 0 of 590 paragraphs are cut, in Urdu or
  in English. Urdu reaches three lines at most, and level 1's instruction is
  three, not four. (D-039's table implied English level 1 was already at the
  four-line clamp at 100% text; measured, it is three.)
  `docs/VISUAL_DESIGN.md`'s "four nastaliq lines at 130% fill the column" was
  wrong and is corrected.
- **Why the fold is gated on the face** (`CourierTheme.linesFromFace`) rather
  than on the measurement alone. 20 fires on nothing else in the four locales
  measured, but ten more ship. Gated, every other script is provably still;
  extending it later is one word and a control run.
- **An opened hint keeps no floor.** It is the player's choice and takes the
  room it needs, as it does in every language. Its worst cell over the
  catalogue is recorded rather than enforced: 7.7 dp at 100% (levels 48, 49 and
  50), 6.7 at 115% (16, 32, 34) and 5.0 at 130% (11, 16, 26, 28, 32 and 34),
  replacing the 5.5 dp placeholder that recorded neither today's worst nor a
  size anyone had accepted.
- **Consequences.** Level 1 opens at 49.0 dp a cell at 130% against master's
  48.3 and English's 57.3, and level 2 at 35.8 against master's 27.0 and
  English's 23.3 -- so both pinned levels now open on a larger board than
  master gave them. The band goes 170.0 → 57.0 and 124.0 → 57.0; the console
  and every key foot are unchanged. **Exactly two rows change in the 296 Urdu
  rows at 360×640** — all 50 levels at 100%, 115% and 130% text, band as
  opened and opened — and the 288 English, Arabic and Hindi rows measured over
  levels 1, 2, 10, 29 and 50 at 360×640, 390×844, 844×390 and 1280×800, at all
  three text sizes, in both states, are byte-identical to the tree before this
  change. The two landscape windows are there because the branch's own control
  table had none, and both defects the beside-the-column arrangement carried
  were invisible without them.
- **What 115% costs, and why it is not fixed here.** The floor is a floor, so
  it fires only under 20 dp a cell, and at 115% it does not fire: on a 360×640
  phone in Urdu level 1 opens at **24.3 dp** a cell on a three-line band and
  level 2 at **22.0**, against English's 62.3 and 25.5. Those are the worst
  cells this branch leaves anywhere, and they are *worse than the same levels
  at 130%*, where the fold does fire and buys 49.0 and 35.8. On a phone with
  ordinary system bars in the way (48 dp top, 24 bottom) level 1 at 115% is
  **20.3 dp** on a 360×700 window — 0.3 above the floor — and on 360×640 the
  bar grows 94 → 142 dp and it folds instead, at 48.7.

  Raising the floor would catch it, and 24 was rejected above for firing on
  level 2 at 115% "for no gain" — which was argued against a 24.3 dp cell and
  now has to be argued against 20.3. It is not re-argued here, because raising
  it means showing the folded row at a text size far more people use, and that
  is a change to the first screen of the game that the owner has not seen. It
  is recorded, rendered and left open. **What would reverse it:** the owner
  looking at the 115% render and saying the board is too small, or a measured
  cell under 20 dp at 115% on a window the game supports.
- **What is now honest that was not.** `_roomToOpenHint` reserved room on levels
  1 and 2 for an opening that could not happen. A pinned instruction can now
  open, so that reservation stops being a double count; it is left unchanged.
- **What it costs the console beside the column.** Not folding on an 844×390
  window leaves the band its two nastaliq lines, and the console pays: in Urdu
  at 130% on level 1 the first key row sits 97 dp under the run row with the
  Forward key's name 83 below it, and at 115% 72 and 56.5. The console scrolls,
  so nothing is unreachable, but a new player at a large text size on a
  landscape phone has to scroll to see what the first key is called. That is
  the price of not hiding a manual to buy a board nothing; it is named here so
  it is not discovered later.
- **What this answers in D-027.** D-027 exempted these two levels because "a
  folded line there is a hidden manual rather than a withheld answer". That is
  still true, and it is why the fold is a last resort and not the default.
  What it did not consider is a screen where showing the manual leaves the
  board too small to read the lesson off — which is the whole point of both
  levels (D-060, D-066). D-027 is amended in part rather than superseded: the
  manual stands open wherever there is room for it, and the folded row
  announces the instruction to a screen reader rather than "hint, hidden",
  because it is a manual being collapsed and not an answer being kept back.
- **Revisit if:** a script whose pinned level opens under 20 dp a cell turns up
  in a control run — then the gate widens from the face to the measurement; or
  the owner gives a number for an opened hint, which the recorded 5.0 is not;
  or the owner answers on the 115% render (above).

## D-075

**The console's one status line says the news before it says the advice. A
verdict from a run, a stepped run's position, a stopped run and a program
waiting on an empty P1 all outrank "this section is full", which is what the
line says when the console has nothing else. Nothing is lost by yielding:
every edit clears the outcome, so the advice returns the moment the player
acts on it.**

- **Date:** 2026-09-29
- **Status:** proposed — reporting a crash as "Main is full" is a defect and
  needed no permission to fix, but *which* sentence the line then carries is
  what the owner sees, and they have not seen it. The re-rendered
  `tool/shots/04-blocked.png` and `04-collision-mid.png` are what to look at.
  Flip to accepted when they answer.
- **Context:** `_StatusLine.build` computed `full` — the edited row has no free
  slot, the player can edit, and the lesson is not asking for Run — and
  returned that sentence before it looked at the outcome at all. The one
  outcome it stood down for was `completed`. So every other verdict was
  suppressed while the row was full: `blocked`, `invalidAction`,
  `carriedInLoop` and `objectiveNotMet`, and with them the paused and stopped
  states, which have no outcome yet and were caught by the same guard.

  That is not an edge case. Since D-026 a level's slots are exactly as long as
  its shortest program, and the catalogue is at that rule without exception:
  **all 50 bundled levels have `instructionLimit + procedureSlots ==
  parCommands`**, 30 of them with no P1 at all. So a program long enough to be
  an answer fills the row being edited on every level in the game, and the
  suppression fired at the one moment a player presses Run.

  Found by looking at the refreshed preview renders, not by a test.
  `tool/shots/04-blocked.png`: a robot nose-first into a brick wall, an impact
  star, a red slot key, and a console reading "Main is full - edit a slot or
  free one up". `tool/shots/09-edge-block.png` showed the correct red
  "Blocked: a wall or the board edge is ahead." only because its MAIN is 4/5.
- **Decision:** the guard names the state the advice is *for* rather than the
  one outcome it will not talk over. The advice is shown only while
  `SessionStatus` is `empty` or `ready` — the two states in which the console
  has nothing of its own to report — and `coachWantsRun` still takes it away
  during the lesson (D-066). `completed` needs no clause of its own any more:
  it is a verdict like the others. The fix removes a special case rather than
  adding one, and `GameSession`, `SessionStatus`, the sentences and the
  layout are untouched.
- **What was rejected.**
  - *Both at once, one after the other in time* — the verdict for a few
    seconds, then the advice. It needs a timer in a widget that has none, the
    line would change under a player who is reading it, and the second
    sentence arrives when nothing has happened. There is already a better
    trigger than a clock: the edit.
  - *Both at once, in one line.* The line's own design forbids it. It was two
    lines once, and the console grew a line the moment a row filled — which is
    what D-073 then had to measure in dp off the board.
  - *The failure wins only while the outcome is "fresh", with freshness
    tracked.* Measured against the code, this is the same rule as the one
    chosen, with extra state to keep it: `_resetPreview` already clears
    `outcome` on every add, insert, replace, delete, clear and reset, and at
    the start of every run. Freshness is not a second fact about the session.
  - *The failure wins always while there is a failure to report* — i.e. gate on
    `outcome == null` alone. This is the chosen rule for outcomes, and stops
    one square short: between two steps of a stepped run there is no outcome
    yet, only a position, and a full row swallowed the step counter too. The
    rule is news before advice, not outcomes before advice.
  - *Leave `objectiveNotMet` to the advice*, on the grounds that "the program
    ran out and you have no more slots" is the useful pair. The player can see
    the row is full — the counter says 5/5 and every slot is drawn filled. What
    they cannot see is why the robot stopped.
- **Consequences.** On a failed run the player is told what failed, in the red
  the outcome already had, with the icon it already had. Two preview shots
  move and no layout does: the sentence that replaces the advice is drawn in
  the same row with an 18dp icon where the advice carries 20dp, which is the
  2dp D-073 already budgets for. The advice keeps every moment in which it is
  the only thing true, including the one the console-height test walks (P1
  filled, MAIN empty). Three states that are not failures — paused, stopped,
  and waiting on an empty P1 — are fixed by the same clause; the first two
  were the same defect wearing different clothes and are held by the same test
  file.
- **What is not decided here.** Whether "MAIN is full" should ever be said at
  the same time as something else, on a console that grew somewhere to put it.
  D-073 measured what a second status line costs the board and the answer was
  43dp; nothing here reopens it.
- **Reversal trigger:** a player who reads the verdict, edits a slot, and is
  surprised to be told the row is full — i.e. evidence that the advice is
  arriving as a reprimand rather than as help. Then the advice moves off the
  status line onto the row's own counter, which is where the fact already
  lives, and the line carries only the run.

## D-076

**The extension's pages carry no inline script, and the packer refuses a build
that has one. Whatever the store receives is run under the store's rules before
it is sent, not after a player reports it.**

- **Date:** 2026-09-29
- **Status:** accepted — a defect, not a choice.
- **Context:** Courier Bot 0.1.2 was published on 2026-09-28 and **did not
  start for anybody**. The owner opened it and got the boot screen's
  "Loading..." for ever. Chrome says why in one line:

  > Executing inline script violates the following Content Security Policy
  > directive `script-src 'self' 'wasm-unsafe-eval'`.

  `web/index.html` carried the boot screen's own 4 KB script inline. An
  extension page runs under the manifest's policy and Manifest V3 has no
  `'unsafe-inline'` to grant, so Chrome refused to run it, nothing called the
  Flutter loader, and the engine never started. **The website was fine
  throughout**, because a page served from GitHub Pages has no such policy —
  and that asymmetry is exactly why nothing caught it. Every check this
  repository had ran against the site or against the bundle's files: the
  packer's own guard looks for a script *fetched from another host*, the tests
  run in `flutter_test`, and the preview renders never load `index.html` at
  all.
- **What it cost:** a day. The item was live, announced with the store link,
  and unusable for anyone who installed it.
- **Decision:** the boot script moves to `web/boot.js`, referenced with a
  `src`, which `'self'` allows. `tool/check_inline_scripts.py` prints every
  inline `<script>` in a built tree and `tool/build_extension.sh` fails the
  build when it prints anything. It reads the **built** pages, because the
  build is what the store receives and a source file can be rewritten by the
  toolchain on the way.
- **Consequences:** a template or a Flutter release that starts inlining the
  bootstrap again fails the build rather than the player. The check is cheap
  and text-only, so it runs on every package. The website gains one more file
  and loses nothing.
- **Reversal trigger:** none foreseeable. If a future Chrome permits hashed
  inline scripts in `extension_pages` and something needs one, the hash goes in
  the manifest and this check learns the exception — it does not go away.
- **What this says about the checks that exist.** The one step that would have
  caught it was written down and skipped: a step of the store submission
  checklist says to load the unzipped package in a check browser and open the
  game. It was skipped because the agent's browser cannot
  install an extension, and the step was left to "the owner's, or it waits for
  the draft upload". **A step that only a person can run is not a check, it is
  a hope.** What replaces it is this: the packer serves nothing, but the policy
  the manifest declares can be applied to a plain HTTP server, and a build
  served under its own CSP either draws the level list or does not. That is
  reproducible without Chrome, and it is how the fix was verified.

## D-077

**The store listing's own traffic is measured by the store, not by the game.
Nothing is added to the extension, nothing is added to the website, and the
privacy page does not change.**

- **Date:** 2026-09-30
- **Status:** accepted — the owner's.
- **Context:** the four events say what happens *inside* the game. They cannot
  say how anybody arrived, because the game only starts reporting once it is
  running.
- **Decision:** read the store's own measurement of its listing page through
  the store dashboard's analytics opt-in. *[Redacted in the public copy: the
  account and property details, and the figures.]*
- **What it does not touch, and this is the whole reason it was acceptable:**
  the extension (no code, no request, no file), the website (no tag: a third
  party on our own pages would make "no trackers" false), and
  `web/legal/privacy.html`, which describes what the game sends and keeps. The
  listing is the store's page, governed by the store's privacy policy.
- **Consequences:** two instruments that never see each other, and cannot be
  joined: there is no identifier on our side to join with.
- **Reversal trigger:** if the opt-in ever starts requiring a tag on our own
  pages, it comes out. The test is unchanged from D-065: our own service for
  what the game sends, and no third party on anything we serve.

---

## D-078

**itch.io is a measuring instrument, not a market. The whole catalogue goes up
free, and it exists to answer one question the project cannot otherwise
answer: did anybody want this. The calendar does not run there.**

- **Date:** 2026-10-09
- **Status:** accepted — the owner's decision: the thing blocking every further
  step is that nobody knows whether the game draws players, so build the
  surface that measures it and launch it as fast as possible.
- **Context:** three weeks after publication the project could see how deep
  players got and almost nothing about how many arrived. The store's own page
  counts (D-077) are coarse and have no referrer; the extension asks before it
  sends (D-071), and the cheapest thing a player can do is never answer; and a
  click into the store is invisible to us. *[Redacted in the public copy: the
  store and announcement figures.]*

  So the project had a depth gauge and no counter. itch.io has the counter: it
  measures its own page on its own server — views, plays, referrers, countries
  — before any question of consent, because it is itch counting itch and needs
  nothing from us. Together the two halves make a funnel neither has alone.
- **Decision**, in three parts:
  - **A fourth surface.** `ReportSurface.itch`, `tool/build_itch.sh`, and the
    name added to the receiver's accepted set. itch traffic must not land in
    the website's curve; the whole point is to read it apart.
  - **All fifty levels, from the first minute.** The accrual (D-023) is a
    retention rule for a copy somebody comes back to — a bookmark, an
    installed extension. itch.io is a shopfront opened once from a link, and
    "come back tomorrow" after twenty-five levels is the one thing that
    audience does not forgive. So the calendar is now a property of the
    surface (`Reporting.calendarApplies`) rather than of the game.
  - **Reporting stays on, and this is the subtle half.** `COURIER_OPEN_ALL`
    and `?open=all` open the same fifty levels and silence the session, because
    a session that skipped the calendar is somebody reviewing the game
    (`Access.calendarSkipped`). A surface whose own rule is "everything open"
    is the opposite case: those are players. `tool/build_itch.sh` refuses both
    switches so one build can never mean both things.
- **A decision rule was written with it**, so that four weeks later would
  produce an answer rather than the same deadlock: page views and plays from
  itch's dashboard against the furthest catalogue position reached from
  `tool/events_report.py --surface itch`, each threshold naming the next
  action (fix the page, fix the opening, fix the middle, or fix distribution).
  *[Redacted in the public copy: the page and donation details.]*
- **Consequences:**
  - `levels_open` is a constant 50 on this surface, so the day cohorts of
    D-071 do not exist there and nothing in an itch report points back to a
    browser at all. That is less inference than the other surfaces allow, not
    more, and `web/legal/privacy.html` now says so;
  - the surface reports without asking, like the website and unlike the
    extension, so the privacy page is the disclosure (D-068) and the itch page
    carries it;
  - the invariant `unlocked == total` implies a silent session is **dead**.
    Ask `Access.calendarSkipped`;
  - a third surface is a third thing to keep in step. A stale build on itch is
    worse than none, which is what `--pwa-strategy=none` is for: a service
    worker inside their iframe would serve the old bundle after an upload
    replaced it;
  - the receiver must be live with `itch` accepted **before** the page is
    public. A name it does not know is refused silently, with a 204 and no
    row, so the receiver is redeployed before the upload;
  - the itch build carries no review invitation: it links to the Chrome Web
    Store listing (D-052), which an itch player has not used.
- **What this does not decide.** Not Steam, not a desktop build, not audio,
  not a gamepad, not a price, not the second half of the catalogue a genre
  audience would need. Those stay closed and this entry does not open them —
  it is the measurement that would tell us whether any of them is worth
  costing.
- **Reversal trigger:** the page comes down if it starts costing more than it
  measures — a third surface drifting out of step with the other two, or
  needing an upload for every release.
