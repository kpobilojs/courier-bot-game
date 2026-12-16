# Analytics, Feedback, and Experimentation

## Purpose

Courier Bot should be built so product decisions can be based on observed behavior and user feedback rather than intuition alone.

Analytics is not a vanity dashboard. Every tracked event must answer a product, UX, monetization, or reliability question.

## Principles

1. Instrument early enough that the closed test produces useful evidence.
2. Track meaningful lifecycle events, not every tap or animation.
3. Prefer anonymous analytics for the no-account MVP.
4. Never make the core game depend on analytics availability.
5. Keep semantic event names provider-independent.
6. Pair quantitative signals with qualitative feedback.
7. Use experiments only when sample size and duration can support a meaningful conclusion.
8. Treat privacy, SDK behavior, and Google Play Data Safety as release requirements.

## Measurement questions

### Activation

- Do players start the first level?
- Do they complete the first level?
- Do they finish the tutorial sequence?
- How long does time-to-first-win take?

### Progression and difficulty

- Which levels have low completion rates?
- Which levels require unusual numbers of retries?
- Which levels take unusually long?
- Where do sessions commonly end?
- Are players optimizing voluntarily or merely struggling?

### Engagement

- How many levels are completed per session?
- How often do players return once production traffic is sufficient to measure retention?
- How far through the free content do players progress?

### Monetization

- How many activated players view a paid pack?
- How many start a purchase?
- How many purchases succeed, fail, or are cancelled?
- Does ownership restore reliably after reinstall/device change testing?
- Which content state precedes a purchase decision?

### Quality

- Are there crashes or ANRs?
- Are billing errors clustered by device/app version?
- Are save/load failures occurring?
- Are analytics events/schema versions arriving as expected?

### UX and feedback

- Which screens or rules confuse testers?
- What repeated complaints or requests appear?
- Which UI/UX hypotheses are worth controlled experiments?

## Event taxonomy

Event names are semantic contracts. Renaming an event after release breaks longitudinal analysis, so changes should be deliberate.

### Session/app

| Event | Purpose | Key properties |
| --- | --- | --- |
| `game_session_started` | Session denominator | `app_version`, `content_version`, `source` if meaningful |
| `game_session_ended` | Session engagement | `duration_ms`, `levels_started`, `levels_completed` |

Do not duplicate provider auto-captured lifecycle events unless our semantic event adds clear value.

### Tutorial/progression

| Event | Purpose | Key properties |
| --- | --- | --- |
| `level_started` | Progression funnel | `level_id`, `pack_id`, `attempt_number`, `is_tutorial` |
| `level_completed` | Difficulty/activation | `level_id`, `pack_id`, `attempt_number`, `duration_ms`, `command_count`, `par_commands` when defined |
| `level_failed` | Understand failure frequency | `level_id`, `pack_id`, `attempt_number`, `failure_type` |
| `level_restarted` | Friction/difficulty | `level_id`, `pack_id`, `attempt_number` |
| `tutorial_completed` | Activation milestone | `duration_ms`, `levels_completed` |

Avoid emitting one event for every robot step/animation frame. If command-level behavior becomes important, aggregate it into level completion/failure properties or add a specifically justified event later.

### Packs and billing

| Event | Purpose | Key properties |
| --- | --- | --- |
| `pack_viewed` | Paid-content funnel | `pack_id`, `entry_point`, `owned` |
| `purchase_started` | Billing funnel | `pack_id`, `product_id` |
| `purchase_completed` | Conversion | `pack_id`, `product_id`, `purchase_source` |
| `purchase_cancelled` | Funnel loss | `pack_id`, `product_id` |
| `purchase_failed` | Reliability | `pack_id`, `product_id`, `error_category` |
| `entitlement_restored` | Restore reliability | `pack_id`, `source` |

Never send payment-card data, raw purchase tokens, secrets, or unnecessary store payloads to product analytics.

### Feedback

| Event | Purpose | Key properties |
| --- | --- | --- |
| `feedback_prompt_shown` | Prompt reach | `trigger`, `level_id` if relevant |
| `feedback_submitted` | Feedback participation | `trigger`, `feedback_type` |

Free-form feedback text should not automatically be copied into analytics event properties. Store/route it through a deliberately reviewed feedback mechanism.

## Common properties

Where useful, events should carry centrally-added context such as:

- `app_version`;
- `build_number`;
- `content_version`;
- `level_schema_version`;
- `platform`;
- experiment/feature-flag exposure metadata handled consistently by the chosen provider.

Do not add properties merely because they are easy to collect.

## Initial dashboards

The first useful dashboard should be small:

1. Tutorial funnel: session → level 1 start → level 1 complete → tutorial complete.
2. Level difficulty table: starts, completions, completion rate, median attempts, median solve time by `level_id`.
3. Paid pack funnel: `pack_viewed` → `purchase_started` → `purchase_completed`.
4. Reliability: crashes/errors plus `purchase_failed` by app version.
5. Feedback participation and recurring qualitative themes maintained outside raw event charts.

Retention dashboards become meaningful after enough real users exist.

## Product analytics provider

The application must use an internal analytics interface so provider choice is reversible.

### Preferred candidate: PostHog

PostHog is a strong initial candidate because its current Flutter SDK supports Android/iOS/Web product analytics and feature flags, and current documentation also describes Flutter support for mobile session replay and surveys. Anonymous events fit the no-account MVP particularly well.

Current Flutter documentation:

- https://posthog.com/docs/libraries/flutter
- https://posthog.com/docs/libraries/flutter#feature-flags
- https://posthog.com/docs/libraries/flutter#session-replay
- https://posthog.com/docs/libraries/flutter#surveys

A final decision must be added to `docs/DECISIONS.md` before SDK integration.

### Firebase alternative/complement

Firebase Remote Config + Google Analytics can run A/B tests and rollouts, and Firebase Crashlytics is a natural Android reliability option. This remains a viable alternative if using fewer vendors is more valuable than PostHog's integrated product-feedback tooling.

Official references:

- https://firebase.google.com/docs/remote-config
- https://firebase.google.com/docs/ab-testing/ab-concepts
- https://firebase.google.com/docs/ab-testing/abtest-config

Do not install both overlapping analytics stacks by default. Each SDK increases maintenance, binary/privacy surface, and Data Safety review work.

## Session replay

Session replay can be extremely useful for UI/UX debugging, but it is not mandatory for MVP launch.

Default position:

- keep disabled until value and privacy implications are reviewed;
- verify masking behavior on Flutter/Android;
- do not record sensitive payment/store surfaces if avoidable;
- update privacy policy/Data Safety accurately before production enablement;
- consider enabling only for an explicitly controlled test cohort first.

## Feedback strategy

Analytics explains **what** happened; testers explain **why**.

### Closed test

Every closed tester should know how to provide feedback. Encourage concrete reports rather than generic ratings.

Ask for:

- what the player was trying to do;
- what they expected;
- what actually happened;
- level/screen where it happened;
- whether they were blocked;
- screenshot/video if useful;
- device/Android version for technical issues.

Maintain recurring themes in issues or a structured feedback log so comments do not disappear in chats.

### In-app feedback

A lightweight feedback entry point should be considered before production. It can start as a simple form/link rather than a custom backend.

Good trigger moments include:

- after the tutorial;
- after several completed levels;
- after completing free content;
- after a repeated failure pattern, with care not to annoy frustrated users.

Avoid prompting after every level.

## A/B testing strategy

### Why the architecture supports it

UI/UX choices often have competing plausible answers: tutorial layout, command palette organization, Run button prominence, pack presentation, level-complete screen, hint placement, or progression messaging.

These should be configurable behind stable feature flags/experiment parameters when practical.

### When not to A/B test

The mandatory Google Play closed-test cohort is too small for most product A/B conclusions. With roughly 12–20 testers, use:

- observation;
- funnel sanity checks;
- interviews/messages;
- repeated feedback themes;
- obvious before/after usability fixes.

Do not manufacture statistical confidence from tiny samples.

### Experiment contract

Every experiment must have a written record containing:

- **Hypothesis:** why the variant should improve behavior.
- **Eligibility:** which users can actually experience the change.
- **Control and variants:** exact behavior differences.
- **Primary metric:** one decision-driving metric.
- **Guardrail metrics:** metrics that must not degrade materially.
- **Exposure event:** when a user truly sees/uses the variant.
- **Sample/duration plan:** decided before reading results where possible.
- **Decision rule:** ship, iterate, or discard.

### Example experiment candidates

- command buttons with icons only vs. icons + short labels;
- command queue vertical vs. horizontal layout on relevant screen sizes;
- tutorial instruction shown before first action vs. contextual prompt after first invalid attempt;
- level-complete screen emphasizing “Next” vs. solution optimization;
- paid-pack card showing mechanics preview vs. level-count emphasis.

Experiments must not manipulate purchase ownership correctness, hide material pricing facts, create fake scarcity, or interfere with privacy choices.

## Experiment implementation rules

- Safe local default must exist for every remote value.
- The core game must remain playable without network.
- Variant assignment must remain stable for the experiment duration.
- Avoid visible UI flicker caused by flags arriving after first render.
- Record exposure only after eligibility checks and actual exposure.
- Keep experiment-specific code easy to remove after a decision.
- Delete stale flags/variants after rollout to avoid permanent complexity.

## Data quality

Before trusting a dashboard:

- verify event names and property values on a test device;
- verify no duplicate events are emitted accidentally;
- verify timestamps/session behavior across background/foreground transitions;
- verify app/content/level versions are present where expected;
- verify experiment exposure is attached to the right users/events;
- document intentional taxonomy changes.

An analytics implementation is not complete until test events have been observed in the provider and match the documented schema.

## Privacy and Google Play Data Safety

All analytics, crash, replay, survey, attribution, or feedback SDK behavior must be included accurately in the Google Play Data Safety declaration and privacy policy.

Google's current Data Safety guidance requires developers to declare how their apps collect, share, and protect user data, including behavior introduced by third-party SDKs:

https://support.google.com/googleplay/android-developer/answer/10787469

Before production release, review the exact SDK configuration actually shipped; documentation defaults are not enough.

### Accounts

The game has no accounts today, and the MVP keeps it that way: analytics stay anonymous and progress stays local. Registration is planned only as an optional, single-purpose feature for authors who publish a level and want to see how it is doing (D-020, `docs/LEVEL_EDITOR.md`).

If and when it ships, three things follow and none of them are optional: an account stores a stable identifier and a sign-in means and nothing this document already forbids; Google Play requires an in-app account-deletion path for apps that offer accounts; and the Data Safety declaration and privacy policy change on the day the first account can be created, not on the day one is.

## Review cadence after launch

Initial production cadence:

- inspect crashes/purchase errors frequently around releases;
- review the activation funnel and level difficulty after enough sessions accumulate;
- summarize tester/user feedback into themes;
- maintain a small hypothesis backlog;
- run one meaningful experiment at a time while traffic is low;
- prefer shipping obvious fixes directly over A/B testing changes that do not need uncertainty resolution.

The goal is a repeatable loop:

**observe → form hypothesis → change/experiment → measure → decide → document → repeat**.
