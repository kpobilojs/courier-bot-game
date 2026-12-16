# Art references

## Accepted floor and frame — 2026-09-03

`accepted-floor-board-512.png` is the normative floor/frame reference approved
after the iterative 512 px study. It supersedes `board-reference.png` wherever
the two disagree about floor colour, seam treatment, surface noise, frame or
screws. The older mockup remains the reference for overall character and for
objects not settled by the accepted floor study.

The accepted 3×3 reference is exact:

- 512×512 RGB PNG, decoded after writing;
- board 480×480 px inside a 16 px canvas margin;
- inner field 472×472 px;
- tiles 156×156 px, separated by uniform 2 px joins;
- joins and frame use the same `#3B2A1E` warm ink;
- light/dark raster anchors average approximately `#FCDEA7` / `#F8D38D`;
- colour study choice: Orange +4, Light +12;
- finest neutral grain reduced to one tenth of the study baseline;
- tile relief: ×2 intensity and half-width;
- frame: reference mix with weak elongated glints, strong thin elongated chips;
- corner catches follow the frame radius 2 px outside its base curve;
  upper-right and lower-left are partially transparent, and the lower-right
  remains shaded;
- screws sit on the corner tiles, have upper-left light/lower-right shade, and
  use four different slot angles.

Do not recover parameters by sampling a chat preview. Use the file and the
ratios documented in `docs/VISUAL_DESIGN.md`.

## Accepted UI material — 2026-09-03

`accepted-ui-v02.png` is the canonical comparison sheet for raised interface
surfaces. The user selected V02 for every element after comparing ten complete
systems on identical geometry.

The accepted construction is:

- dark iron structural rim and lower-right depth;
- light maple face with restrained grain along the component's long axis;
- fixed upper-left broad light and a narrow, slightly irregular edge catch;
- down-right contact shadow that closes when a control is pressed;
- blue only for the primary action and currently executing instruction;
- no idle gloss, plastic specular streak, elastic bounce or decorative pulse.

The sheet contains the approved treatment for the header, objective/hint,
service-panel shell, status, program rail, four slot states, three
command-button states, Run/Stop/Next, transport controls and completion. It
also depicts the former parcel badge as a material study; D-045 removed that
badge from the live UI, so it is not an implementation target.
It is normative for their material hierarchy and state treatment. Live copy,
level counts and responsive dimensions still come from the application.

Exact scalable rules and animation timings live in
`docs/UI_MATERIAL_SYSTEM.md`. Implement the treatment in Flutter rather than
using this sheet as a sliced bitmap.

## Original whole-screen style reference

`board-reference.png` is the picture that established the overall direction. The user
settled it on 2026-09-03: *"это та картинка, на которую мне приятнее всего
смотреть"*. For subjects not superseded by the accepted floor study, it
outranks descriptions in `docs/ART_SPEC.md`: where prose and picture disagree,
the picture is right and the prose is a bug.

It arrived as a full-screen mockup of level 1, so it shows the whole board and
its chrome rather than a tile sheet. That is a feature: it settles how the parts
sit together, which no single sheet can.

## What is normative

**The line.** Every object carries a dark brown ink outline that is *drawn*, not
stroked: its width varies along its length, its corners are soft, and it wobbles
slightly off true. This is the single most copyable property in the picture and
the one a generator loses first. A uniform 4 px vector outline reads as a
different game.

**The floor is a surface, not a fill.** Each cell is a separate tile with a
rounded corner, a soft bevel that is lighter along the top and settles darker
toward the bottom, and low-contrast irregular mottling inside it. Neighbouring
tiles are visibly *different* mottling, not one tile repeated. Between them runs
a narrow darker gap.

**Marks are few, deliberate, and sit on the material.** In a twelve-cell board
there is one hairline crack forking near the top-left, one much fainter
elsewhere, one pebble and one bolt. That is the density: most of the surface is
calm, and what is on it is placed. This is the same property `calm_fraction` and
`concentration` were reaching for in `ART_SPEC` rule 3b, and here it is as a
picture rather than a number.

**Objects sit on the floor.** The pebble, the bolt, the parcel and the robot all
carry a small soft contact shadow directly beneath them. Nothing floats — which
is precisely what the rejected wall sheets got wrong.

**Shading is one step, not a gradient ramp.** A lit face and a shadowed face,
separated by the ink line or a soft edge. No specular highlights, no rendering.

**The palette**, measured off the file rather than described:

| | sampled | note |
| --- | --- | --- |
| paper ground | `#F6DFB4` | outside the board, the whole screen sits on it |
| floor tile, lit | `#EAC278` | |
| floor tile, shadowed | `#EAC175` | the bevel is *very* shallow — 3 units, not a ramp |
| seam between tiles | `#F9DCA1` | historical mockup sample; superseded by the accepted `#3B2A1E` join |
| ink | `#42331F`–`#4A3924` | against the `#3B2A1E` token in `ART_SPEC`: close enough to confirm the token, a touch lighter and greener in the picture |
| delivery point | `#347C6B` | |

The older mockup's light seam informed the first implementation, but direct
512 px studies showed it weakened the accepted field. The final join is the
same dark ink as the frame. The older bevel observation still stands: most of
the material impression comes from restrained edge light and mottling, not a
large glossy ramp.

The accents on the robot, the buttons and the panel strokes share hue families
and cannot be separated by sampling alone; take them off the file directly when
they are needed, rather than from a number quoted here.

**Panels are paper.** Parchment cards with the ink outline plus that offset
blue-grey second line below and to the right. The texture inside them is present
but very quiet.

**The board has a frame** — a dark rounded border with a small screw at each
corner and a soft shadow beneath it. The board is an object on the table, not a
region of the screen.

## What is *not* normative

The mockup predates the build in two visible ways, and neither is a target:

- it says **"Level 1 of 27"**; the catalogue is larger and still growing
  (`docs/STATUS.md` has the count);
- its status chip says **"On board"**; D-045 removed the visual parcel badge
  after the parcel became visible on the route, so the chip is historical.

Layout, copy, level count and control labels come from the app. Only the
*drawing* is the reference.

## What it does not answer

**There is no wall in this picture.** The round currently in flight is the wall
sheet, and the reference settles its material language — line, bevel, mottling,
mark density, contact shadow — without showing the cell itself. The geometry a
wall must hit is still `docs/art/wall-reference.png`, which is a render of what
the code draws, not an illustration.

Nor does it show ice, belts, balloons, the depot, or any of the cells in
`ART_SPEC`'s "cells that are coming". Those inherit the language; they do not
have a picture yet.

## Resolution

Measured: the mockup's cells are **191 × 227 px**, against the 512 px sprite —
between 2.3× and 2.7× smaller, and not square, since it is a mockup rather than
a layout the app would produce.

This is why there is no metric number for the reference anywhere in this repo,
and there will not be one. Running `art_metrics.py` on a 191 px cell and
comparing the result to thresholds calibrated on 512 px tiles is precisely the
mistake that produced the discredited "30% more detail" claim: two honest
numbers, measured over different things, compared anyway. The reference is
judged by eye, deliberately.

The mockup is a phone-sized screen render, so its cells are far below the
512 px sprite size. It is a reference for **how things are drawn**, not for how
much detail a 512 px tile should carry — at 512 there is room for more, and the
mark density above must be preserved as a *ratio*, not copied pixel for pixel.
Different resolutions want different detail; the line, the palette, the calm,
and the placement do not change.
