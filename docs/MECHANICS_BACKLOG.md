# Cell and mechanic backlog

Ideas for board cells beyond the current floor / wall / parcel / dock set.

Ice, conveyors, balloons and the turntable are **built and shipped**.
Everything else here is still an idea. `docs/STATUS.md` holds the level count
and the positions; the headings below repeat the positions because that is
what this file is about, and `tool/check_docs.py` holds them to the catalogue.

The rest waits on the M1 fun gate, and for a reason worth restating: the gate
asks whether the slot limit plus one procedure is enjoyable, and terrain piled on
top of an unanswered question would make a failure unattributable. This file
exists so the ideas are not re-invented later and so the engineering cost of each
is understood before one is picked.

> **Note, 2026-09-17.** There is no fun gate to wait on any more: D-064 dropped
> it on 2026-09-08, and the drop-off curve from the four anonymous events stands
> in for it.

## The cadence

**A new kind of cell every ten levels or so** (D-024). The shipped grid is
**5 walls, 14 ice, 24 conveyor, 35 balloon, 45 turntable**, and a block is
filled before the next one starts, so "something new at about 55" is a promise
rather than a rhythm.

Fourteen and twenty-four rather than fifteen and twenty-five because moving
`starter-014` to position 29 pulled everything between them up by one. The
owner settled this on 2026-09-08: the content stays, and the rule is the
rhythm rather than the multiple of ten — see the note on D-024. What the
promise actually forbids is a *gap*, so a block that stretched much past
fifteen levels would be the breach, not an arrival one level early.

Language features — the procedure, a second procedure — are not cells and do not
need a grid slot; they land where the difficulty wants them.

The original rule, kept because it explains the number: Nine levels teach the
commands, the slot limit and the procedure; ice arrives at level 10 and belts at
17. The rule is not arithmetic for its own sake — it is the pace at which a
player who has just stopped being surprised gets surprised again, and it is what
keeps a long pack from turning into the same puzzle at increasing sizes.

It also sets the size of a content release: a pack is about eight levels and one
new idea, which is small enough to author against the solver and big enough to be
worth downloading.

## The one test every idea must pass

The currency of this game is **instruction slots**, not steps. A level is
interesting when the player sees a shorter program, not a shorter route. So the
question to ask of any new cell is:

> Does it let one instruction do more, or does it only add another thing to
> route around?

A cell that creates compression (ice, conveyors, a free turn) earns its keep,
because it feeds the mechanic already being validated. A cell that only adds an
obstacle competes with walls, which are free.

Second test: it must be teachable in one level with no text. Third: it must read
in the relief language of `docs/VISUAL_DESIGN.md`, in greyscale, and at level-
list thumbnail size.

---

## Shipped

### Ice — levels 14-23

Entering an ice cell slides the robot in its direction of travel until the ice
ends, however long the run is. One `forward` can cross a whole field.

As built:

- The slide continues while the robot is standing on ice, and sets it down on
  the first cell that is not ice. A wall or the board edge stops it on the last
  ice tile — the slide is stopped, not failed, and the run continues.
- The robot cannot choose to stop in the middle of ice, so a parcel, a dock or
  a robot start on ice is rejected at load time.
- No instruction runs during the slide; the whole slide belongs to the one
  `forward` that started it.

Level 16 (`starter-017`, "Two directions") is the level the idea came with: one
field crossed going down and one going across, so the short program is the one
that enters each field from the right side.

### Conveyor — levels 24-34

Level 29 sits inside this block and has no belt on it: it is `starter-014`, the
compression puzzle the owner moved here so that a hard level solved is what the
review invitation follows (D-052, D-055). Its id is deliberately unchanged.


A belt is a chain of cells, each with a direction. A robot that enters any belt
cell is carried along the chain and deposited past its end. **Belts may turn
corners**, which is what separates them from ice: ice preserves the robot's
momentum, a belt imposes its own *travel* regardless of how the robot arrived.

As built:

- **A belt moves the robot without turning it.** It is put down at the far end
  facing exactly the way it boarded, through however many corners the belt
  turned in between (D-057).

  This replaced "the facing follows the belt", which had two arguments and lost
  both. The visual one — a robot carried sideways round a bend looks broken —
  the owner overruled: sideways is what a thing on a conveyor does. The
  economic one, that the free turn is compression the slot economy wants, did
  not survive being measured: across the twelve belt levels the change costs
  one slot on Handover and *saves* one on Junction and Loading bay, because a
  belt that turns you the way you did not want is a tax, not a discount.

  The arrow is still drawn large and light on a dark belt: the player must read
  it to know where they will be put down, even though it no longer decides
  which way they will face.

- A belt that forms a **cycle** is rejected at load time, and the simulator
  additionally reports being carried in a loop rather than running forever,
  because a level under construction in a future editor can be built that way
  even when a bundled one cannot.
- A belt whose exit is blocked sets the robot down on the last belt cell.

### Balloon — levels 35-44

A balloon blocks like a wall until the robot bumps it. The bump bursts it and
leaves the robot exactly where it was; the next `forward` goes through the cell
it opened.

It started life as a wall that took two rams, and the balloon is better on every
axis. One hit instead of two is a rule that needs no explaining — a balloon
obviously pops, whereas "two rams and masonry falls" is an arbitrary number. It
costs two commands to pass rather than three, which makes it usable in a tight
program instead of merely expensive. It suits a courier robot better than
demolition does. And the state it needs is a set of burst cells rather than a
damage count, which halves the solver's board-state space.

What made it worth building is not routing: it is the first time **driving into
something is a plan rather than a mistake**. Every consequence follows from
that:

- The failure copy had to change. "Blocked: a wall or the board edge is ahead"
  in red is right for a mistake and wrong for a deliberate bump, so bursting a
  balloon is not an outcome at all — the run simply continues, which it must, or
  the cell it opened could never be entered.
- The robot does not move on the bump. Passing a balloon costs two `forward`s,
  which makes it a real decision against the slot limit rather than a free door.
- **A balloon slid into bursts, and throws the robot back off the ice** (D-058).
  What bursts a balloon is the momentum of whatever hits it, not grip under the
  wheels, so a robot arriving at speed bursts it exactly as one walking into it
  does. Ice then has nothing to absorb the bounce, so the robot is thrown back
  down its own path and slides until it is off the ice. A belt has hold of the
  robot and keeps it where it stopped.

  This replaced "a whole balloon stops a slide exactly like a wall", which made
  the same hit on the same cell burst the balloon when walked into and leave it
  whole when slid into.
- The burst state is **board state**, and that is the significant part: it is
  the first thing a run can change about the board, so `RobotState` carries it
  and the step history snapshots it per step, which is what keeps step-back
  honest.

### Turntable — levels 45-50

A plate turns the robot as it arrives, and it is the only cell in the game that
changes a facing. It turns **relatively** — left or right from wherever the
robot came in — rather than to a fixed heading, which is what makes it compose
with a procedure instead of flattening one (D-059).

As built:

- 45 to 48 teach the plate alone, 49 puts it beside ice, and 50 gives a
  procedure whose body the corner plates hand back rotated. That last one is
  the point of the cell: a free turn is compression, and compression is what
  the slot limit exists to reward.
- The turn happens on arrival and costs no instruction, so it is the cheapest
  turn in the game.
- The art is one drawn disc rotated in code over a fixed base, not eight drawn
  states. `tool/pack_turntable_art.py` owns the reduction; it took the atlas
  from 2.2 MB to 854 KB.

It went in as a pure compression device and measured as one: the first level
built with it solves in ten commands with no turn among them, because the plate
gives the turn away. The solver needed no change, since it runs the simulator's
own rules. An **absolute** turn was considered and rejected — it would be the
re-aiming belt D-057 deliberately removed, and it would be inert inside a
procedure, which is the one place this cell has to work.

## Further ideas

Ranked by what they would add to the slot economy, not by novelty. Several are
standard in the genre (Robozzle, Lightbot, Sokoban) — that is a recommendation,
not a problem: a mechanic players already recognise costs less to teach.

**Portal pair.** Enter one, leave the other with facing preserved. Makes one
procedure serve two distant regions of a board, which is directly the
abstraction being validated. Cheap; the only real work is drawing it so the pair
is obviously a pair.

**One-way floor.** Passable in one direction only. Shapes a route without
building a wall, so the board stays open and readable. Cheap, no state, but it
adds obstacle rather than compression — a supporting cell, not a headline one.

**Carried multiplier.** The robot picks up a ×2 charge by driving over a
booster cell, and charges **multiply**: collect three and the next `forward`
covers eight cells. The charge is spent whole — after that throw the robot is
back to one cell per command.

This is the one movement-boosting cell worth a grid slot, and it earns it by
being different in kind rather than in degree. Ice and belts and a springboard
are all *cell effects*: step on it, something happens. A charge is **carried
state**, and it is the first thing the robot holds besides the parcel. The
decision changes with it: not "should I route through this cell" but "how many
do I collect before the long straight, and when do I spend them". The numbers
also stop being linear — 2, 4, 8 — so the player counts pickups rather than
cells.

**It replaces the springboard rather than joining it.** A springboard throwing
three and a booster throwing two are the same sentence to a player — "one
command went a long way" — and two grid slots that feel the same is exactly the
padding the grid exists to prevent.

Rules to fix before any level is drawn:

- **Pickup is automatic** on entering the cell, with no `action`. The cost
  belongs in the route, not in the command budget.
- **A charge is spent whole**, never partially, and never persists past the
  throw.
- **A wall stops the throw** at the last free cell before it, exactly as ice and
  belts stop: running out of room ends the movement, not the run.
- **The throw resolves before the terrain does.** Move the cells, then let the
  landing cell act — otherwise the behaviour depends on the order of two checks,
  which is the kind of bug that surfaces late and in front of a player.
- **The charge has to be visible on the robot** — one to three pips. A player
  cannot plan what they cannot see, which is the same rule that makes ice and
  belts distinguishable by shape rather than by colour.

The size limit is smaller than it first looks, and the difference was settled by
rendering a ten-wide board rather than by arithmetic. On a 360dp phone — the
narrowest layout the project tests — a 10×3 board gives cells of about 29dp, and
at that size the robot, the ice, the belt arrow and the dock all still read.
This art style survives it: thick ink lines and simple silhouettes lose very
little when they shrink.

So **the constraint is aspect ratio, not width**. Wide and short is fine, and an
eight-cell throw down a 10×3 corridor is a perfectly ordinary level. What does
not fit is wide *and* tall: nine columns and nine rows would need the same 29dp
cells over nine rows of board height, which the console will not give up.

One thing does not survive the shrink, and it is worth naming because it changes
the design: **charge pips drawn on the robot would be about 3dp** at that cell
size, which is not readable. The carried charge belongs in the status line
beside the objective, where it has room, rather than on the sprite.

For the solver the charge is four states, so the search grows fourfold. Cheap.

**Pit, and a crate that fills it.** Driving into a pit fails the run; a parcel
dropped into it makes the cell passable. This is the first idea that gives
`action` a purpose other than pickup and delivery, and it makes the parcel a
tool rather than only cargo. It also needs a second parcel to be interesting,
and it needs board state.

**Pressure plate and door.** A plate opens a door elsewhere while something
stands on it — the robot, or a parcel left behind as a weight. Genuinely deep,
and the natural home for a second parcel. It is also the most expensive idea
here: board state, a second entity with its own rules, and a real risk of
becoming a different game.

**Sand.** Crossing it costs two `forward`s instead of one: the first digs in and
the robot does not move, the second carries it on. It is the exact inverse of
ice — ice makes one instruction do more, sand makes it do less — and it reuses
the ram's feedback vocabulary from the balloon, except that sand does not
break, so the cost recurs every time. It also has to stop a slide: ice running
into sand sets the robot down.

**Booster.** A `forward` taken from a booster cell covers two cells instead of
one. Compression, and deliberately different from ice: ice carries an
unpredictable distance decided by the board, a booster adds exactly one cell and
the player can count it. Needs the blocked case settled — the second cell
occupied means the robot stops after the first — and the interaction with ice,
where the second cell being ice starts a slide.

**Fog.** Cells whose contents are hidden until the robot has been there. This is
the first mechanic about *information* rather than movement, and that makes it
the most interesting and the most dangerous one on this list.

Interesting, because it turns one level into two phases: run once to find out
where the parcel is, then write the short program now that you know. That is a
genuine use for the step-through debugger and it fits the game's promise rather
than breaking it.

Dangerous, because of what it does to par. The solver has full information, so
it will compute a par the player could not have found on a first run — the
number stops describing a fair target and starts describing hindsight. Either
fog levels declare par differently, or they are excluded from par entirely.
Decide that before the first fog level, not after.

The cheap version reveals fog permanently as the robot passes, resets it at the
start of each run, and relies on the player remembering — which they will, for
free, and which is the whole point.

**Timed terrain: doors that open on a cycle, lava that floods the floor.**
Decided, not yet built — see D-019.

The cycle advances **one tick per executed instruction**, and phase zero is the
moment the program starts. A `wait` command lets the player spend a slot to let
a cycle turn instead of padding the program with pointless turns.

The alternative, where the cycle runs on the clock so the moment Run is pressed
decides the outcome, was considered and rejected: the same program would
sometimes win and sometimes lose, which breaks the promise the whole game rests
on — plan, run, see exactly why it failed, improve — because the thing that
failed was not the plan. It would also take par, the solver's guarantee and the
step-back debugger with it. If a reaction element is wanted later it belongs in
a separate optional mode where nobody's par is at stake.

Costs, none avoided by the decision: the solver's state space is multiplied by
the cycle period, so keep level cycles to two to four ticks; `wait` does nothing
on a board without timed terrain, so it belongs in `allowedCommands` only for
levels that have it; and timed terrain is board state that changes without the
robot touching it, so the step history must snapshot the phase per step rather
than replay it from an event log.

**A second procedure, from level 20.** Not a cell — the next language feature,
and the first reopening of D-012, which deferred multiple procedures until the
single one was validated.

The shape that makes it worth having: two short macros used in an *uneven* mix.
`P1 = forward forward` and `P2 = left left` (a U-turn), or `P1 = forward right`
and `P2 = forward left` (the two treads of a staircase), so a route reads
`P1 P2 P1 P1 P2`.

The trap to avoid while authoring: if a level uses the two macros strictly
alternately, one four-slot procedure does exactly the same job for exactly the
same number of slots, and the second procedure has bought nothing but a third
row of UI. **A level earns P2 only when the two macros are needed in different
proportions**, and that has to be checked the same way everything else is —
solve the level with the second procedure removed and confirm it gets worse.

Costs, none of them free: `RobotCommand.procedure2` and a third program strip on
a console that is already tight at 360dp and 1.3× text, so the layout regression
test has to be re-run rather than assumed; a second lazily-filled body in the
solver, which widens both the branching factor and the transposition key; and a
decision on nesting. Recommendation: **neither procedure may call the other or
itself.** Robozzle allows it, but it multiplies the search space and turns "one
abstraction, understood" into "a language", which is precisely what D-012 was
protecting against.

**Procedures calling procedures.** The step after a second procedure, and the
biggest single increase in expressive power available to this game: `P1 = P2 P2
right` is a three-slot procedure that expands to twice the length of P2 plus
one. Compression is the currency here, so that is a large payment, and the
moment a player realises P1 can contain P2 is probably the strongest "aha" the
game has to offer.

**Recommendation: a one-way hierarchy. P1 may call P2; P2 may call neither; and
neither may call itself.** No cycle is constructible, so termination is
guaranteed without a step cap and without a new failure state to explain.

The reason for stopping short of full recursion is specific rather than
squeamish. Robozzle allows a procedure to call itself and its best puzzles
depend on it — but there, recursion terminates because a conditional stops it.
This game has no conditionals. A recursive procedure here either runs forever or
ends by driving into a wall, and driving into a wall ends the run. So recursion
would buy a loop that can only exit by failing, which is not a loop worth
having. **If conditionals ever arrive, revisit this in the same breath** — that
is the combination Robozzle is built on, and only together are they worth the
cost.

One useful side effect: it gives a level a second way to earn its second
procedure. The trap recorded above is a level that alternates two macros
strictly, where one longer procedure does the same job. A level where P1 is
built *out of* P2 has no such equivalent, and needs both by construction.

**Conditional instructions — the guard.** Worked through in full below, because
it is not a cell and not a small thing: it is the second abstraction, and the
question "what is the second abstraction?" now has an answer.

**Not a cell, but adjacent:** a second parcel and a second dock. Cheap in the
simulator, expensive in level design, and it multiplies the value of half the
ideas above.

---

## What all of these cost

Terrain looks like content and is actually engineering. Before picking one:

**Mutable board state.** Today only the robot has state; the board is a constant
the painter reads. Balloons, pits, plates and doors all change that:
`Simulation` would carry board mutations, the step history would have to
snapshot them, and step-back would have to restore them. That is a one-time cost
that the first such cell pays for all of them — a reason to sequence them
together rather than one per release.

**Induced movement.** Ice, belts and springs move the robot without an
instruction. That movement must be a visible beat in the step history, or the
debugger will show a robot teleporting and the player will not learn why. It
must also be bounded: every induced-movement cell can construct an infinite
loop, and the simulator must terminate with an explanation rather than a step
cap.

**Schema and validation.** Each cell type is a schema version bump, a validator
rule ("a dock may not sit on ice", "a belt may not form a cycle"), and a test
that every bundled level still validates.

**Teaching.** Each type needs at least one level whose only job is to teach it,
and the tutorial is already nine levels long. Two or three new types is a
content set; six is a different game with no room left for the abstraction the
game is actually about.

**The order that was suggested here has been worked through.** Ice went first
(largest compression, no board state), then belts (validator work), then
balloons as the deliberate first payment for mutable board state, then the
turntable. The four cost what this section said they would; the board-mutation
bill was paid once, by the balloon.

**Suggested order for the next block, at 55 and after:** portals first — they
are the cheapest thing left that feeds the procedure, and the only real work is
drawing a pair that reads as a pair. Then the carried multiplier, because it is
the first cell that is different in kind rather than degree. The guard is last
and separate: it is not a cell, it costs the solver a redesign, and it should
not be picked up on the same release as anything else. Everything else waits
for evidence.

---

## The guard, worked through

The idea in one sentence: **write one program that works whatever is there.**
That is the moment this stops being a game about *this* board and becomes a game
about programs — and it is the only idea in this document that changes what the
player is doing rather than what the floor does.

### It is a guard on a slot, not a new command

Every slot may carry a condition. The slot still shows its command; a small mark
says when it fires. Three states per slot instead of one:

```
  ↑        run always
  ↑ ·      run only if the way ahead is clear
  ↑ ✕      run only if the way ahead is blocked
```

Robozzle's idiom, and it is right: a separate "skip if…" instruction spends a
slot to say nothing, and the slot limit is the whole economy of this game.

### The predicate is the bumper, not the floor colour

Robozzle conditions on the colour of the tile underfoot, and pairs it with an
instruction that paints tiles. That is more expressive and it is the wrong fit
here. Ours is **"is the next cell blocked?"** — one bit, read off the thing the
robot already has.

- It is a **bumper sensor** on a courier robot. Painted floor is abstract; a
  robot that can feel a wall is not.
- It needs **no paint instruction and no floor-colour authoring** — no new
  schema field, no new art, nothing for the level editor to expose.
- It is exactly the bit that makes **fog** work (D-031), which is the mechanic
  waiting on this one.
- One bit means **three slot states**, not a dozen. It fits a 38 dp slot.

### It forces two things that are currently impossible

**Loops.** The interesting program — turn when blocked, otherwise go — has to
repeat more times than it has slots. So `P1` must be able to call **itself**,
which reverses the one-way hierarchy in D-024. A guarded self-call is what makes
it terminate.

**A step budget.** `Simulation` has none, because a program is a finite sequence
and always terminates. With loops it does not, and the simulator needs a cap and
a `didNotTerminate` outcome. The playback UI needs to survive a five-hundred
step run, too: the stepper and the speed control are built for programs of
thirteen.

### The cost is the solver, and it sets the design

The solver is what keeps this catalogue honest — par verified by search, no dead
slots, every mechanic proven necessary. It is exponential in program length, so
the alphabet size is everything.

| | Alphabet | Cost vs today |
| --- | --- | --- |
| Today | 5 | — |
| Guards on every command | 15 | **3^N** — at N=13, 1.6 million× |
| Guards on `forward` and the call only | 9 | 1.8^N — at N=8, 110× |

`starter-014` already spends 505,000 nodes at N=13. Multiplying that by a
million is not a tuning problem.

So the design constraint falls straight out of the tool, and it is a good one:

- **Guards go on `forward` and on the procedure call. Not on turns.** Turning
  conditionally is rarely the interesting half, and it triples the cost.
- **Conditional levels are short levels — eight or nine slots.** Which is what
  they should be anyway: the point is one clever loop, not a long march.

The alternative — hand-authored reference solutions and no par guarantee for
these levels — should be resisted. The invariants are the reason the catalogue
can be trusted, and a block of levels exempt from them is where that starts to
rot.

### Where it sits

Not a level block. It is a new language feature, loops, a step budget, a solver
boundary and a UI change, and it lands after the extension ships — a version-two
headline rather than something squeezed between two cell types.

It is also the best thing this project will ever have to show: **a six-command
program that solves ten different levels** is a demonstration that explains
itself in one video, with no voice-over.
