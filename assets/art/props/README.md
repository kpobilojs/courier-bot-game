# Generated board materials

The board ships two shared RGBA atlases for seven active sprites.
`material-atlas.png` remains the 1254×1254 detailed source;
`material-atlas-compact.png` is a 1024×768 compact LOD arranged as twelve
256×256 regions. Two legacy turntable cells remain byte-for-byte in these
files, but `BoardMaterialSprite` no longer addresses them. The runtime decodes
the shared atlases once and chooses
between them from the object's final physical-pixel footprint.

`material-mips.png` adds a different kind of tier for four active edge-critical
sprites: parcel, paper, steel and ice. It contains
prefiltered 24, 32, 48, 64, 96 and 128 physical-pixel sources in an 864×864
sheet. The ice row restores its cobalt-blue boundary independently at every size
instead of hoping a large cyan edge survives minification. Two legacy rows are
retained but unused. The painter chooses the smallest source not smaller than
the final footprint, so the runtime normally performs no reduction or only a
very small one.

Four dedicated sheets sit beside the shared material atlases:

- `turntable-atlas.png` is one row of three 512×512 layers: the stationary
  square base, then the left and the right circular disc;
- `turntable-mips.png` reduces those same three layers, each straight from its
  master, to 24, 32, 48, 64, 96 and 128 physical pixels;
- `dock-mips.png` contains the accepted E unloading dock, including its static
  double chevron, at 48, 64, 96, 128, 192 and 256 physical pixels;
- `paper-flat-mips.png` contains the accepted D flattened-paper state at 24,
  32, 48, 64, 96 and 128 physical pixels.

The accepted choices are:

- the third ice study: a full-cell blue tile with one fine star fracture;
- the first paper study: a compact ball with large readable folded facets;
- the D paper state after the robot runs over it: a flat two-layer wad with
  broad diagonal folds;
- the E unloading dock: a raised mint platform with a dark threshold, two
  rubber dock stops and two side guides;
- a north-facing conveyor whose arrow is perpendicular to five horizontal
  slats;
- a two-part turntable: stationary square base plus circular insert, a broad
  near-closed clockwise/counter-clockwise arrow recessed into the same
  unpainted steel, and four raised triangular jack points (accepted E option);
- the reddish brick wall, orange parcel, matched steel bolt/nut and contained
  thin-outline balloon from the generated study.

The compact wall deliberately uses lighter, less saturated dusty terracotta.
All other compact sprites preserve the accepted materials while enlarging the
few marks needed to identify them.

The generated pixels own texture, facets, material highlights and outlines.
`BoardPainter` still owns placement, run-over state, pickup/delivery transforms,
hardware rattle, balloon drift/burst, ice shimmer and conveyor light motion.
For a turntable it draws the fixed base, then the left or right disc rotated to
its current quarter. The quarter changes once, under the turning robot; the
disc's light turns with it, which the owner accepted (`docs/ART_SPEC.md`).
Every item keeps a procedural fallback for decode failures. The dock's chevron
is baked into the selected raster: the robot covers it during delivery, while
the pulse and success badge remain dynamic overlays.

## Atlas regions

Coordinates include a small antialias/shadow margin and refer to the authored
1254 px square. `BoardSprites.material` scales them if the source is replaced
by an exact higher-resolution export.

| Material | Source rect `(left, top, width, height)` |
| --- | --- |
| ice | `39, 285, 274, 294` |
| conveyor | `332, 286, 287, 292` |
| wall | `640, 286, 278, 291` |
| parcel | `951, 291, 264, 285` |
| paper | `50, 671, 237, 241` |
| steel bolt and nut | `335, 685, 291, 239` |
| balloon | `686, 641, 201, 338` |

The unused turntable pixels below those seven regions are retained only to avoid
rewriting an otherwise unchanged shared atlas.

### Turntable atlas grid

Every cell in `turntable-atlas.png` is 512×512. Disc cells are transparent
outside the circle and are composited over `base`.

| Row | Column 0 | Column 1 | Column 2 |
| --- | --- | --- | --- |
| 0 | base | left | right |

## Scale policy

The detailed and compact atlases are artistic LODs, not resampled
`1x/2x/3x` duplicates. Compact sprites
have a continuous warm-black contour about 5–9% of object width, larger
highlights and fewer internal facets. The detailed atlas retains fine material
texture for large objects.

`BoardPainter` selects compact art when the object's final shorter side is at
most 128 physical pixels (`logical size × DPR`). The decision uses the rendered
object, not only the cell: a small bolt can select compact art while a full-cell
ice tile on the same board still uses detailed art. Both tiers keep the same
placement and code-owned animation.

Within the compact range, ice, parcel, paper and steel prefer the nearest larger
prefiltered mip. Turntable layers use their dedicated mip sheet in the same
range and their 512×512 layered atlas above it. Mip regions are real
target-sized pixels and use medium filtering; the compact atlas remains the
fallback for shared materials. Dock and flattened paper use their dedicated
sheets at every size.

### Mip sheet layouts

All four sheets arrange sizes left to right and centre each sprite in a fixed
cell.

| Sheet | Sizes | Atlas cell | Atlas size |
| --- | --- | ---: | ---: |
| `dock-mips.png` | 48, 64, 96, 128, 192, 256 | 288×288 | 1728×288 |
| `paper-flat-mips.png` | 24, 32, 48, 64, 96, 128 | 144×144 | 864×144 |
| `material-mips.png` | 24, 32, 48, 64, 96, 128 | 144×144 | 864×864 |
| `turntable-mips.png` | 24, 32, 48, 64, 96, 128 | 144×144 | 864×432 |

The active `material-mips.png` rows are parcel, paper, steel and ice, in that
order; its last two legacy rows are unused. `turntable-mips.png` rows are base,
left, then right.

### Compact atlas grid

| Row | Column 0 | Column 1 | Column 2 | Column 3 |
| --- | --- | --- | --- | --- |
| 0 | ice | conveyor | light terracotta wall | parcel |
| 1 | paper | steel bolt/nut | balloon | empty |
| 2 | legacy unused | legacy unused | empty | empty |
