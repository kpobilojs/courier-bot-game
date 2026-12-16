# Raster courier robot

`robot-mips.png` contains the accepted north-facing robot at 48, 64, 96, 128,
192 and 256 physical pixels wide. `robot-damaged-mips.png` contains the same
registered machine after a blocked forward command: the front enamel has a
restrained shallow dent, the bumper becomes a short straight bar, and a
gray-beige concrete-dust veil mutes the broad blue faces and lightly powders the
tracks. The cobalt inner rim remains blue and readable.
Each region is stored at its actual physical footprint so phone-sized contours
are stable without asking Skia to minify a large painting every frame.

All visible parts share one registration point and one transform: chassis,
eyes and pupils, bumper, antenna, cargo deck and both tread housings. The eyes
and bumper are at local north, which is always the front: a narrow red crescent
when healthy and a short straight red bar after a collision.
The cargo deck is at local south, behind the face. `BoardPainter` rotates this
whole raster as a unit for continuous turns.

The frontal panel keeps a cobalt-blue inner rim between its enamel face and
the dark silhouette. It is intentionally broad enough to survive the 48 px
mip instead of collapsing into the outer ink.

The two tread housings are long rectangles in strict top projection, with only
a shallow corner radius. Their raster channels contain one continuous dark
rubber surface and a deep inner edge shadow; they are not rounded capsules,
plastic grilles or rows of slots. The channels are intentionally empty of
crossbars in the raster. Canvas clips exactly five flat monochrome bars across
the full belt width, distributes them over the full visible length and advances
their phase during translation or a turn.

Canvas also owns the contact shadow, the irregular comic impact burst, flying
wall fragments, parcel pickup/drop path and the retaining rails. The damaged
raster appears during the impact and remains after the fragments settle. A
fully rotating procedural robot remains as the decode-failure fallback and
uses the same rectangular tread and damaged-state grammar.

## Atlas regions

| Width | Source rect `(left, top, width, height)` |
| ---: | --- |
| 48 | `120, 119, 48, 49` |
| 64 | `400, 111, 64, 65` |
| 96 | `672, 95, 96, 98` |
| 128 | `944, 78, 128, 131` |
| 192 | `1200, 46, 192, 196` |
| 256 | `1456, 13, 256, 261` |

Both exports use these same source rectangles and are transparent RGBA.
Painted checkerboards, baked floor shadows and separate screen-space face
layers are invalid.
