# Selected state raster sources

These lossless transparent masters record the owner-approved choices used to
build the runtime mip sheets. They are documentation sources and are not loaded
by Flutter.

## Unloading dock E

`dock-e-master.png` is the selected compact industrial dock: a raised mint
painted-metal platform, dark rear threshold, two rubber stops, two flush side
guides and the existing double downward chevron. The centre stays clear because
the robot and parcel occupy it during delivery.

ImageGen prompt summary: preserve the current dock's mint-teal palette, warm
charcoal outline and top-down painterly board-game style; add only a rear
threshold, upper rubber stops and side guides; retain the chevron; avoid tall
rails, gates, hazard stripes, text and external objects.

## Flattened paper D

`paper-flat-d-master.png` is the second state of the accepted cream paper ball:
an extremely low two-layer irregular wad with one gently lifted corner and
three broad diagonal folds. It is selected after the robot's trail contains the
paper cell.

ImageGen prompt summary: preserve the original warm ivory material, warm dark
outline and upper-left light; make the object almost sheet-flat and readable at
24–48 px; avoid tears, tiny wrinkle noise and rock-like facets.

## Rectangular robot treads

`robot-rectangular-tracks-master.png` preserves the accepted robot body while
replacing the two capsule-like tread housings with long rectangular continuous
rubber channels. The five crossbars remain absent from this raster master
because their movement is rendered in Canvas.

ImageGen prompt summary: change only the two tracks; use strict top projection,
shallow corners, continuous dark rubber and a deep inner edge shadow; preserve
the blue body, eyes, pupils, red crescent bumper, antenna, cargo deck, highlights
and registration point; avoid grilles, slots, pills and pebble-like tread blocks.

Runtime sheets reinforce the silhouette separately at every target size. Do
not ship these documentation masters through the asset manifest.

## Damaged robot

`robot-damaged-master.png` keeps the exact registration, cobalt inner rim,
eyes, antenna, cargo deck and rectangular tracks of the accepted robot. The
front enamel compresses into a shallow dent, the narrow red crescent becomes a
short straight bar, and restrained gray-beige concrete dust mutes the broad blue
faces and lightly powders the tracks. The cobalt rim remains blue and readable.
The runtime comic burst and concrete fragments are intentionally absent from the
raster.

The original ImageGen pass supplied the registered dented body. The owner's
2026-09-04 correction replaces its curved bumper with a straight bar and applies
the concrete-dust treatment consistently to the master and all six runtime mips.
Transparent background, registration and every non-damage detail remain fixed;
debris, impact stars and floor still belong to Canvas.

## Two-part turntable

`turntable-steel-blank-master.png` is the lossless steel material source used by
`tool/build_turntable_art.py`. `turntable-v2-selected.png` records the eight
owner-approved complete states for review: counter-clockwise across the top row
and clockwise across the bottom, with four quarter positions in each row.

The square base and circular insert are separate runtime layers. The base stays
fixed; the insert carries a broad near-closed circular arrow recessed into the
same unpainted steel and four raised triangular jack points (concept option E).
The script rebuilds the material orientation and upper-left bevel lighting for
every state and every mip rather than rotating a lit bitmap. The runtime atlas
therefore contains one base plus eight transparent discs, not eight duplicated
complete squares.
