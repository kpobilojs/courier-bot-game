# UI material system — V02 iron and maple

This is the implementation contract for Courier Bot's raised interface. D-046
selects V02 for every component. The canonical visual comparison is
`docs/art/reference/accepted-ui-v02.png`; the accepted floor reference remains
the source of the shared light, shadow and edge-wear language.

## Material stack

Every raised surface is assembled in this order:

1. soft contact shadow displaced down and right;
2. dark iron structural silhouette;
3. inset light-maple face;
4. broad low-contrast lift from upper left and shade at lower right;
5. narrow cold iron catch and warm maple catch on top/left;
6. sparse elongated wear that follows an edge;
7. label or icon, kept clear of texture;
8. fastener or state badge, when it physically sits above the face.

The light source is fixed at approximately `(-0.55, -0.83)`. Never mirror it
with layout direction or rotate it with an icon.

## Materials

### Iron

- Structural rather than decorative: it owns the rim, underside and control
  depth.
- Dark charcoal-brown body, not neutral Material grey.
- A restrained cold catch may appear along the upper and left edge.
- Wear is elongated along the edge. Do not add uniform speckle or noise.
- The lower/right portion stays the darkest mass and anchors the control.

### Maple

- Warm pale face with long, quiet grain following the component's long axis.
- Grain contrast must remain below label contrast and may not cross an icon as
  a competing line.
- At compact sizes use fewer, longer grain strokes instead of shrinking a dense
  desktop texture.
- A rare shallow knot is acceptable on large plaques; command slots and compact
  controls remain knot-free.
- The face is matte. A white diagonal gloss band is explicitly forbidden.

### Functional colour

- Blue marks the primary action or current instruction only.
- Green identifies completion, supported by a tick and text.
- Red identifies failure, supported by a border and `!`.
- Parcel amber remains attached to the parcel icon.
- Material colour never replaces a semantic cue.

## Geometry and scaling

- Derive rim, inset, radius, edge catch, wear and shadow from one widget scale.
- Keep every structural rim and semantic outline at least one physical pixel.
- Compute repeated slot boundaries once. Do not round each slot independently.
- Phone top/left catches are 1–2 physical pixels; large desktop catches are
  2–3 physical pixels.
- The contact shadow is shallow on plaques and stronger on pressable controls.
- Texture is produced directly at final physical size; do not resample an
  assembled panel a second time.

## Component rules

| Component | Construction | State rule |
| --- | --- | --- |
| Header | Iron outer rail, maple title face, optional corner fasteners | Static support; blue level number only |
| Objective / hint | Quieter maple and shallower rim than the header | Height reveals; chevron rotates |
| Service panel | Heaviest iron shell in the UI, calm maple interior | Shell stays still while editable content collapses |
| Status | Shallow maple rail inside the console shell | Actionable text and icon carry status before colour; there is no parcel badge (D-045) |
| Program rail | One common iron housing; maple row faces share boundaries | Selected row lifts 1 px and receives accent edge |
| Empty slot | No raised face, hairline boundary | Remains visually recessed |
| Filled slot | Small maple key inside iron edge | Mechanical press/edit response |
| Active slot | Blue face with light glyph | One transition highlight, never an idle pulse |
| Failed slot | Pale red face, red border and `!` | One short horizontal jolt |
| Command button | Maple key, iron edge, hard contact shadow | Press closes shadow and weakens catch |
| Primary action | Blue face in the same iron construction | Run/Next blue; Stop returns to maple |
| Utility controls | Compact maple keys in iron rims | One-pixel mechanical response only |
| Completion | Calm maple plaque, green tick badge | Lands once into its shadow and then rests |
| Review invitation | Quiet panel at the top of the console's scrolling part; compact maple keys in iron rims (D-052) | No blue, so Next stays the one primary action; the console holds its height while it shows, so the board does not shrink |
| Consent card | Chrome extension only (D-071): a quiet panel on the level list between the header and level 1, at the cards' margins; a secondary-ink `insights_outlined` before a bold title, a sentence, then an accent underlined **Privacy** link with `open_in_new` on the start side and two compact maple keys, No thanks then Allow, on the end side (`CourierCompactKey`, shared with the review invitation) | Allow and No thanks are the same key: no blue, neither larger, so neither answer is pushed. Not a dialog; blocks nothing; gone once answered, with no transition. On a phone or a long translation the keys wrap under the link |
| About screen | Entry is a bare `info_outline` icon beside the level list's globe, drawn like it; the screen is the level list's header plaque (game name, version) over quiet maple rows like level cards. In the extension a row under Privacy, **Anonymous counts: On / Off**, ends in a `toggle_on` / `toggle_off` mark, turned round in Arabic and Urdu so that On has its knob at the end of the track, as a `Switch` draws it | Rows press like cards; a link out of the game ends in an accent `open_in_new`, Licenses in a chevron. The counts row's mark is the accent while on and the secondary ink while off, and its label says On or Off, so the state is never colour alone. No blue face: nothing here is the primary action |
| Focus ring | An accent line 2.5 dp wide, 2 dp outside the control's corners, page or console showing between; a circle round a bare icon; inside the box for the stepper's chevrons, a program row and a language row, where outside would cross a shared rim or be clipped (D-069). `CourierPressSurface` draws it for every key built on it | Keyboard only, never after a click or a tap; appears and goes at once. A line, not a face, so the blue key stays the one primary action; Material's focus wash is off wherever the ring is drawn. A control the keyboard reaches is scrolled until the whole ring and 4 dp beyond it show, not only its own box |

## Motion

| Element | Motion | Duration / curve |
| --- | --- | --- |
| Header copy | Old/new text moves 2 px around a crossfade | 180 ms, `easeInOutCubic` |
| Hint | Height reveal; shadow follows the body | 200–220 ms, `easeOutCubic` |
| Console content | Editable area collapses; shell remains fixed | 160–180 ms, `easeOutCubic` |
| Status | 2 px vertical crossfade | 140 ms, `easeInOutCubic` |
| Selected rail | 1 px lift with one accent-edge reveal | 160 ms, `easeOutCubic` |
| Slot insertion | Face settles from 2 px above | 120–140 ms, `easeOutCubic` |
| Slot execution | Accent moves to the next slot | 110–140 ms, `easeInOutCubic` |
| Slot failure | `-2 → +2 → 0 px` once | 160–180 ms |
| Button down | Face moves 2–3 px into shadow | 70–85 ms, `easeInCubic` |
| Button release | Returns without spring or overshoot | 100–120 ms, `easeOutCubic` |
| Run / Stop | Icon and label crossfade; body stays stable | 140–160 ms |
| Next | One 2 px rise and edge catch | 180 ms, `easeOutCubic` |
| Completion | Plaque settles 3 px into its shadow | 200–220 ms, `easeOutCubic` |
| Coach arrow | 8 dp down and back while it points at the guided level's one live key (D-066) | 690 ms each way, `easeInOut` |
| Focus ring | None: drawn or not | — |

There are no idle animations. The perceived mass comes from consistent
lighting, displacement and shadow closure, not continual movement. The coach
arrow is the one exception, and only while motion is allowed: it is asking for
a press, not decorating.

When platform motion is disabled, remove geometric displacement and edge-catch
animation. Preserve an 80–100 ms crossfade where state still needs continuity.
The coach arrow then stands still at the top of its swing, still over its key
(D-069); the selected rail lifts at once.

## Review checklist

- Compare at 360 dp, at the 640 dp column cap, in a 1280×800 desktop tab,
  where the board stands beside the column (D-070) and the column's panels
  meet paper on one side only, and in a 1920×1080 window, where the board's
  cells stop at 192 dp, its longer side at 960 dp, and paper lies either side
  of the column and the board together — on a seven-cell board as well as a
  five-cell one.
- Verify that labels remain dominant over grain at 1.3× text scale.
- Verify active, disabled, failed and completed states in greyscale.
- Inspect fractional device-pixel ratios for inconsistent rims or dividers.
- Capture button down as well as idle; a convincing static key may still press
  like plastic if its shadow does not close.
- Capture a key with the keyboard's focus as well, on the orange command key,
  the blue key and a level card, and in right-to-left: the ring must clear its
  neighbours and the plaque's screws.
- Decode every saved PNG/golden from disk before committing it.
