# Testing Strategy

## Goal

Testing should protect the parts of Courier Bot that are expensive to discover manually: deterministic game rules, content validity, progress persistence, purchase state, analytics semantics, and release behavior across Android devices.

The project does not need maximal test coverage. It needs high confidence in the paths that can block a player or lose money/progress.

## Cost-aware development loop

During M1 level and UX playtesting:

1. collect and batch closely related tester findings;
2. implement them in one focused pull request;
3. run formatting, analyzer, and automated tests once on that pull request;
4. merge only after those checks pass;
5. let the `master` deployment build and publish Flutter Web once;
6. verify the changed flow on the live web test environment.

Do not build an APK in routine pull-request CI. Use the manual Android build workflow only when a physical-device checkpoint has a concrete purpose. Release-candidate and platform-specific checks still require Android and are never replaced by Web.

## Test layers

## 1. Pure Dart unit tests

Highest priority.

Cover:

- movement and direction changes;
- collisions/blocked cells;
- context actions;
- objective completion;
- invalid command handling;
- deterministic simulation;
- command limits/scoring if introduced;
- edge/corner cases;
- level parsing and validation;
- progression rules;
- entitlement mapping/application rules;
- analytics event construction where meaningful.

The game simulator should be testable without rendering or network SDKs.

## 1b. Widget and layout tests

Targeted Flutter widget tests cover the flows a player cannot recover from if
they break:

- building a program with the command pad and seeing every allowed slot;
- stepping forward and back through a prepared run;
- a blocked run naming the instruction that failed;
- recording a completion exactly once, however the level was finished;
- laying out at 360x640dp with 1.3x text scaling without overflow;
- standing the board beside the column on a desktop tab and in it on a phone,
  capping its cells and its length and centring it with the column on a large
  window, holding that choice through play, mirroring it in right-to-left
  languages, fitting a phone on its side, and showing the review invitation
  beside the board without moving a key (D-070);
- playing the level list, the About screen and a level from the keyboard
  alone: the Tab order in both arrangements and in Arabic, the ring on the
  focused control and wholly in view below the fold, every game key held to
  its control's state, Enter as a browser sends it, a held `R`, the keyboard
  kept on the blue key through the review invitation and a slow save, and the
  guided first level one live key at a time by its keys and by Tab and Enter
  (D-066, D-069);
- the coach arrow standing still when the platform removes motion.

Layout regressions are cheap to catch here and expensive to catch on a device:
a `RenderFlex` overflow fails the test rather than shipping a striped banner.

## 1c. Visual review previews

`tool/preview_shots.dart` renders representative screens and play states to
`tool/shots/*.png` using the real engine:

```sh
flutter test --update-goldens tool/preview_shots.dart
```

It is a developer tool, deliberately outside `test/` so `flutter test` does not
run it and CI never compares its output — font rasterisation differs between
machines and a pixel comparison would be noise. Use it to review a visual change
before pushing, and regenerate the committed shots only when a change is worth
recording. See `docs/VISUAL_DESIGN.md`.

## 2. Level catalog validation

Every bundled level should be validated automatically.

Checks should eventually include:

- unique stable level IDs;
- valid pack IDs;
- supported schema version;
- dimensions and coordinates in bounds;
- valid start position/direction;
- referenced target/entity IDs exist;
- no impossible duplicate occupancy unless mechanic allows it;
- allowed command set is non-empty;
- tutorial metadata is valid;
- optional solver/reachability check once a solver exists.

A malformed level should fail CI before it can ship.

## 3. Flutter/widget tests

Use selectively for high-value UI behavior:

- command queue editing;
- Run/Stop/Restart state transitions;
- level completion overlay;
- progression unlock UI;
- paid-pack locked/unlocked presentation;
- purchase loading/error states;
- settings persistence;
- experiment variant rendering where relevant.

Avoid brittle tests that assert pixel-perfect implementation details without product value.

## 4. Integration tests

Use for end-to-end flows that cross boundaries:

- launch → level → command entry → run → win → progression saved;
- app restart → progress restored;
- entitlement state → paid pack becomes available;
- billing callback sequence → application entitlement;
- analytics adapter receives expected semantic events;
- remote configuration unavailable → safe local defaults.

External services should be faked in automated tests where possible.

## 5. Google Play Billing tests

Billing requires real platform testing in addition to unit fakes.

Before release, test with current Google Play testing mechanisms/license testers:

- product loads correctly;
- test purchase succeeds;
- cancellation returns to usable UI;
- pending state is handled;
- failed purchase is recoverable;
- already-owned product does not produce duplicate ownership;
- non-consumable cannot be repurchased incorrectly;
- entitlement is restored after reinstall where the test environment permits;
- ownership is re-synchronized after account/device scenarios;
- acknowledgement/completion is performed according to current Billing requirements.

Always re-check current official Google Play Billing test documentation immediately before implementing/releasing the purchase flow.

Official starting point: https://developer.android.com/google/play/billing/test

## 6. Analytics validation

For every release that changes instrumentation:

- verify events arrive from a real test device;
- verify event names exactly match `docs/ANALYTICS.md`;
- verify required properties are populated;
- verify no PII/unwanted payload is captured;
- verify events are not duplicated by lifecycle rebuilds;
- verify offline/provider failure does not block gameplay;
- verify experiment exposure only occurs for actual exposure;
- verify app/content/level versions are interpretable.

Do not trust an analytics dashboard before checking raw/sample events from the release candidate.

## 7. Manual exploratory testing

Manual play remains important because puzzle UX is not reducible to assertions.

At minimum explore:

- fresh install;
- tutorial from zero knowledge;
- intentionally wrong command sequences;
- repeated rapid Run/Restart actions;
- app background/foreground during a level;
- screen rotation behavior if rotation is supported;
- airplane/offline mode;
- low/no network during purchase attempt;
- purchase screen navigation/cancellation;
- reinstall/restore scenarios;
- small and large Android screen sizes;
- interrupted audio/haptics if present.

## 8. Device strategy

During development:

- Android emulator(s) for fast iteration;
- at least one physical Android phone before considering a milestone complete.

Before production:

- use the closed-test cohort to obtain device diversity;
- collect Android version/device model for reproducible technical failures when appropriate;
- prioritize actual problem reports over trying to create an exhaustive device lab for a small MVP.

## Closed-test protocol

The closed test is both a Google Play requirement for applicable new personal accounts and a product-quality stage.

### Tester instructions

Testers should receive a short script:

1. Install/update from the official closed-test track.
2. Play without receiving gameplay instructions from the developer first.
3. Complete at least the tutorial and several levels.
4. Return for another session on another day if practical.
5. Exercise the store/purchase test flow if assigned.
6. Report blockers immediately.
7. Submit short structured feedback.

### Feedback questions

Useful prompts:

- What was confusing in the first five minutes?
- Was any level's goal unclear?
- Did the command interface behave as expected?
- Which moment felt satisfying?
- Which moment felt annoying rather than challenging?
- Did anything look broken or unfinished?
- Would the paid level pack feel like more useful content or an artificial gate?
- What single change would most improve the game?

Do not lead testers toward the answers the developer hopes to hear.

## Release candidate gate

Before a build is promoted to closed testing or production:

- analyzer/linter clean;
- automated tests green;
- all bundled levels validate;
- core loop manually tested on physical Android;
- offline mode checked;
- progress persistence checked;
- purchase states relevant to the track checked;
- analytics sample events verified;
- crash/error reporting initialized and verified if included;
- privacy/Data Safety impact reviewed;
- version/build/content identifiers correct (`test/one_version_number_test.dart`
  holds `appVersion`, `pubspec.yaml` and `extension/manifest.json` to one
  number);
- no secrets or debug-only endpoints/configuration included.

## Regression policy

Any production/blocking bug should receive a regression test when the failure can be captured meaningfully at unit/integration level.

Repeated manual-only bugs are a signal that an abstraction or test seam is missing.
