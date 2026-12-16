# Visual Design

This document describes the implemented visual language of Courier Bot and the
rules a change to it must respect. It is a specification of what the code does,
not a mood board: if the implementation and this file disagree, one of them is a
bug.

Canonical decisions: D-014, D-015, D-017, D-041 and D-046 in
`docs/DECISIONS.md`.

## Direction

**A warm cartoon depot, painted in relief.** The board is a lit floor with things
standing on it, not a diagram of a grid. Every object is an ink-outlined
silhouette with a lit top face, a shaded front face, two or three restrained
half-tone transitions between them, and its own contact shadow. The robot is a
character with a face rather than a marker for a coordinate. The target is
hand-painted 2.5D, never realistic 3D or a glossy plastic render.

The board is now a hybrid: Flutter Canvas owns layout, silhouettes, animation,
seams and scalable relief; authored raster assets own material texture. Six
512×512 floor tiles and two paper sheets are loaded through `BoardSprites`, with
a procedural fallback if decoding fails. Gameplay remains data-driven, but a
new visual material is an art-pipeline change, not another noise function in
the painter.

Three rules make the relief hold together:

1. **The board light comes from the top of the screen, biased to the left, and
   never moves.** The raster robot is the deliberate exception: it is one
   self-contained character sprite, so its restrained enamel highlights rotate
   with every other robot detail. Its floor contact shadow remains screen-space.
2. **One silhouette, one ink line.** A shaded face is clipped inside the
   object's outline rather than stroked as a second shape; two stroked shapes
   sitting almost on top of each other read as a dark ring, not as volume.
3. **Everything that stands up casts a contact shadow**, and everything that is
   painted on the floor (the route, cracks) does not.

The organising idea from D-015 is unchanged: **a run leaves an artefact**. When
a program stops, the route the robot actually took is still on the board as a
line with an origin ring, and the instruction that failed is still marked in the
program strip. The player does not have to replay a run from memory to
understand it.

## One theme

The game ships a single palette (D-017). There is no dark variant, and
`themeMode` is pinned to `light` so a device in dark mode cannot fall through to
Material defaults.

All colours live in `lib/theme/courier_colors.dart` as a `ThemeExtension`.
Screens read `CourierColors.of(context)`; nothing in the UI hard-codes a hex
value.

| Group | Tokens |
| --- | --- |
| Page | `background`, `surface`, `surfaceMuted`, `stage`, `outline`, `shadowHard` |
| Text | `textPrimary`, `textSecondary` |
| Interaction | `accent`, `onAccent`, `accentSurface`, `accentShadow`, `slotEmpty` |
| Meaning | `parcelAccent`, `dockAccent`, `success`, `successSurface`, `danger`, `dangerSurface` |
| Board | `board` — a `BoardPalette` carrying, for each object, the tokens its relief needs |

`BoardPalette` is a plain value object rather than a theme lookup, so the board
painter can be exercised in tests and rendered without a `BuildContext`. Its
naming follows the relief: an object that stands up has a `…Top`, a `…Front` and
an `…Edge` (for example `wallTop` / `wallFront` / `wallEdge`).

### Rules

1. A token is named for its meaning, never for its hue. Renaming the palette
   must not require renaming tokens.
2. UI chrome that refers to a board object uses that object's token
   (`parcelAccent`, `dockAccent`), so the chrome and the board agree about what
   each thing is.
3. A second palette, if one is ever sold, is a new `CourierColors` constant and
   nothing else. Anything that would need a code change to re-skin belongs in a
   token instead.

## Chrome

The surrounding UI is drawn in the same language as the board, so the two do not
look like two products:

- Every raised UI surface uses the accepted V02 construction from D-046: a
  light maple face inside a dark iron structural rim. The face has quiet
  lengthwise grain, a broad upper-left lift and a lower-right contact shade;
  the iron has a narrow cold catch above and a dark weight below.
- Every pressable control keeps a hard offset contact shadow in `shadowHard` —
  no Material elevation tint. Pointer-down moves the face into that shadow and
  compresses it by 2.5%; the child keeps its native tap, keyboard and semantics
  behaviour.
- A disabled control keeps the shape but drops to a hairline `slotEmpty` border
  and a `stage` fill. Material's grey belongs to no palette here and is
  overridden for every button type.
- Command icons are vector geometry, never text glyphs (D-015). The `[1]`
  procedure-call marker draws its numeral as strokes for the same reason: a
  `TextPainter` would quietly reintroduce a font dependency.
- Where the keyboard is, a control wears a focus ring (D-069): an accent line
  2.5 dp wide, 2 dp outside its corners, or a circle round a bare icon. It is
  drawn only while the keyboard is in use, never after a click or a tap, and
  it does not animate. Every key built on `CourierPressSurface` has it; the
  few controls that are not built on one wrap themselves in
  `CourierFocusRing`. A control the keyboard brings into view comes with its
  whole ring and a little page beyond it, never cut along a scrolling edge.

The canonical component sheet is
`docs/art/reference/accepted-ui-v02.png`. `docs/UI_MATERIAL_SYSTEM.md` records
the construction, token roles, component mapping and motion timings. The sheet
is a target for treatment and hierarchy, not a source bitmap to stretch behind
widgets: geometry remains scalable Flutter code.

## Reusable surface grammar

`docs/art/reference/accepted-floor-board-512.png` is the accepted calibration
surface. New buttons, panels, badges, slots and future board objects must derive
their material treatment from it instead of inventing another bevel.

### Layer order

Use these layers, omitting only those that do not apply to the object:

1. soft contact shadow, displaced down and slightly right;
2. dark warm outline/frame (`#3B2A1E`);
3. base material colour or raster texture;
4. broad, low-contrast light from upper left and shade at lower right;
5. a thin, irregular highlight along the top and left;
6. sparse elongated wear following the edge, never crossing it like hatching;
7. content, icon or label;
8. fasteners or badges that physically sit on top.

The light direction is fixed. Do not mirror highlights with layout direction,
rotate them with an icon, or place equal white lines on all four sides.

### Scaling from the accepted board

The 512×512 reference contains a 480 px board and a 472 px inner field. Its 3×3
floor uses 156×156 px tiles and two 2 px joins. Treat these as ratios:

| Property | Reference | Scalable rule |
| --- | ---: | --- |
| dark join | 2 px at a 160 px cell pitch | 1.25% of cell; at least one logical pixel |
| tile corner | about 4.8 px | 3% of cell |
| broad tile relief | about 9 px | 5.5–6% of face |
| frame core | about 8 px | 5% of cell |
| fine edge catch | about 1 px | 0.5–0.8% of cell |
| corner-catch offset | 2 px outward | 1.25% of cell |
| screw head | about 12 px diameter | 7.2% of cell |

Repeated dividers are computed once from shared boundaries. Never round the
position and width of every repeated element independently: that produced
alternating one- and two-pixel seams in the rejected study.

### Buttons and compact controls

- Keep the existing ink-outlined sticker silhouette and hard press motion.
- Use one broad upper-left lift and one lower-right shade; neither may exceed
  the outline in contrast.
- A small control gets one continuous edge catch, not several flecks that turn
  into visual noise.
- The pressed state moves into the contact shadow and reduces the highlight;
  it does not merely darken the fill.
- Icons remain flat and high-contrast above the material. Texture never crosses
  an icon or reduces its 29 dp silhouette.

### Panels, plaques and status chips

- Panels use quieter texture and shallower relief than the board. They support
  reading rather than competing with the puzzle.
- A plaque may use elongated top/left wear and rare edge chips, but damage must
  follow the edge and occupy less than 5% of its perimeter.
- Repeated cards share geometry and lighting. Variety belongs in subtle raster
  texture, never in different padding, border weight or baseline alignment.
- Status meaning remains shape/text-first. Surface colour is atmosphere, not
  the only state cue.

### Raster material rules

- Work at 512×512 per full-detail source tile and decode at native resolution.
- When a contour or defining facet disappears after reduction, redraw a
  compact LOD with fewer marks and heavier ink; do not sharpen or repeatedly
  resample the detailed source.
- For a strong small silhouette that still changes edge phase, bake target-size
  mips offline and select the nearest larger physical source. Parcel, paper and
  steel use 24/32/48/64/96/128 px regions; every turntable layer uses the same
  ladder in its dedicated sheet; the robot uses
  48/64/96/128/192/256 px widths.
- Downsample once, directly to the final physical cell size; do not resize an
  assembled preview a second time when judging texture.
- Keep large marble variation gentle, suppress fine neutral grain, and retain
  high-contrast cracks and chips as raster detail. Their density is the
  owner's call and was settled at roughly one per tile (D-049); do not thin
  them out to match an older draft of this line.
- Do not bake seams, outside borders or screws into reusable tile files. Those
  belong to board geometry and must scale with the layout.
- Validate the written PNG bytes by decoding the saved file, not only the image
  object held in memory.

## Non-colour redundancy

Colour never carries a rule on its own. Every meaning is also carried by shape:

| Meaning | Colour | Redundant cue |
| --- | --- | --- |
| Robot facing | red bumper | the normal crescent or damaged straight bar, both front-mounted eyes and the whole rotating chassis |
| Robot carrying | orange crate | a crate seated on the recessed cargo deck, held by two rails without covering the eyes or bumper |
| Parcel | amber | a taped crate — the tape cross is the identity |
| Delivery dock | mint | a dashed border and a downward double chevron |
| Wall | warm brown | a raised block with a lit top, a mortar line and a contact shadow |
| Blocked cell | red | a cross over the cell, or a bar inside the board edge |
| Instruction running now | accent fill | inverted slot colours, highest contrast in the strip |
| Instruction that failed | red border | a `!` badge on the slot |
| Delivered | green | a tick badge above the robot, plus text |
| Level locked | muted | a padlock icon and explicit text |

## Board drawing

Geometry is expressed in fractions of one cell so it scales from a 3×3 board to
a 7×6 board without special cases. `BoardGeometry.fit` picks the largest square
cell that fits the widget and centres the plate.

- **Floor** — six deterministic 512×512 marble tiles, alternating light/dark
  anchors (`#FCDEA7` / `#F8D38D`). Fine grey grain is reduced to one tenth of
  the study baseline; large cracks and chips are frequent and legible, about
  one per tile (D-049). The
  upper-left/lower-right relief is the accepted ×2 intensity at half the first
  study's width. Straight joins are equal-width and use the frame ink
  `#3B2A1E`; rounded corners widen only locally at intersections.
- **Wall** — a raised block: lit top, shaded front, one mortar line, contact
  shadow.
- **Dock** — a raised mint platform with a contact shadow, shaded lower body,
  narrow bevel, inset face, dashed border and a drop chevron; after a delivery
  it shows the crate and a tick. Its volume comes from broad surfaces rather
  than studs or small fittings: the robot parks here and the crate lands here,
  so the centre must stay quiet and readable.
- **Parcel** — a taped crate in relief. A parcel sharing the robot's cell is
  nudged towards the middle of the board so it peeks out from behind the
  chassis instead of vanishing, which is how several early levels start. At
  useful sizes its top carries sparse cardboard-fibre marks, two flap seams and
  a blank shipping label; these details are omitted before they can muddy the
  tape-cross silhouette on a narrow phone board.
- **Robot** — one north-facing raster character is rotated as a complete unit:
  chassis, eyes and pupils, antenna, rear cargo deck, crescent bumper and both
  tread housings. No visible detail remains square to the screen. The eyes and
  a small red crescent with tapered ends establish the front; a carried crate
  sits behind them under two retaining rails. A cobalt-blue inner rim separates
  the forehead panel from the dark outer ink at every raster mip. Each dark
  inset tread channel has
  exactly five broad monochrome Canvas bars. Only their phase is animated; the
  already-rotated housings do not expose wheels or highlighted pebble-like lugs.
  After a collision the crescent becomes a short straight bar and a restrained
  gray-beige concrete-dust veil mutes the broad blue faces and lightly powders
  the tracks; the cobalt inner rim stays blue so the character does not collapse
  into one gray shape.
- **Ice** — an irregular, low puddle with a translucent blue under-edge, fixed
  cracks and an upper-left rim catch. Two swept highlights slide during a
  movement beat without changing that silhouette.
- **Conveyor** — a recessed metal bed around a rubber belt, with four rail
  fasteners and raised two-tone slats. The slats wrap seamlessly during a
  movement beat while the enamel direction arrow stays stable and readable.
  The animation illustrates the rule; the simulator still decides movement.
- **Turntable** — a stationary square steel base and circular insert, visibly
  separated by a recessed well. The circle carries a broad, near-closed
  clockwise or counter-clockwise arrow cut into the same unpainted metal, plus
  four raised triangular jack points. Left and right each have one drawn disc.
  The painter composes the base and the transparent disc for the plate's sense,
  turned by whole quarters; the quarter changes once, halfway through the
  robot's turn, while the robot covers the disc (`docs/ART_SPEC.md`).
- **Balloon** — a quiet bob while the board is in motion and a short radial snap
  when burst. The old balloon is retained for that transition so it cannot
  disappear a frame before the effect begins.
- **Route** — the cells already visited, drawn as a line over a casing in the
  board colour so it cuts cleanly across grid lines, with a ring at the origin.
- **Blocked** — a cross over the cell the robot could not enter. Driving off the
  board is the same failure with no cell to mark, so it is drawn as a bar inside
  the edge of the last cell that is on the board, clamped to the plate.

## Future cell vocabulary — design only

The following is a visual contract for D-024's unbuilt cells, not a gameplay
contract. It adds no schema value, simulator state or solver rule. The sketches
live in `tool/visual_design_studies.dart`. The 29dp legibility gate is rendered
as `17-future-cell-vocabulary.png`; the same painter is rendered at review scale
as `22-specialized-cell-details.png`, including second motion phases for the
accelerator and conveyor. Its turntable is now only a historical sketch; the
shipped layered raster above is authoritative.

The hard case is a ten-column board on a 360dp phone: one cell is about **29dp**.
At that size a texture, a tiny badge and hue are supporting cues only. The outer
mass inside the square must identify the rule in greyscale.

### The four movement modifiers

They always appear beside one another in the study, at 29dp, because reviewing
each at a comfortable icon size would miss the actual ambiguity.

| Cell | Primary silhouette | Supporting cue | It must not resemble |
| --- | --- | --- | --- |
| Ice | an irregular, flat puddle with open rounded edges | two long swept sheen strokes | a machine or a raised plate |
| Sand | a heavy lower mass with a two-hump dune ridge | one nested drag ridge | ice's full-cell slick shape |
| ×2 accelerator | an isolated pair of solid launch chevrons | accent fill; multiplier is repeated in the status chip after pickup | a belt covering the whole cell |
| Conveyor | a full inset rectangular roller bed | repeated cross-slats and one imposed direction arrow | the accelerator's free-standing chevrons |

This yields four different nouns before colour is considered: **puddle, dune,
chevrons, machine**. Animation may reinforce them — sliding sheen, a small sand
settle, a pickup pulse, advancing slats — but no still frame depends on motion.

### Other planned cells

| Cell/state | Shape rule at 29dp |
| --- | --- |
| Fog, unseen | one opaque scalloped cloud mass covers the cell |
| Fog, visited | the centre is clear and only two broken corner wisps remain; the route continues as the existing solid centre line, so “revealed” cannot become a second trail |
| Button and door | different object silhouettes share one oversized cut-out emblem. The first pair uses a diamond in both the pressure plate and the door; further pairs use circle/triangle emblems plus notch count. No wire crosses the board |
| One-way floor | an asymmetric backstop/channel silhouette plus a forward arrow; turning the board to greyscale still leaves a blocked side and an open side |
| Portal pair | a heavy ring with the same two rim notches on both distant cells; the swirl is secondary and facing remains outside this visual proposal |
| Pit | an irregular broken rim around a dark oval; it is negative space, not another filled floor material |

Pair identity is therefore redundant: colour, the same large emblem and the same
notch pattern agree. The emblem is part of each object's main face rather than a
tiny corner label. This makes a remote button-door relationship visible without
drawing a wire that would be confused with the executed route.

## Ambient decoration

`BoardDecor` puts at most three small things on the floor — a paper ball, a
dropped bolt, and a spider that scurries aside as the robot approaches. They
exist so the board reads as a place. The three kinds are dealt rather than drawn
independently, so a board never comes up with the same object three times.

A drawn crack used to be a fourth kind, from before the floor sheets carried
their own. It is gone (D-053): two cracks made of different material on one
board is a defect, not seasoning.

They are bound by three rules, and a test enforces each:

1. **Deterministic.** Chosen from a stable hash of the level ID, not from
   `Random` and not from `String.hashCode`, which Dart does not promise to keep
   stable across versions. A floor that reshuffled itself between frames or
   releases would pull the eye away from the puzzle.
2. **Meaningless.** A cell that carries a rule — a wall, ice, a conveyor, a
   balloon, a turntable, the dock, the parcel, the robot's start, or any cell
   touching the dock — is never a candidate, and every item is drawn beneath
   the route, the props and the robot.

   The turntable is the one that was missed. It arrived after this rule was
   written (D-059) and it is drawn as floor rather than as a thing standing on
   the floor, so it read as a free cell until 2026-09-25. No shipped level had
   come up that way, and a 5×5 board with one disc does on its second deal.
3. **Sparse, and mostly in the corners.** `BoardDecor.maxItems` is 3 and a
   board carries one, two or three. The bolt and the spider sit in a corner of
   their cell rather than near the middle: the route is drawn through cell
   centres, so anything near one ends up with a line through it, and litter
   with a route drawn through it reads as meaning something — exactly what this
   is not allowed to do.

   The paper ball is the exception, and it earns it. It is the one piece that
   reacts to being driven over, so it lies near the middle where the robot
   actually goes (D-054). It still means nothing: being flattened changes what
   it looks like and never what the board does.

The spider's dodge is derived from the interpolated robot pose, not from a
separate animation clock. It costs nothing per frame and cannot drift out of
step with the board.

Where it runs matters more than that it runs. A spider heads for the nearest
corner of a neighbouring cell, and picks the neighbour the way an animal would:
away from the robot — except that "away" along the robot's own heading is not
away at all, it is staying in front of the thing. So when the robot bears down
the spider's own axis, and always when it drives right over the square, the
escape is out **behind** it, into the cell the robot has just left. A wall behind
sends the spider sideways instead, and one with nowhere to go stays put, which
is also what a real one does.

The heading comes from the trail, not from the facing. The facing swings while
the robot turns on the spot, and a spider that re-planned mid-turn would
teleport; the trail only changes when the robot actually goes somewhere.
`BoardPainter.critterEscape` is a pure function so this is unit-tested — the
interesting cases are exactly the ones a golden file cannot tell you about.

A bolt rattles and rolls a few degrees when the robot passes. The bolt and its
separate nut are matching cool steel: faceted hex faces, brushed blue-grey
highlights, a recessed hole and deep thread valleys. The phase comes from where
the robot *is*, not from a
clock, so both translation and roll stop the moment the robot stops. Two bolts
under one robot get different phases from their cells, so they never buzz in
unison. Travel stays under two per cent of a cell and roll under 4.3 degrees:
litter that moves farther reads as something the player can use.

The paper ball is deliberately not a white circle. Its irregular silhouette,
shaded lower facet, lifted torn flap and paired dark/light crease strokes make
it read as compressed paper under the same upper-left light as the board. It
does not animate: unlike a loose fastener or a living spider, still paper is the
honest material behaviour and keeps the board quiet.

Spiders do not all run the same way. Each is born with a variant, and it picks
between three temperaments: bolt at the first sign and coast, freeze and then
panic, or barely bother and never get all the way there. The top-down drawing
has eight jointed legs, alternating stride, a separate abdomen and head, four
eye points and short pedipalps. Its body turns into the escape path rather than
sliding sideways. It costs one `switch`; three spiders running one curve read
as one spider drawn three times, and that is the difference between decoration
and something alive.

The bolt used to be a tin can. At the size a cell actually gets on a phone a can
is a pale lozenge with a dark end, which reads as a cigarette butt rather than as
litter on a depot floor. A hex head on a shaft survives being a few pixels wide,
because the silhouette itself is the recognisable part — the same reason the
dock lost its corner studs.

## The hint

The level's line sits folded behind a control marked **Hint** (D-027), because
almost every line names the shape of the answer. Two levels pin theirs open, and
they are the two that teach the controls.

The folded panel keeps the open panel's box, border and padding, so opening it
grows the text rather than swapping one shape for another. When the player has
been stuck long enough — two minutes, or three runs that delivered nothing — a
strip appears directly above it with an arrow pointing down at the chevron. The
arrow is the point: it teaches where the hint lives, so the next time the player
goes to it themselves. Nothing about it blocks the board.

## Motion

Motion is presentation-only. `Simulation` produces the same result whatever the
animation does; `BoardView` interpolates between the discrete states the session
publishes and never feeds anything back into the domain.

| Transition | Duration | Curve | Must not |
| --- | --- | --- | --- |
| Move between cells | 82% of the step duration | `easeInOutCubic`, continuous five-bar tread travel and two small chassis beats | outlast the step window |
| Turn in place | same | `easeInOutCubic` with the two tread belts counter-rotating | take the long way round; the shortest turn is used |
| Turntable arrival | last 38% of the eased movement beat, after the robot has driven in | robot turns continuously; the disc changes quarter once, at the midpoint of that turn, the same way round as the robot | begin turning before arrival, sweep the disc through in-between angles, turn the disc against the robot, or move the square base |
| Collision nudge | same | half sine | move the robot into the blocked cell |
| Pickup | first 55% of the step | `easeInOutCubic` arc | draw a loose and carried crate at the same time |
| Delivery | last 45% of the step | `easeOutCubic` arc and settle | delay the next instruction |
| Balloon burst | same | radial `easeOutCubic` snap | change collision rules from the painter |
| Spider escape | same | eased robot-relative path plus alternating leg stride | acquire a separate gameplay clock |
| Button press | 85 ms | `easeOutCubic`, 2.5% scale and 4.5% downward travel | replace native tap, keyboard or semantics behaviour |
| Program edit / reset | none | — | animate; the board snaps back to the start |
| Command pad collapse while running | 160 ms | `easeOutCubic` | hide the run controls |
| Coach arrow (D-066) | 690 ms each way, repeating while it points | `easeInOut`, 8 dp down | move when motion is removed |
| Focus ring (D-069) | none | — | fade, grow or pulse |

The step duration comes from the session and follows the playback speed control
(0.5× / 1× / 2×), so slowing execution down slows the animation with it.

When the platform "remove animations" accessibility setting is on, the board
jumps between states and the command pad collapses instantly. Nothing is hidden
by that: every state the animation passes through is also readable as a still
frame, which is the same property the screenshot tool relies on. Tactile button
feedback becomes instantaneous as well, the selected program row lifts at once,
and the coach arrow stands still at the top of its swing -- still drawn, still
over the key it asks for, and still moving on to the next key when the lesson
does (D-069).

All distances, line weights, relief depths and animation offsets are expressed
as cell or widget fractions. The same composition code therefore serves board
thumbnails, 3×3 through 7×6 levels, the 360dp phone floor, ordinary tall phones,
and the 640dp-wide extension/tablet column. Flutter decodes source art at native
resolution and samples it directly into the final physical cell. The generated
board props have one independently drawn compact tier selected at 128 physical
pixels and below. Parcel, paper and steel additionally select the nearest
larger prefiltered mip in that range. The turntable composes two layers from a
dedicated 24–128 px sheet, and the raster robot has its own 48–256 px ladder.
Selection uses logical size multiplied by device pixel ratio, so a small prop
can use target-sized art beside a full-cell terrain sprite that still uses the
detailed tier.

## Typography

The system font, with no display family bundled. What is bundled is script
coverage: twelve Noto files, six faces in regular and bold for the scripts the
engine's own font cannot draw, cut to the glyphs the translations use and loaded
only when something is about to be drawn in them (D-061, D-067). A cartoon face
would be nice and would cost download size on a build that has not yet passed
its fun gate; the decision is deferred until there is evidence the game is worth
shipping. [Note, 2026-09-17: there is no fun gate any more (D-064); the evidence
is now the drop-off curve.] Weight and size carry the hierarchy instead.

Line height is Material's -- 1.33 to 1.5 of the size, and 1.35 for the
paragraphs the game spaces itself, the hint and the review invitation -- for
every script but nastaliq. Nastaliq hangs and climbs, and its face asks for
2.5 em a line. Held to Material's, a wrapped hint ran line through line, a
level's name stood over the top of its plaque and "مرکزی" touched the top of its
row. So an Urdu reader's theme hands the line height of every text style to the
face (`CourierTheme.forLocale`, `ScriptFonts.setsOwnLineHeight`), and a screen
that spaces its own lines asks `CourierTheme.lineHeight`, which gives way to the
face. Nothing less is enough where one line stands over another: every Urdu
string, wrapped at phone widths in both weights, keeps each line clear of the
next at the face's height, while at 2.2 em eight pairs of lines still ran into
each other and at 2.0 em forty-four. The hint's bulb, flag and chevron are
lowered to the middle of its first line; held to the top of a 35dp nastaliq
line they stood ten dp above the word "اشارہ".

A line with no line under it has nothing to run into, and the face's height on
every label cost a phone's board a third of its cells. So on the level screen a
label that stands on one line is held, by a forced strut
(`CourierTheme.oneLine`), to a height at which its strokes, which stand past
its line box, still keep clear of the panel that holds it, of the clip and of
the text around it at 100%, 115% and 130% text. Each was measured by drawing
every sentence the label can say, on every level:

| Label | Line | Why this height |
| --- | --- | --- |
| Status line | 1.95 em | At Material's 1.43 the tallest outcome stood over the console's top edge from 115% text, and at 1.8 it touched it at 130%. At 1.95 it keeps 1.75dp at 130% text, 3.25 at 115% and 4.75 at 100% |
| Count under a level's name | 1.45 em | At Material's 1.33 it came to half a dp off the plaque's lower rim at 130%. At 1.45 it keeps 1.5dp |
| "مرکزی" beside its slots | 1.95 em | The tallest line that stands with its count beside one 44dp row of slots, so the row is no taller than English's. Its tail keeps 1dp off the count; at 1.75 it touched it at 130% |
| A key's name, the note under P1 | Material's | The key is taller than its name, and keeps 2dp round its strokes. The note's strokes hang into the 10dp above the keys and keep 2dp of it |
| "اشارہ", folded | 1.35 em | One short word, inside its line box |

A label that wraps takes the face's height again. At the normal text size no
status sentence a player can reach wraps on a 360dp phone (see the one-line
budget below); above it the status line does, in Urdu and in English both, and
that is where the fallback earns its keep. The level's name
keeps the face's height too: its strokes climb to within 2.75dp of the plaque's
rim at the normal text size, and 1.25dp at 130% -- the worst of the 50 is level
29's, "جو کچھ ہے، سب لگا دیں". So the title bar, 68dp in every other language,
is 85dp at the normal text size.

Handed to the face, a line is as tall as the tallest face on it. Any line with
Urdu on it is nastaliq's. A line of Latin alone in an Urdu reader's game -- a
slot's number, "P1", "Courier Bot" and its version, the English licences on
the licence page -- takes Roboto's own height, about 1.17 em, where every other
reader has Material's 1.33 to 1.5. It is Roboto's natural spacing, and the one
page made mostly of it, the licence page, also carries Urdu -- its title, the
publisher's line, each package's count -- which Material's heights would
squeeze again.

The price is paid on a phone in Urdu: 17dp of title bar, 7dp of status line
and, when the hint is open, 16dp for each of its lines. A desktop tab's board
stands beside the column and does not change, and no other language moves by a
pixel. Where the room comes from depends on whether the console has reached its
cap (Layout):

- **390×844 and taller.** The console is under its cap, and all of it comes out
  of the board. Level 29's cells with its hint open are 47dp at 390×844: 56
  before nastaliq had its height, 37 with every label at the face's. The worst
  cell on any level, with the hint as the level opens, is 39.8dp at 390×844
  (43.8 in English), 51.7 at 412×915 and 54.5 at 430×932.
- **360×640.** The console is at its cap. The bar's extra height and the status
  line's come out of the board, as far as the board has room beyond what the
  hint needs to open into (120dp: four nastaliq lines less the folded row);
  counted against the console, they put the first row of keys under the run
  row. So at the normal text size, **while the status line stands on one
  line**, the first row of keys stands on every level exactly where it does in
  English: in view, but for the twelve levels with a P1 whose MAIN takes two
  rows (8, 11, 13, 20, 29, 30, 34, 40, 41, 42, 44 and 50), where the names show
  and the foot of the keys is under the run row, and 12 and 33, where the pad
  scrolls further in every language. The worst cell is 20.6dp with the hint as
  the level opens (24.7 in English). Opening the hint is what the board pays
  for keeping those keys: its three nastaliq lines are 48dp taller than
  English's and all of it comes out of the board, so level 50's cells go to
  7.7dp with its hint open (22.2 in English).
- **The status line stands on one line, and the translations are what keep it
  there** (D-073). `GameArrangement.consoleGrowth` is measured from a status
  line of one line and has no width to check that against, so a sentence that
  wrapped took the face's height instead and the pinned status grew 43dp. Where
  the console is at its cap (360×640) that came off the part of the console that
  scrolls and the pad dropped with it, putting the key names 36.7dp under the run
  row on levels 29 and 50; where it is under its cap (360×800) the console grew
  and **the board shrank mid-play**, level 50's cells going 39.0 to 30.4dp while
  the player was editing. So every status sentence a player can reach is written
  to stand on one line in the narrowest column the game supports. The budget is
  the slot the sentence is drawn in: 293.0dp on a 360dp column, and 291.0 for the
  section-full sentence, whose row carries the 20dp rail icon where every other
  state carries an 18dp one. A test holds thirteen sentences to it: the eleven
  statuses a player can reach, and "section is full" for both sections. The tightest margin left is 6.5dp, on the level
  as it opens. Nothing is reserved off the board: the state that moved the pad
  was removed rather than paid for, and filling MAIN now moves no key and no
  board by so much as half a dp, in either language, on either window. The
  sentence a player cannot reach is left out: `statusDemo` needs
  `GameSession.playDemo`, which nothing under `lib/` calls -- `showDemo` only
  sets the coaching flag (D-066).
- **Above the normal text size the status is two lines in the default state**,
  in Urdu *and in English*: of the sentences a player can reach, two Urdu and
  eight English wrap at 110% on a 360dp phone, and nine of each at 130%. So
  there is no state change left to hold there, and the layout is not taught
  about wrapping. The status paragraph's swing between states is 48dp in Urdu at
  110% (78.0 against 30.0) where English's is 22 (44.0 against 22.0): the defect
  is shared and amplified by the face, and it is stated here rather than fixed
  in Urdu alone.
- **At 130% text** there is no room beside the opening hint, and the bar and
  the status line come out of the console, as the rest of the column does in
  every language at a large text size. This is where Urdu is furthest from
  master, and levels 1 and 2 were the worst of it, because a guided level's
  instruction is pinned open (D-066) and three nastaliq lines at 130% filled
  the column:

  | 360×640, 130% text | master (Urdu) | before the floor | **now** | English |
  | --- | --- | --- | --- | --- |
  | Level 1, pinned instruction | 48.3dp cells | 11.3dp | **49.0dp** | 57.3dp |
  | Level 2, pinned instruction | 27.0 | 19.0 | **35.8** | 23.3 |
  | Level 10, hint folded / open | 35.8 / 19.5 | 35.8 / 7.5 | 35.8 / **7.5** | 35.8 / 17.0 |
  | Level 29, hint folded / open | 35.8 / 19.5 | 35.8 / 7.5 | 35.8 / **7.5** | 35.8 / 23.3 |
  | Level 50, hint folded / open | 28.6 / 15.6 | 28.6 / 6.0 | 28.6 / **6.0** | 28.6 / 13.6 |
  | First key row, levels 10 / 29 / 50 | 31 / 73 / 73dp under | 97 / 135 / 135 | **97 / 135 / 135** | 35 / 77 / 77 |

  **115% is now the worst text size on the two pinned levels, not 130%** — the
  one thing on this page most likely to be read as settled and is not. The
  floor is a floor: under 20dp a cell it folds, above it the manual stands. At
  115% level 1 opens on three nastaliq lines at 24.3dp a cell and level 2 on
  two at 22.0, both above the floor, both smaller than the same level at 130%
  where the fold fires. Measured on a 360×640 phone, band as the level opens:

  | Urdu, 360×640 | 100% | 115% | 130% |
  | --- | --- | --- | --- |
  | Level 1 | 61.7dp, 2 lines | **24.3dp, 3 lines** | 49.0dp, folded |
  | Level 2 | 24.5dp, 2 lines | **22.0dp, 2 lines** | 35.8dp, folded |
  | English level 1 | 74.0 | 62.3 | 57.3 |
  | Worst cell over all 50 levels | 20.6 | 22.0 | 23.8 |

  With a phone's own bars in the way (48dp top, 24 bottom) level 1 at 115% is
  **20.3dp** on a 360×700 window, 0.3 above the floor; on 360×640 the bar grows
  94 → 142dp and it folds instead, at 48.7. This is recorded and accepted for
  now rather than fixed, because raising the floor means folding the manual at
  a text size far more people use, and that is the owner's call on a render
  they have seen (D-074, status `proposed`).

  **A board in the column now keeps 20dp a cell while the level stands as it
  opened** (`GameArrangement.boardFloor`, D-074). The board had been the pure
  remainder: the instruction band was offered unbounded height and whatever it
  took was gone. It is now offered only the room above that floor, measured
  against the console as the level opened, and a pinned instruction that will not
  stand in that room shows **the folded row the other 48 levels show** — the same
  word, bulb, chevron and tap, at the same 1.35 em strut — which one tap opens in
  full, at full size, with every line. Nothing is cut or hidden:
  `_ObjectivePanel.maxLines` never fires on a phone — 0 paragraphs cut in the
  590 rows measured at 360×640 over all 50 levels at 100%, 115% and 130% text,
  in Urdu and English, band as opened and opened, of which 296 are the Urdu
  half. Level 1's Urdu instruction is three lines, not four.

  20 is the floor the game already keeps everywhere else. Over all 50 levels at
  360×640, every level but the two pinned ones already opened at 20.6dp a cell
  or more at 100%, 115% and 130% text, and it is below every other script's
  worst pinned cell (English and Hindi 23.3, Arabic 27.0), so the floor never
  asks the board to be larger than an English reader's on the same screen. The
  worst opening cell over the catalogue goes from 20.6 / 22.0 / **11.3** to
  20.6 / 22.0 / **23.8** at 100 / 115 / 130%.

  A hint the player opened is their choice and takes the room it needs, as it
  does in every language, so that state keeps no floor. Its worst cell over the
  catalogue is recorded rather than enforced: 7.7dp at 100% (levels 48–50),
  6.7 at 115% (16, 32, 34) and 5.0 at 130% (11, 16, 26, 28, 32, 34).

  The fold fires on exactly two rows of the 296 Urdu rows measured at 360×640,
  and **on nothing at 844×390**, where the board stands *beside* the column.
  The floor is a claim on the column's height and a board beside the column
  takes none of it, so a ceiling there would hide a manual and buy the board
  nothing: level 1 is 60.0dp a cell and level 2 45.0, folded or not, at every
  text size, in Urdu and in English alike. The manual therefore stays open
  there, and the console pays for it — in Urdu at 130% level 1's first key row
  sits 97dp under the run row with the Forward key's name 83 below it, and at
  115% 72 and 56.5. The console scrolls, so nothing is unreachable, but a new
  player at a large text size on a landscape phone scrolls to see what the
  first key is called. That is the price of not hiding a manual to buy a board
  nothing, and it is stated here rather than discovered later.

## Layout

The screen is a column and a board. The column holds the header plaque, the
objective and the console — the status line, the program strips, the command
pad and the transport controls — and all three share one width: 640dp
(`courierColumnWidth`), or the window's width when that is narrower. Nothing in
the column is scaled for a bigger window; a key on a desktop is a phone's key.

The board stands in one of two places (D-070, the owner's design):

- **Vertical** — a phone held upright, and any window without room beside the
  column. Three bands in a centred column: objective at the top, a floating
  board, the console at the foot.
- **Horizontal** — a desktop tab. The column and the board stand side by side,
  the column on the reading side with the header at the top and the console at
  the foot, and the two are centred in the window as one group. The board is as
  big as the window's height and the width beside the column allow, up to 192dp
  a cell and 960dp along its longer side, with 12dp of paper all round it —
  which is also the gap between it and the column. A window with more room than
  that shares the rest out either side of the group, never between the column
  and the board: at 1920×1080 level 50 is 960dp with 148dp of paper either side,
  and in a 1280×800 tab, where the board fills the width, the column stands at
  the window's edge. The 960dp is what keeps a long board from doing the same
  on a large window: a board seven cells long, held only by its cells, filled
  the width of a 1920×1080 window and pinned the column to its edge. With it,
  every level has at least 148dp of paper either side at 1920×1080 and 468dp at
  2560×1440, and nothing in a 1280×800 or 1366×768 tab changes.

Whichever gives the board the longer side wins, each measured with its best
quarter turn; a tie stays vertical. The choice is a function of the window, the
level's board and the column as the level opens: the hint's and the console's
heights are measured on the level's first layout, and every later decision,
for a resized window too, is taken on those. A hint opening or a status line
wrapping can shrink a board in the column but never moves it across the screen
or turns it, and a window stands the same way however it was reached. The
column is on the reading side and the board after it — the owner's choice of
2026-09-17, the one constant `BOARD_ON_LEADING = false` — and the whole group
mirrors in Urdu and Arabic.

- The board keeps its aspect ratio; it never stretches cells. In the column a
  cell stops at 96dp and the board is centred in the space left; beside the
  column a cell stops at 192dp and the board's longer side at 960dp, so a
  seven-cell board's cells stop at 137dp. Both boards are compared at their
  ceilings when the arrangement is chosen. Because 192 is twice 96, and 960 is
  more than a board up to nine cells long can be in the column, the ceilings
  beside the column never hand a window back to the column. A board that meets
  the 960dp either way round is a tie and keeps the way it was authored.
- The console sits at the foot of the window in both arrangements — the owner's
  choice of 2026-09-17 — so nothing that changes above it moves a key. When the
  review invitation arrives in it (D-052), the console keeps its height in the
  column, so the board does not shrink at the moment of a delivery, and beside
  the board it grows up from the foot to show the whole invitation.
- The console is capped so the board always keeps room. When the content does
  not fit — a short screen at a large text scale, or a 360×640 phone in Urdu on
  a level with a long program (Typography) — the editable middle of the
  console scrolls and the status line and run controls stay pinned. The cap is
  taken under a 68dp header: a taller one, as Urdu's is, takes its extra height
  from the board, as far as the board has room beyond what the hint needs to
  open into.
- The objective is clamped to four lines (`_ObjectivePanel.maxLines`), folded
  to one until the player asks for it, and ellipsised past the fourth. That
  clamp never fires on a phone: measured over all 50 levels at 360×640 at 100%,
  115% and 130% text, hint folded and open, **0 of 590 paragraphs are cut**.
  Urdu reaches three lines at most. English sits *on* the fourth on seventeen
  levels — 3, 7, 10, 14, 15, 16, 17, 24, 25, 28, 32, 41, 43, 44, 45, 48 and 50,
  all at 130% with the hint open, and 24 and 25 at 115% too — at the clamp but
  not past it. A third of the catalogue one line from being ellipsised in
  English is a different risk picture from one level, and it is the reason a
  pinned band that *would* exceed the clamp folds rather than losing its end
  (`_ObjectivePanel._standsIn`). So nothing on a phone is ellipsised, and what
  bounds the band in practice is the board's floor (D-074), which is a bound in
  dp.
- Everything fits on one row down to a 360dp-wide phone. There is a regression
  test for 360×640dp at 1.3× text scale, and `board_arrangement_test` holds the
  arrangement, board size and column position at 1280×800, 1366×768,
  1920×1080, 2560×1440, 390×844 and 360×640, every board shape beside the column
  on the four desktop sizes with the paper either side of it on the two large
  ones, no overflow at 1024×600, 800×600 and on an 844×390 phone on its side,
  the mirroring in Urdu, and the first level's coach arrow over its key beside
  the board. A 740×360 phone on its side still leaves the board in the column
  and overflows the console's foot by 18dp; that predates D-070.

### A second procedure without a program tree

From level 20 the visual design must be able to hold `MAIN`, `P1` and `P2`, with
`P1` allowed to call `P2`. This remains a proposal until the domain and solver
work accepts the rule.

The third row does not stack another copy of today's card. All program sections
share one outlined panel:

- each row is about 44dp high, with 3–4dp between rows;
- the separate 10/8/10dp card padding disappears;
- the 62dp title-and-count block becomes a 44dp left rail (`MAIN`, `P1`, `P2`
  over `used/limit`);
- visible slots become 38–40dp with a 44dp hit region; command glyph line weight
  stays unchanged;
- only the row being edited receives the pale accent fill, so three rows do not
  read as three selected cards;
- the explanatory sentence under P1 leaves the permanent console after its
  teaching moment; it belongs in the first P1 lesson/hint, not under every
  program forever.

`[1]` and `[2]` remain ordinary vector command glyphs inside slots. A call from
P1 to P2 is therefore shown literally as `[2]` in P1, never as a branch. During
execution the `[2]` slot keeps a small accent pin while the P2 rail and current
P2 instruction take the normal active treatment. That pair of highlights says
“entered here, running there” without a connector, indentation or expanded call
stack. P2 may not call another procedure in this proposal.

The 360×640dp / 1.3× study is committed as
`tool/shots/18-three-row-program.png`. Three compact rows occupy approximately
the same height as two individually padded rows plus today's permanent P1 help
line.

### One line, and it says the news

The console has one status line and it carries one thing at a time. Two things
are often true — the run hit a wall *and* the row the player is editing has no
free slot — and the line is not allowed to grow a second one to say both, so
the order is fixed (D-075):

1. what the run did: delivered, blocked, nothing to pick up, carried in a loop,
   ended undelivered;
2. where a stepped run has got to, and that a stopped one was stopped;
3. that the program calls P1 and P1 is empty;
4. that the row being edited is full — **the advice**, which is what the line
   says when the console has nothing else;
5. and, while the guided first level is teaching, what the lesson is asking
   for, which outranks the advice because the lesson filled the row itself
   (D-066).

The advice is not weakened by losing: every edit clears the run's outcome, so
writing over a slot on a row that is still full puts "MAIN is full" straight
back, at the moment it is worth reading rather than at the moment the robot is
nose-first into a brick wall. `tool/shots/04-blocked.png` is that moment and
was the evidence.

### Actionable status and ×2 charge

The parcel badge was removed by D-045 after the parcel became visible on the
route. Do not reintroduce it to balance the row or to preserve non-actionable
copy. If the future charge mechanic ships, charge is durable planning state and
belongs in the status line rather than on the 29dp robot. The line then has:

1. outcome icon;
2. flexible live message, allowed to use two lines before ellipsising;
3. only while charged, one non-wrapping bolt-shaped `×2`, `×4` or `×8` plate.

The word “Charge” is in semantics/tooltip copy rather than repeated visibly.
The multiplier is shown directly because three collected ×2 cells are not
“three pips”; they are the materially different state ×8. The old two-chip
study `tool/shots/19-dual-status-line.png` remains historical layout evidence,
not a target for the parcel UI.

### Wide, low boards

A width-bound 4×3 plate must not float between two equal empty bands. It aligns
to the top of the board band, next to the objective, leaving **one** lower
gutter. That gutter is deliberate elastic space: today's two-row console leaves
it visible, while the future P2 console can grow into it without shrinking the
cells.

Do not fill the gutter with warehouse scenery, extra grid marks or decorative
objects. At this scale those become false cells and undermine the board's
boundary. `tool/shots/20-wide-low-board.png` records the composition proposal;
the current `GameScreen` uses the same top alignment immediately because it is a
presentation-only correction.

## Reviewing a visual change

`tool/preview_shots.dart` renders the representative screens, play states and
design-only future studies to `tool/shots/*.png` with the real engine, no device
required. `tool/store_shots.dart` separately records the four Chrome Web Store
screenshots and the small promo tile to `tool/store/`. It
writes its own 24-bit PNGs and decodes them back off the disk, so it needs no
`--update-goldens`, though the flag does it no harm:

```sh
flutter test --update-goldens tool/preview_shots.dart tool/store_shots.dart
```

**Look at the output.** The analyzer and the test suite pass on visually broken
frames; every serious defect in this redesign — a robot that rendered as a dark
blob, a screen-fixed face separating from its treads, a carried crate drawn
across the robot's eyes, and small raster edges that shimmered after reduction
— was found by opening the PNG and not by any check that could be automated
cheaply.

It is a developer tool, not part of the CI suite: it lives outside `test/` so
`flutter test` does not pick it up, and its output is not compared in CI, where
font rasterisation differs between machines. Regenerate the shots deliberately
when a visual change is worth recording, not on every edit.

Web remains the fast playtest surface for anything about feel and pacing that a
still image cannot show (D-013). Physical Android validation is still required
before a milestone, closed testing, billing work, or release.
