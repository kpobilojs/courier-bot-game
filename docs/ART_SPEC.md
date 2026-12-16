# Sprite specification

The board moves from drawn-in-code to illustrated art (D-030). This is the
brief: what has to exist, at what size, in what states, and the rules that make
twenty separately-drawn images look like one board.

Nothing here changes a rule of the game. `lib/game/domain/` is untouched by all
of it.

## The split: what becomes art, what stays code

Not everything should be a sprite. The dividing line is **states**.

| Stays in `CustomPainter` | Why |
| --- | --- |
| Robot transform, five tread bars, carried parcel and motion overlays | Runtime state; all visible robot art shares one continuously rotating local transform. |
| Route line and its origin ring | Drawn from the path at runtime, any shape |
| Collision burst and flying wall fragments | Contact geometry and animation state; the burst is generated at the physical impact point and debris exists only during a wall hit |
| Dock pulse, pickup pop, delivery badge | Animation over the art |
| Balloon burst | Twelve frames of nothing; a shader-ish effect |
| Every chip, button and panel | Already a scalable system; use the accepted surface grammar in `docs/VISUAL_DESIGN.md` |

| Becomes a sprite | Count |
| --- | --- |
| Floor tile | **6 variants** |
| Wall block | 1 accepted, variants only if repetition is visible |
| Ice | 1 accepted star-fracture tile |
| Conveyor belt bed | 1; corner deferred with its mechanic |
| Turntable plate | 1 stationary square base + 2 transparent circular discs (left, right), each turned in quarters by the painter |
| Balloon, intact | 1 accepted; burst remains code |
| Parcel | 1 |
| Dock plate | 1 |
| Litter: crack, paper, bolt/nut | 3 + 1 + 1 |
| Spider | 1 |
| Complete robot body | 2 registered north-facing states (normal and lightly damaged), each exported as six physical-size mips |

The shared generated material set actively exposes seven sprites: ice,
conveyor, wall, parcel, paper, steel bolt/nut and balloon, in addition to the
six floor tiles and two paper sheets. It has a detailed atlas and a compact
atlas. Ice, parcel, paper and steel additionally have six prefiltered
physical-size mips; the ice boundary is explicitly cobalt-blue in every tier.
The turntable has a dedicated layered atlas and mip sheet: one fixed square
base plus two transparent circular inserts, one per turn sense. The approved E unloading dock
and D flattened-paper state have dedicated mip sheets. Compact art keeps a
5–9%-of-object warm-black contour, larger defining highlights and fewer
internal facets; its wall is a lighter, less saturated dusty terracotta. Extra
subject variants arrive only when a real board review shows repetition. The
board frame and screws remain scalable in Canvas.

Each tread is a long rectangle in strict top projection with only a shallow
corner radius. It uses one continuous deep inset rubber channel and five broad,
evenly spaced monochrome crossbars spanning the full belt width and distributed
over its full visible length. Do not draw pill-shaped housings, vent slots,
exposed wheel circles, pebbled texture, individual lug highlights or other
small marks that can read as a plastic grille or loose stones at the 29 dp cell
size.

## Sizes

The largest a cell is drawn depends on where the board stands (D-070). In the
column — every phone, and any window without room beside it — a cell stops at
`ScreenLayout.maxCell`, **96 logical px**, which is **288 device px** at DPR 3.
Beside the column on a desktop window a cell stops at
`ScreenLayout.maxCellBeside`, **192 logical px**, which is **384 device px** at
DPR 2: still under the 512 px source, which is drawn from its own pixels or its
mips and is enlarged only above DPR 2.67. Beside the column a board is also
never longer than `ScreenLayout.maxBoardSideBeside`, **960 logical px**, so
there a board six cells long stops at 160 logical px a cell and one seven cells
long at about 137. A 1280x800 or 1366x768 window reaches 192 only on the
smallest boards (the 3x3 of level 9, and the 3x4 of level 1 at 1280x800); a
1920x1080 window and anything larger reaches it on every board up to five cells
long. The smallest: a ten-wide board on a 360 px phone is **29 logical px**.

- **Cell-sized art** (floor, wall, ice, belt, each turntable layer, balloon, dock):
  **512×512**,
  the art filling the full square edge to edge.
- **Props that overhang** (robot master, parcel): **512×640**, the extra height
  above the cell. The anchor is the **bottom-centre of the cell**, and the art
  must state how far it overhangs.
- **Litter**: **256×256**, drawn small within the frame; it sits in a cell
  corner at roughly a third of cell size.
- **Compact prop atlas regions**: **256×256** in a 4×3 atlas. Select them when
  the final rendered object's shorter side is at most 128 physical pixels.
- **Edge-critical prop mips**: ice, parcel, paper and steel at **24, 32, 48,
  64, 96 and 128 physical px**. Select the smallest source not smaller than the
  final footprint; do not regenerate these levels at runtime.
- **Turntable layer mips**: the stationary base and the two drawn arrow discs
  at **24, 32, 48, 64, 96 and 128 physical px**, reduced from the masters by
  `tool/pack_turntable_art.py` — one reduction straight from the master per
  tier, never a chain of them.

  There is one disc per sense, turned by the painter, rather than four pre-lit
  angles per sense. Rotating a drawing turns its own light with it, which is
  what pre-lit states avoid; the cost is eight drawings and a plate that can
  only ever snap between them. The owner chose the trade, and the animation
  makes it invisible: the disc changes quarter **while the robot is standing on
  it**, and the robot at 0.82 of a cell entirely covers a disc that is 0.79, so
  the swap is never seen — only its result, once the robot drives off.
- **Flattened-paper mips**: **24, 32, 48, 64, 96 and 128 physical px**. The
  state changes once the paper cell appears in the robot trail.
- **Dock mips**: **48, 64, 96, 128, 192 and 256 physical px**. The selected
  raster owns the chevron, threshold and rubber stops; delivery overlays stay
  in Canvas.
- **Robot mips**: **48, 64, 96, 128, 192 and 256 physical px wide**, for both
  normal and damaged states. All parts share one north-facing registration
  point, so changing state never shifts the machine.
- **Board plate texture**: **1024×1024**, tileable in both directions.

The current runtime source is lossless PNG. Preserve the lossless master and
only add generated WebP derivatives if a measured build-size win justifies the
extra pipeline and Flutter decoding path.

## The five rules that make it one board

These are the ones that get broken, and each break is visible immediately.

1. **No seam or frame in a floor tile.** The tile may contain its accepted
   shallow upper-left/lower-right material relief, but the 1.25%-of-cell join,
   outside frame and screws are drawn by code. Baking them into neighbouring
   files doubles their weight and breaks non-3×3 boards.
2. **One light source: upper left, constant, everywhere.** Every shadow falls
   down-right. A single sprite lit from the other side reads as pasted in from
   another game.
3. **Cell art contains no semantic direction.** Floor lighting is deliberately
   fixed upper-left, but there is no text, signature, arrow or gameplay-facing
   mark. The current painter does not rotate floor sprites.
4. **Directional cells are drawn facing north only.** The accepted belt has an
   upward arrow perpendicular to five horizontal slats; code rotates the whole
   material for the other three directions. Its fixed upper-left material
   light remains subtle enough that rotation does not invent a second source.
   **The turntable is the exception:** its direction is relative, so it has no
   north to be drawn facing. Its disc *is* rotated at runtime, light and all,
   which the owner accepted because the quarter changes under the robot (the
   turntable mip note above).
5. **The palette is fixed, not suggested.** Sprites sit beside code-drawn
   elements that use these exact tokens; art that drifts off them makes the
   route line and the chips look wrong rather than making the art look good.

```
floor light/dark #FCDEA7 / #F8D38D    board plate #E9D6A8
wall top / face  #C87358 / #8C4638
ice              #CFE6EE    ice edge        #629EB7
belt bed         #8A7A5E    belt arrow      #8F8B86
parcel           #E0993F    parcel tape     #F6E7C8
dock fill        #8FD6C0    dock edge       #1F7A63
robot body       #5C8FD0    robot front     #315F9B
loose steel      #C8D0D5    matching nut    #C8D0D5
ink outline      #3B2A1E    route line      #AA895D
```

## States each thing needs

A concept image is one frame. These are the frames a board actually needs.

| Thing | States |
| --- | --- |
| Balloon | one accepted intact body. Drift and burst are animated in code |
| Dock | empty. The delivered tick and the pulse are code |
| Conveyor | straight (east) and a corner. The corner's turn direction is code |
| Ice | full-cell selected star fracture; shimmer/slide motion is code |
| Turntable | one fixed square base; one left and one right circular disc. The arrow is a recessed cut in the same steel, with four raised triangular jack points. The painter draws the disc rotated to its current quarter and moves it on a quarter at the midpoint of the robot turn, the same way round as the robot, while the robot covers it |
| Robot | registered normal and lightly damaged north-facing raster bodies: eyes and bumper at the front, deck at the rear, antenna and long rectangular tread housings in the same transform. The damaged state has a shallow front dent, replaces the crescent with a short straight bumper bar, and carries a restrained gray-beige concrete-dust veil over the broad blue faces and lightly over the tracks; the cobalt inner rim stays blue. Five full-width bar phases and the collision burst remain code-owned |
| Floor | 6 variants, none obviously "the special one" |
| Wall | 3 variants |

## The cells that are coming

Not in the first set — each arrives with the level block that introduces it, and
each must pass the 29 dp silhouette test in `tool/visual_design_studies.dart`
before anyone draws it. Listed here so the first set is drawn knowing what will
have to sit beside it.

| Cell | What it does | Art it needs |
| --- | --- | --- |
| **Sand** | A crossing costs two `forward`s instead of one | 2 variants |
| **Booster** | A `forward` from it covers two cells | 1, drawn facing east |
| **Carried multiplier** | Driving over it gives the robot a ×2 charge, spent whole on the next `forward` | cell ×1, plus a charge mark for the status line |
| **One-way floor** | Passable in one direction only | 1, drawn facing east |
| **Portal pair** | Enter one, leave the other, facing kept | 2, visibly a pair and visibly *this* pair |
| **Pit** | Driving in fails the run; a crate fills it | pit ×1, filled pit ×1 |
| **Pressure plate + door** | A plate holds a door open while something sits on it | plate up / plate down, door closed / door open |
| **Timed door** | Opens and closes on a cycle | door open / closed, plus a phase mark |

**Fog is not on this list and is not coming yet** (D-031). Hidden information in
a game without conditionals can only be paid for with a wasted run; fog ships
after conditional instructions or not at all.

Three of these are hard for the same reason and should be designed together:
sand, booster and the ×2 charge all modify *how far a `forward` goes*, and they
sit on a board that already has ice and belts doing the same thing. Five ways of
saying "distance is different here" is where this vocabulary breaks. The
silhouettes must separate before the colours are chosen, and there should be a
grammar in which the drawing suggests *which way* the distance changes.

## How to produce them so they match

The real risk is not weight or wiring. It is that twenty images generated one at
a time do not share a style, and the board ends up looking assembled from four
different games.

**Generate them as sheets, not as files.** One sheet of all six floor variants
plus three walls in a labelled grid; one sheet of the terrain cells; one sheet
of litter; one sheet of the robot's four layers. Style consistency is enforced
by producing each group in a single image, then slicing it. Slicing is a script;
restyling twenty mismatched files is not.

Ask for the sheet on a **transparent or flat magenta ground**, never on paper
texture. The page material, tile material and scalable plate geometry are
separate layers and must not be baked into one another.

## The picture this is all trying to look like

`docs/art/reference/accepted-floor-board-512.png`, settled by the user on
2026-09-03, is normative for the floor, joins, frame and screws.
`docs/art/reference/board-reference.png` remains the whole-screen style source
for objects the accepted floor study does not cover.

`docs/art/reference/README.md` says which of its properties are normative — the
hand-drawn ink line, the floor as a bevelled mottled surface rather than a fill,
the sparse deliberate marks, the contact shadow under everything, one step of
shading, the palette — and which are not: it predates the build and shows 27
levels and an "On board" chip, neither of which is a target.

It contains no wall, so the round in flight inherits its language without
inheriting a picture of the cell. The geometry a wall must hit is still
`docs/art/wall-reference.png`, which is a render of the code, not an
illustration. The two are different artefacts and neither substitutes for the
other.

## How a sheet is accepted

A sheet is judged by tests, not by looking at it once. All of these are cheap
and each one has already been failed by a first attempt.

**1. Projection.** Cell art is drawn **straight down with a lift**: a top face
and a **front** face, axis-aligned, and nothing else.

`docs/art/wall-reference.png` is the shape, rendered from the live painter at
exactly 512 px per cell — three walls side by side, so the gap between them is
visible too. Regenerate it with `flutter test --update-goldens
tool/wall_reference.dart` and crop, or point that tool at another cell when one
is commissioned. In numbers, inside a 512 tile: the block is inset 6% (31 px)
on every side; the top face is a rounded rectangle 451 wide and 349 tall with a
56 px corner radius; the front face is the same rectangle shifted **down** by
102 px, so the visible front band is 102 px; a soft contact shadow sits under
the bottom edge. A three-quarter
isometric cube with two visible side faces is the wrong object, however well it
is painted: two of them side by side put two side faces against each other where
masonry should be continuous, and a cube near the left edge of the board would
need a different face visible than one near the right. One sprite cannot do
both, and the board reads straight-down everywhere else.

**2. The tiling test.** Lay the tile out **4×3 and look at it at board size**.
A tile that looks beautiful alone and shows a grid of seams when tiled has
failed, and this is the single most likely failure. It is caused by any tonal
falloff at the tile's edge, not only by a drawn line: a vignette is a border.

**3. The repeat test, from both sides.** In that same 4×3, no variant may be
recognisable as "the one with the big crack" — a feature strong enough to name
creates the pattern the variants exist to prevent. **And no two variants may be
the same tile with noise on it**, which is the easy way to pass the first half.

The second bound is the one that gets gamed, so it is a number: **every pair of
variants must differ by a mean absolute difference of at least 4/255** across
the tile. Mean, not maximum — a single dark speck satisfies a maximum and
changes nothing. A first attempt came back with six floor variants whose largest
pairwise mean difference was 1.12, and three walls at 0.86: one tile drawn three
times, twice.

**3b. The tile must contain a drawing, not a texture.** This is the test that
replaced a worse one, and the story is worth keeping: the earlier rule asked for
30% *more* high-frequency energy than the painter produces. A sheet came back
covered edge to edge in uniform impasto — maximum high-frequency energy, no
drawing at all — and the metric could not tell the difference, because noise is
the cheapest way to satisfy it.

What separates a drawing from a swatch is not how much detail there is but
**where it is**. A drawn block is mostly calm with deliberate marks on it; a
texture is uniform. So, per variant, over 64 px blocks:

| | The painter's own wall | The impasto sheet |
| --- | --- | --- |
| `calm_fraction` — share of blocks below half the median | 0.286 | **0.000** |
| `concentration` — loudest block over the median | 2.23 | 1.84–1.98 |
| `hf_median` — held to a band around the reference | 10.31 | 12.6–13.1 |

The bars themselves are deliberately **not written here**. A number in prose and
the same number in a constant are two implementations that differ only in how
long they take to disagree, and this document has already lost that argument
once. Ask the tool:

```
python3 tool/art_metrics.py --thresholds
```

Those baselines are measured on the **realigned** `wall-reference.png`; an
earlier crop sat off the cell pitch and reported 9.85 and 2.463. Note what the
corrected figure exposes: the code's own wall clears the concentration bar by
**0.03**. A threshold that reads as a considered standard is, on this metric,
very nearly a restatement of what the painter already does — worth knowing
before anyone treats 2.2 as hard-won.

More detail is not the goal and never was. The vector wall beats the painted one
on both structural numbers while carrying *less* fine detail, which is the whole
point.

**3c. One implementation of every number.** `tool/art_metrics.py` prints them;
the thresholds above mean whatever it prints and nothing else. A sheet was once
reported as carrying 30% more detail than the painter because the sprite was
measured over the full tile and the baseline over the inset block — both numbers
honest, the comparison meaningless. Everything is measured on the **written
file**, composited over the floor token, because that is the only state a player
ever sees.

```
python3 tool/art_metrics.py <sheet> --reference docs/art/wall-reference.png \
    --cells 3 --block
```

`--block` measures only the inset silhouette and is right for anything that does
not tile; omit it for floor.

**4. Real alpha, checked on the file that was written.** Transparency must be
an alpha channel, not a drawn checkerboard; a painted checkerboard is a hard
fail and cannot be recovered afterwards.

**Re-open and fully decode every delivered file as the last step of the
pipeline.** Validating the image still in memory proves nothing about the bytes
on disk: a first attempt's `floor-sheet.png` was committed 42 bytes short with
no `IEND` chunk — a truncated PNG that its own report marked as passing, because
the report had measured the object rather than the artefact.

**5. Size on the nose.** 512×512 per cell tile, exactly, not 418 and not 1254
divided by three. Downscaling is fine; guessing the grid pitch is not.

**6. Colour, afterwards — and mapped, not collapsed.** A generator will not hit
`#F0E0B4`, and it should not be asked to. Generate freely, then run a
**deterministic colour-mapping step in our own tooling** that lands the result
on the tokens above, and check with a sampler rather than an eye.

The token is a constraint on the **anchor** — the tile's mean, the face's base —
never on every pixel. A mapping that drives each pixel to the token produces a
tile that samples perfectly and contains nothing, which is how a first attempt
shipped floor variants at 0.55 high-frequency energy. Move the distribution;
do not flatten it.

**7. Green is not accepted, and every rejection leaves a fixture.** This is the
rule the numbers above earned, and it cost two rounds.

Twice a sheet has satisfied every threshold on this page and contained no
drawing, in opposite directions. Asked for high-frequency energy, we got
**uniform impasto** — maximum detail, no picture. Asked for detail to be
*placed* rather than uniform, we got **sparse litter** — a nearly blank face
with a few floating scratches, comfortably over the `calm_fraction` bar
*because* it is nearly blank. Any metric can be satisfied from the wrong side.

So a passing `--check` means "not obviously broken" and never means accepted;
the reviewing side gives the verdict and may turn down work that clears every
number, provided it says in words what it saw. In exchange, every rejected
sheet is committed to `docs/art/rejected/` with an index entry, and
`tool/art_regressions.py` — which CI runs — asserts that the ones a threshold
catches stay caught, and names on every run the ones no threshold catches. The
numbers converge instead of oscillating, and the drawing side gets "not like
these" instead of "better". The full arrangement is `docs/agents/PROTOCOL.md`,
rules 5 and 6.

**Edge neutrality means no baked join.** A floor tile may carry the accepted
shallow light/shade of its own stone edge, but it must not contain the dark
two-pixel seam, outside frame or neighbouring tile colour. A wall does not tile
at all — it sits inset 6% inside its cell with a gap to its neighbour — so the
floor rule must not be copied mechanically onto it.

## Delivery

```
assets/art/
  floor/floor-1.png … floor-6.png
  props/material-atlas.png material-atlas-compact.png material-mips.png
  props/turntable-atlas.png turntable-mips.png
  props/dock-mips.png paper-flat-mips.png
  robot/robot-mips.png
```

Registered in `pubspec.yaml` under `assets:`. A second art set for sale later is
the same tree under `assets/art-<name>/`, which is why the folder is named for
the set rather than for the game.

## What has to be true before any of this ships

- The painter keeps working with no art present. Sprites are decoded
  asynchronously; the first frame must be a board, not a blank.
- Every golden in `tool/shots/` is regenerated, and the screenshot tool becomes
  the review surface for art as well as layout.
- `decor_platform_test` still passes on both the VM and `--platform chrome`.
  Which floor variant a cell gets is chosen from the same seeded generator, so
  the variety is stable across platforms — that only became true today.
