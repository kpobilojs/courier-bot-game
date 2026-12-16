# External Review Disposition

## Source

- Review date: 2026-08-14
- Reviewer: a separate Claude session, auditing the repository cold
- Reviewed implementation commit: `1178669` (in the original private repository; this public snapshot has no history)
- Status: historical external product/implementation audit. This file records the project's disposition of that audit; the audit itself is not project policy.

The review was useful because it challenged product assumptions, UX quality, product packaging, distribution planning, and implementation details. Some findings became obsolete quickly as development continued, so recommendations are recorded here by disposition rather than copied wholesale into the canonical documentation.

## Accepted and integrated

### Validate fun before infrastructure

Accepted. The roadmap now puts the main fun gate before broad content, analytics infrastructure, or billing work. The validation build must be a fair representation of the intended programming-puzzle experience, not merely a mechanics demo.

Canonical references: `docs/ROADMAP.md` M1 and D-010/D-012 in `docs/DECISIONS.md`.

### Debugger-oriented execution UX

Accepted. The current loop must make it easy to understand and correct a failed program. The active M1 work includes:

- visible currently executing instruction;
- safe Stop/cancel behavior;
- lifecycle-safe cancellation when a screen/session is disposed;
- practical correction of a command in the middle of a sequence;
- persistent visibility of the level objective;
- later step/scrub and speed controls if they remain cheap or playtesting proves their value.

### Instruction-slot constraint and one procedure

Accepted as the first depth hypothesis. A hard instruction-slot limit plus one callable procedure/subroutine is required before the main fun gate. `parCommands` remains optional mastery/scoring rather than the progression gate.

This deliberately supersedes the earlier assumption that procedures should only be considered after validating the literal `forward/left/right/action` loop.

### Small real playtest before content expansion

Accepted. The validation target is roughly 8–12 deliberate levels and at least five people who are not the developer. Observation should focus on comprehension, correction after failure, voluntary retries, the procedure/slot-limit "aha" moment, and desire for more content.

### Single paid-content unlock

Accepted. The MVP will use one non-consumable Full Game/paid-content entitlement rather than several small Play products. The purchase abstraction remains reusable for later products or expansions.

Canonical reference: D-011.

### Lightweight audience/tester work begins early

Accepted in reduced form. The project should not wait until closed testing to find every tester. A small parallel track for devlog/gameplay clips/community presence and a genuine tester pool is appropriate because distribution and tester recruitment are part of the learning objective.

This is not the project's primary roadmap and does not justify a large marketing program before the game passes the fun gate.

### Slim analytics implementation

Accepted. Analytics remains mandatory because learning a real measurement loop is part of the project goal, but the first implementation should use a small event set and provider-neutral seams rather than infrastructure designed for hypothetical scale. Session replay remains deferred unless explicitly reviewed later.

### Game feel matters before art breadth

Accepted. Movement/rotation interpolation, visible failure feedback, and satisfying pickup/delivery/win feedback are higher priority than producing a large art/content set.

## Already resolved after the reviewed commit

The following review findings were valid against `1178669` but are no longer current blockers:

- missing Android project — official Android scaffold is now committed;
- no Android CI build — CI now builds a debug APK;
- no easy test artifact — CI publishes a short-lived debug APK artifact;
- no progression/local persistence — starter progression and local progress persistence are implemented;
- stale README claim that no gameplay code exists — corrected;
- absence of bundled-level validation — current tests load/validate bundled levels and execute reference solutions, although the validator/tooling must evolve with the accepted procedure/slot-limit schema.

## Deferred, conditional, or intentionally not adopted

### Mandatory web build

Deferred. A web build may be useful to reduce playtest friction, but Android remains the release target and web is not required for the learning MVP.

### Marketing as the primary roadmap

Not adopted. Courier Bot is a learning-oriented MVP, and distribution work remains deliberately lightweight.

### Forecasts and pricing optimisation

Not adopted as planning truth. The review's scenario model was useful as a warning against assuming that publishing creates demand, but its probabilities were subjective and not reliable enough to drive engineering decisions. Real production data should replace speculative benchmarks. Several paid packs were superseded by one unlock (D-011).

### Full experiment platform before traffic exists

Not adopted. Keep experiment/config seams and safe offline defaults, but do not build a large experimentation system or claim A/B conclusions from the minimum closed-test cohort.

### User-generated levels for content economics

Deferred beyond MVP. The review correctly identified long-term authoring economics, but UGC creates moderation, backend, sharing, and product-scope costs that conflict with the current release objective.

## Current canonical priority

The source review branch should not be merged directly. Current project policy is represented by, in order:

1. `docs/DECISIONS.md` for accepted long-lived choices;
2. `docs/ROADMAP.md` for sequencing and milestone intent;
3. `docs/PRODUCT.md` for product scope and quality bar;
4. `docs/STATUS.md` for the current implementation snapshot;
5. this file for the disposition of external-review recommendations.

When a future review contradicts an accepted decision, record the disagreement and decide explicitly instead of silently changing direction.
