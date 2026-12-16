# Sound

**Direction: the game should feel like ASMR.** Quiet bells, distant birdsong,
and something careful even when a run fails. Nothing in this game is urgent, and
nothing it says out loud should be.

Not built yet. This file is the brief, and the rules that follow from taking the
brief seriously rather than just picking soft samples.

## What "gentle" has to mean in practice

A puzzle game plays its own sound design badly if you let it. The player taps
five to twelve commands in a row, then runs them, then edits and runs again.
Anything attached to a tap will be heard hundreds of times per session, in
sequences the sound designer never chose. Four rules come out of that.

### 1. Taps are pitched by slot, so a program can never sound wrong

If every command tap plays the same chime, a run of six taps is a stuck
doorbell. If each plays a random pitch, the player writes an ugly melody without
meaning to.

Instead, **pitch each tap by the slot it fills**, on a pentatonic scale. Filling
MAIN from left to right then plays a rising phrase, and a pentatonic scale has
no dissonant interval in it — every possible sequence of taps is consonant, in
any order, including deleting and re-filling. The player composes something
pleasant without being able to compose something unpleasant.

The procedure row gets the same scale an octave down, so P1 is audibly a
different voice from MAIN, which is also the thing the UI is trying to teach.

### 2. Execution is a metronome, and it already has a tempo

Playback runs at 0.5× / 1× / 2× and the board already animates to that clock. A
soft, unpitched tick per executed step turns running a program into a steady
pulse that follows the speed control. That pulse is the ASMR core loop: it is
the sound of the thing working.

Turns, slides and belt rides are textures on that pulse, not new events — a
short brushed sound for a turn, a longer smooth one for a slide across ice,
because a slide *is* longer.

### 3. Failure gets a landing, never a buzzer

Sound must not carry the failure information. The board already marks the cell,
the strip already marks the instruction, and the status line already says what
happened. A buzzer would only repeat that, louder, to a player who is already
disappointed.

So a failed run **softens** rather than stings: the pulse stops, and one low
warm note settles under it, like a held breath let go. Same for a blocked ram,
which is not a failure at all and must never sound like one.

Completion is the one place to be generous — a short rising figure from the same
pentatonic set, and that is the whole reward sound. Beating par can add one
higher note on top of it rather than a second, different fanfare.

### 4. Birdsong is ambient, and rare

A nightingale trill is lovely once and grating on the fiftieth listen, which
arrives inside the first session. Birds belong in a sparse ambient layer: a
distant call every twenty to forty seconds, randomised, **never tied to a game
event**. The moment a bird means "you did something", it stops being
atmosphere and becomes feedback, and feedback has to be consistent.

## Generation

"Generated" should mean **rendered procedurally offline into short samples**,
not synthesised at runtime.

The benefit that was wanted — a consistent, tunable, licence-free set that can
be regenerated when the palette of the game changes — comes from the generator
script, and it comes whether the script runs in a build step or on the player's
phone. Running it on the phone adds an audio-synthesis dependency, a class of
glitch that only appears on cheap Android hardware, and a battery cost, for
nothing.

So: a script in `tool/` renders the scale, the ticks and the ambient set to a
dozen short files; the app plays files. A dozen compressed samples of under a
second are a negligible addition to the APK — unlike a bundled font, this one is
cheap enough not to need the fun gate's permission.

## Rules that are not about taste

- **Sound is never the only carrier of anything.** Same rule as colour: every
  meaning is also in shape or text. A player with sound off loses nothing but
  pleasure.
- **Do not take exclusive audio focus.** People play puzzle games with a podcast
  on. Duck or stop under another app's audio; never interrupt it.
- **Respect the system silent switch and Do Not Disturb**, without exception.
- **One volume control, and mute is remembered.** Buried in settings is fine;
  absent is not.
- **Default on, and quiet.** ASMR that has to be discovered in a settings screen
  will not be discovered. But the default level should be low enough that a
  player in a quiet room is not startled on first launch.

## Gentle and unobtrusive, made testable

This is the constraint the whole brief answers to, so it needs to be checkable
rather than aspirational. Five rules do most of the work:

- **Soft attack on everything.** The difference between a gentle sound and a
  harsh one is mostly the first ten milliseconds. Nothing gets a sharp
  transient — not the step tick, not the failure note, not a tap.
- **Never stack.** If the same event fires twice in quick succession the second
  sound replaces the first instead of layering on it. Fast tapping is the
  normal way to fill a program, and stacking is the single most common way a
  soft set turns into a wall of noise.
- **A ceiling, with headroom.** Everything is mixed well below the level other
  apps use, and the loudest thing in the game is quieter than a notification.
- **Nothing lands on a grid the ear can lock onto**, except the step pulse,
  which is meant to. Ambient events are randomised so they never become a
  rhythm the player starts anticipating.
- **When in doubt, quieter.** There is no version of this game that suffers
  from being too soft, and the setting that matters is that the player never
  reaches for the volume control.

The acceptance test is exactly that last sentence: play a full session on
headphones at a normal volume and never once want to turn it down, or off.
If any sound fails that, it is wrong regardless of how good it sounds alone.

## Cost, honestly

This is more than "add a few sounds". It is an audio dependency, an asset
pipeline, a generator script, a mixing pass on real hardware and a settings
control — and audio is the area where cheap Android devices differ most from a
development machine, so it needs a physical-device pass of its own.

It belongs in M3 (`docs/ROADMAP.md`), after the fun gate, and it is worth doing
properly rather than half: a game that sounds like an afterthought is worse than
a silent one, and silence is a legitimate shipping state.
