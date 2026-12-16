# AGENTS.md

This file defines the operating rules for AI agents and human contributors working on Courier Bot.

## 1. Mission

Build and publish a small, polished Android logic game. Optimize for a finished, measurable MVP rather than architectural ambition or feature count.

Before changing code, read:

1. `README.md`
2. `docs/PRODUCT.md`
3. `docs/ARCHITECTURE.md`
4. `docs/ANALYTICS.md`
5. `docs/ROADMAP.md`
6. any relevant entry in `docs/DECISIONS.md`

Before changing board art, buttons, panels, plaques or other raised surfaces,
also read `docs/VISUAL_DESIGN.md`, `docs/ART_SPEC.md`, D-041 and
`docs/art/reference/README.md`.

If implementation and documentation disagree, stop and resolve the inconsistency deliberately rather than silently inventing a third direction.

## 2. Scope discipline

The MVP is intentionally narrow.

Do not add any of the following without an explicit product decision:

- multiplayer;
- chat or social graph;
- mandatory registration;
- cloud-save backend;
- custom account system;
- ads;
- subscriptions;
- consumable currencies;
- live-ops infrastructure;
- complex physics;
- 3D rendering;
- user-generated levels;
- achievements/leaderboards;
- server-side purchase verification.

Prefer deleting or postponing a feature over delaying the first complete release.

## 3. Architecture rules

### Game logic

- Keep deterministic game rules in pure Dart whenever practical.
- Rendering must not be the source of truth for gameplay state.
- The same command sequence and level definition must produce the same result.
- Domain logic should be testable without starting Flutter or any rendering.
- Avoid frame-rate-dependent gameplay rules.

### Levels

- Levels are declarative data, not bespoke code.
- New mechanics require schema/versioning consideration.
- Invalid levels must fail validation clearly during development.
- Prefer tooling/tests that can batch-validate every bundled level.
- Stable level IDs must never be reused for different content after release because analytics and saved progress depend on them.

### Persistence

- Gameplay remains usable offline.
- Local progress is accessed through a repository/service abstraction.
- Storage format changes must support migration or safe fallback.
- Paid entitlement must not rely only on an editable local boolean; Google Play remains the authority for restorable purchase ownership.

### Purchases

- MVP paid packs are one-time non-consumable products.
- Purchase code must be isolated behind a service interface.
- Handle pending, successful, failed, cancelled, already-owned, and restore/query flows explicitly.
- A purchase must be acknowledged/finished according to current Google Play Billing requirements.
- Never unlock paid content solely because a purchase UI returned success; follow the billing library's verified purchase state and current platform guidance.
- Re-check official Google Play Billing documentation before implementation and before release.

### Backend

- No backend is the default.
- A backend requires a documented reason in `docs/DECISIONS.md` and must solve a concrete first-release problem.
- Do not introduce Symfony/MySQL merely because the project owner already knows them.

## 4. Analytics is a product requirement

Every material user-facing flow must be measurable, but instrumentation must remain purposeful.

Before adding or renaming an analytics event:

1. Update the event taxonomy in `docs/ANALYTICS.md`.
2. State which product question the event answers.
3. Avoid PII and free-form payloads unless explicitly reviewed.
4. Use stable event/property names.
5. Ensure analytics failure never blocks gameplay.

Analytics implementation must sit behind an application interface so the game is not tightly coupled to one vendor.

Do not emit high-volume events for every animation frame, robot step, pointer movement, or trivial UI interaction. Prefer meaningful lifecycle events and aggregated properties.

## 5. Experimentation and feature flags

The app should be experiment-ready, not experiment-driven before it has enough users.

- UI/UX variants that are plausible experiment candidates should be injectable/configurable rather than deeply hard-coded.
- Keep safe local defaults for every remote/experimental parameter.
- Cached or unavailable feature flags must never make the game unusable offline.
- Variant assignment must be stable for a user/install during an experiment.
- Record experiment exposure only when the user is actually eligible and sees/uses the tested experience.
- Never run an experiment without a written hypothesis, primary metric, guardrail metrics, eligibility rule, and stop/decision rule.
- Do not claim statistical conclusions from the small mandatory Google Play closed-test cohort. Use that stage primarily for qualitative feedback, usability observation, bugs, and obvious funnel problems.
- Do not experiment with purchase ownership correctness, misleading pricing, privacy choices, or anything that could create materially unfair treatment.

## 6. Feedback loop

Qualitative feedback is required alongside event data.

For test releases, preserve a simple path for users to report:

- what they expected;
- what happened;
- level ID or screen;
- device/Android version when relevant;
- screenshot/video if useful;
- whether the issue blocks progress.

Repeated feedback themes should become issues or product hypotheses, not disappear into chat history.

## 7. Privacy and data handling

- Collect the minimum data needed for product decisions and reliability.
- Prefer anonymous analytics for the no-account MVP.
- Do not send email, name, contacts, precise location, advertising identifiers, payment card data, command text typed by users, or other unnecessary personal data to analytics.
- Treat session replay as opt-in/explicitly reviewed functionality; mask sensitive content and verify Play Data Safety/privacy implications before enabling it in production.
- Never commit API secrets, service-account credentials, Play Console keys, keystores, signing passwords, or production tokens.
- All third-party SDKs must be reflected accurately in privacy documentation and Google Play Data Safety declarations.

## 8. Testing rules

A change is not done because it works once on one device.

At minimum:

- pure game rules receive unit tests;
- level parsing/validation receives tests;
- critical widgets/flows receive targeted Flutter tests where valuable;
- purchase code receives test coverage around state transitions and is manually tested with Google Play test tooling;
- persistence is tested across app restart and schema changes;
- analytics event names/properties should be testable without requiring the real analytics network;
- release candidates are tested on at least one physical Android device plus the closed-test device pool.

See `docs/TESTING.md`.

### Visual acceptance

- Treat `docs/art/reference/accepted-floor-board-512.png` as normative for
  floor, joins, frame and screws.
- Compare material at its native source size and at representative phone and
  desktop cell sizes. A chat thumbnail is not a texture measurement.
- Change one visual variable per study. For two variables, render a labelled
  matrix with the unchanged state included as a control.
- Repeated dividers share computed boundaries; never round each item's origin
  and width independently.
- Decode every final PNG from disk before committing it. An in-memory image is
  not proof that the written file is complete.
- When the owner accepts a study, replace the canonical reference, record exact
  parameters, update scalable code/tokens, and remove contradictory prose in
  the same change.

### Documentation checks

`python3 tool/check_docs.py` reads the catalogue, the language list and the
accrual constant out of the code and fails when a present-tense document
disagrees. It runs first in CI because it needs no toolchain. Run it before
opening a pull request that changes level content, adds a language, adds a
document, moves a file under `lib/`, or adds a decision.

It is deliberately narrow — seven checks, each one a mistake this repository has
actually made — and its limits are stated in its own docstring. It is not a
substitute for section 9's rule that documentation is updated when behaviour
changes; it only catches the numbers.

### Cost-aware development validation

During the M1 fun-gate and level-tuning stage:

- use the deployed web build as the default surface for rapid gameplay, comprehension, and layout feedback;
- batch related playtest findings into one focused PR instead of paying for a CI cycle after every tiny edit;
- keep pull-request CI to the smallest confidence-preserving set: dependency resolution, formatting, analyzer, and automated tests;
- **open a pull request as a draft and mark it ready when it is the last step
  before `master`.** `.github/workflows/ci.yml` does not run on a draft, so the
  pushes you make while working cost nothing; marking it ready is what buys the
  run. A pull request opened ready and then pushed to three times pays three
  times for one merge, which is how this rule was arrived at;
- run `python3 tool/check_docs.py` and, where a toolchain is available,
  `dart format` and `flutter test` locally before marking a pull request ready.
  The point of the draft rule is that the paid run is the one that passes;
- do not repeat the same CI workflow on `master` when the reviewed PR contents have already passed;
- a pull request that changes only `docs/`, `server/` or Markdown at the
  repository root skips the Flutter steps in CI — unless one of those changes
  is a `.dart` file or package configuration, which the analyzer reads wherever
  it is. If the web deploy is ever put back on `push`, it ignores the same list
  (`.github/workflows/deploy-web.yml` says how); keep the two the same. After
  changing a repository variable, run the deploy by hand: that is not a push;
- build Android artifacts only through an intentional manual workflow at physical-device checkpoints or release-candidate stages;
- cancel superseded CI and deployment runs when a newer change makes them irrelevant.

Web testing does not replace physical Android validation before a milestone, closed test, billing check, or release.

## 9. Definition of Done

A feature is done when:

- behavior matches the agreed product scope;
- tests cover meaningful logic and pass;
- no new analyzer/linter warnings are introduced;
- offline behavior is considered;
- analytics/feedback impact is considered and documented where applicable;
- privacy/Data Safety implications are considered;
- documentation is updated if behavior, architecture, events, level schema, billing, or release process changed;
- user-facing changes have been manually exercised on the target platform where practical.

## 10. Git workflow

- Default branch: `master`.
- Agent branches: `agent/<short-description>`.
- Keep PRs small and single-purpose.
- Do not mix refactors with product changes unless necessary.
- Prefer squash merge for focused changes unless repository policy later says otherwise.
- PR descriptions must state what changed, how it was tested, analytics/experiment impact, and any release/privacy implications.

### Merging to master

The owner has granted standing permission: **merge finished work to `master`
without asking.** Do not hold a branch waiting for approval to merge, and do not
ask the question again — it has been answered.

In the original repository `master` deployed to the live site on every push
that touched what the site is built from — anything outside the list in
section 8 — so merging was publishing. (In this public copy the deploy is run
by hand.) What that permission covers is the *decision to merge*, not the
standard of the work:

- the full test suite passes on the merge result, not only on the branch;
- the branch is rebased on the current `master` first, so what is tested is what
  lands;
- the work is finished. Half a change on `master` is on the site.

Design changes the owner has not seen are still shown to them. Merging early is
fine; the approval loop is about the design, and it continues after the merge
rather than blocking it.

## 11. Dependency discipline

Before adding a package:

- verify it is maintained and compatible with current Flutter/Android requirements;
- prefer official or widely maintained packages;
- explain why standard Flutter/Dart capabilities are insufficient;
- consider binary size, permissions, privacy, native build complexity, and long-term maintenance;
- do not add a package for a tiny helper function.

## 12. Decision discipline

Record decisions with long-lived consequences in `docs/DECISIONS.md`, including:

- technology/provider choices;
- backend introduction;
- analytics provider;
- purchase verification strategy;
- level format changes;
- major monetization changes;
- privacy-sensitive SDKs;
- scope additions that materially affect the release plan.

A decision entry should contain date, status, context, decision, consequences, and reversal trigger when useful.
