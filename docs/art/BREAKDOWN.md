# Art asset breakdown

This file defines which visuals are raster assets, which stay scalable in code,
and how an asset is accepted. The reusable material language lives in
`docs/VISUAL_DESIGN.md`; exact floor/frame calibration lives in
`docs/art/reference/accepted-floor-board-512.png` and D-041.

## Current split

The board is deliberately hybrid.

| Raster art owns | Canvas owns |
| --- | --- |
| paper, stone and accepted object texture | layout, clipping and animation |
| cracks, folds, chips and material variation | equal-width joins and the outside frame |
| baked shallow relief belonging to the material | board screws and state overlays |
| future illustrated faces that do not need continuous deformation | route, collision burst and debris, pulses and state overlays |

A reusable sprite never contains a neighbour-dependent boundary. Floor files do
not contain seams, the outside frame or screws. Canvas draws those once from
shared geometry, so they remain equal on every board size.

## Shipped assets

| Path | Count | Size | Format | Purpose |
| --- | ---: | ---: | --- | --- |
| `assets/art/bg/paper-1..2.png` | 2 | 512×512 | opaque RGB PNG | quiet tiling page material |
| `assets/art/floor/floor-1..6.png` | 6 | 512×512 | opaque RGB PNG | three light and three dark marble tiles |
| `assets/art/props/material-atlas.png` | 9 regions | 1254×1254 | transparent RGBA PNG | accepted ice, conveyor, wall, parcel, paper, steel set and balloon; its two turntable cells are legacy and nothing reads them |
| `assets/art/props/material-atlas-compact.png` | 9 regions | 1024×768 | transparent RGBA PNG | compact LOD with durable contours; its two turntable cells are legacy and nothing reads them |
| `assets/art/props/material-mips.png` | 36 regions | 864×864 | transparent RGBA PNG | prefiltered 24–128 px parcel, paper, steel and blue-edged ice; its last two rows are legacy turntable marks nothing reads |
| `assets/art/props/turntable-atlas.png` | 3 regions | 1536×512 | transparent RGBA PNG | the turntable's fixed square base and its left and right discs, reduced from the drawn masters by `tool/pack_turntable_art.py` |
| `assets/art/props/turntable-mips.png` | 18 regions | 864×432 | transparent RGBA PNG | the same three layers at 24–128 physical px |
| `assets/art/props/dock-mips.png` | 6 regions | 1728×288 | transparent RGBA PNG | accepted E unloading dock at 48–256 physical px |
| `assets/art/props/paper-flat-mips.png` | 6 regions | 864×144 | transparent RGBA PNG | accepted D flattened-paper state at 24–128 physical px |
| `assets/art/robot/robot-mips.png` | 6 regions | 1728×288 | transparent RGBA PNG | north-facing complete robot with long rectangular tread channels at 48–256 physical px |
| `assets/art/robot/robot-damaged-mips.png` | 6 regions | 1728×288 | transparent RGBA PNG | registered blocked-run state with a shallow front dent, straight bumper and gray-beige concrete dust at 48–256 physical px |

The floor files are the accepted Orange +4 / Light +12 study with one-tenth
fine neutral grain and ×2 relief at half-width. They contain sparse raster
cracks and chips, but no standalone object and no geometric join. Their exact
rules are recorded in `assets/art/floor/README.md`.

The runtime manifest in
`lib/game/presentation/board_sprites.dart` lists only assets the app actually
ships. Add a path there only when the file and its fallback behavior are ready.

## Elements that stay in Canvas

Keep these scalable and stateful:

- board frame, joins and rounded clipping;
- corner screws and their slot angles;
- robot pose and one shared rotation, five-bar tread phase, contact shadow,
  carried parcel and motion overlays;
- route line and origin ring;
- irregular collision burst at the physical contact point and animated
  concrete/mortar fragments for wall impacts;
- dock pulse, pickup/delivery badge and balloon burst;
- control press motion, focus/disabled states and semantic overlays.

Do not create `plate/frame` or `plate/screw` sprites for the accepted theme.
D-041 settles their scalable treatment.

## Candidate future raster groups

These are subjects, not pre-approved file counts. Integrate one coherent group
at a time and keep the procedural fallback until the group passes review.

| Group | Suggested source unit | Notes |
| --- | ---: | --- |
| additional wall variants | 512×512 per cell | only if repetition is visible in shipped levels |
| conveyor corner | 512×512 per cell | only when a corner mechanic is promoted |
| remaining litter | 256×256 | sparse cracks and spider; never baked into every tile |
| additional robot expressions | 512×640 | only if every visible layer keeps the same rotating registration point |

Future cells listed in `docs/MECHANICS_BACKLOG.md` get an art contract only
after a product decision promotes them.

## Source unit and scaling

**512×512 source pixels equal one cell.** Props that overhang a cell may use a
512×640 canvas with the bottom-center registration point documented beside the
file.

At runtime, decode the source at native dimensions and sample it directly into
the final physical cell. Do not first build and resize an intermediate board.
Full-detail cell sources are intentionally larger than supported on-screen
cells. Generated props also have an independently drawn compact tier selected
at 128 physical pixels or below; it is not a resample of the detailed atlas.
Ice, parcel, paper and steel then select a prefiltered 24/32/48/64/96/128 px
source inside that range, avoiding another large reduction in the live painter.
The turntable has no compact tier: its base and disc use their own sheet at the
same six sizes, each reduced straight from the master, and the 512 px atlas
above 128. Flattened paper uses the same six sizes in its own state sheet. The
dock and both registered robot states select 48/64/96/128/192/256 px sources by
their final physical width.

Review at all three scales:

1. native source size, for texture and compression defects;
2. representative phone size, where thin detail may disappear;
3. representative large-desktop size, where repetition and softness become
   obvious.

## Shared material grammar

All raised surfaces inherit the same light logic:

1. contact shadow down and right;
2. warm ink boundary `#3B2A1E`;
3. base material or raster texture;
4. broad light from upper-left and shade toward lower-right;
5. thin irregular catch on top/left;
6. rare elongated wear following the edge;
7. content or icon;
8. fastener/badge on top.

Buttons, plaques, panels and chips use the ratios and limits in
`docs/VISUAL_DESIGN.md`. They do not copy the floor texture literally: small
controls use fewer marks, and reading surfaces use quieter relief.

## Acceptance checks

Every delivered raster must pass all of these:

- exact requested dimensions and colour mode;
- fully decodes after it has been written to disk;
- no unexpected alpha or painted checkerboard;
- fixed upper-left light direction;
- correct anchor colour without flattening natural variation;
- no baked neighbour-dependent seam, frame or screw;
- no recognisable repeated defect when tiled at board scale;
- direct comparison with the canonical reference, never only a chat thumbnail;
- visual check at phone and large-desktop cell sizes;
- deterministic integration and a usable procedural fallback.

Automated metrics reject obvious failures; they never accept an image by
themselves. A visual study changes one variable at a time, or uses a labelled
matrix when comparing two variables. Once the owner accepts a study, update the
canonical reference, D-041 or its successor, the runtime tokens and this
documentation in the same change.

## File layout

```text
assets/art/
  bg/
    paper-1.png
    paper-2.png
  floor/
    floor-1.png … floor-6.png
  props/
    material-atlas.png
    material-atlas-compact.png
    material-mips.png
    turntable-atlas.png
    turntable-mips.png
    dock-mips.png
    paper-flat-mips.png
  robot/
    robot-mips.png
    robot-damaged-mips.png
```

Register directories in `pubspec.yaml`, and register concrete runtime paths in
`BoardSprites`. Lossless PNG is the master format. Add an optimized derivative
only after measuring a build-size win and validating its decode path.
