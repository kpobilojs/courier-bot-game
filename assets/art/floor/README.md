Six accepted 512×512 RGB floor tiles.

- `floor-1`, `floor-3`, `floor-5`: light anchor.
- `floor-2`, `floor-4`, `floor-6`: dark anchor.
- Files contain marble colour variation, sparse raster cracks/chips and the
  shallow upper-left/lower-right tile relief.
- Files do not contain grid seams, the outside frame or screws; the painter
  owns those so every board size stays geometrically correct.

Normative composition: `docs/art/reference/accepted-floor-board-512.png`.
Generation and reuse rules: `docs/VISUAL_DESIGN.md`.
If an asset is unavailable or fails to decode, the painter draws a calibrated
Canvas fallback instead of leaving a blank cell.
