"""The cell silhouette, generated from the same numbers the painter uses.

A generator can paint. It cannot be trusted to hit a 451x349 rounded rectangle
inset 31 px with a 56 px radius, and it should not have to: the shape is known
exactly, so our own code can produce it and clip the painting to it. That moves
geometry, size and alpha out of the generator's hands permanently, and leaves it
the one job it is good at -- surface.

    python3 tool/art_mask.py --emit mask.png
    python3 tool/art_mask.py --clip sheet.png --out clipped.png --cells 3
"""

from __future__ import annotations

import argparse

from PIL import Image, ImageDraw

CELL = 512
INSET = 31  # 6% of the cell, as _paintWall deflates it
RELIEF = 102  # the front lift
RADIUS = 56


def silhouette(cell: int = CELL) -> Image.Image:
    """The union of the top face and the same rectangle lifted down."""
    scale = cell / CELL
    inset, relief, radius = (round(v * scale) for v in (INSET, RELIEF, RADIUS))
    edge = cell - inset
    body = (edge - inset) - relief

    mask = Image.new("L", (cell, cell), 0)
    draw = ImageDraw.Draw(mask)
    draw.rounded_rectangle((inset, inset, edge, inset + body), radius, fill=255)
    draw.rounded_rectangle(
        (inset, inset + relief, edge, inset + relief + body), radius, fill=255
    )
    return mask


def clip(sheet: Image.Image, cells: int) -> Image.Image:
    cell = sheet.width // cells
    mask = silhouette(cell)
    out = Image.new("RGBA", sheet.size, (0, 0, 0, 0))
    for index in range(cells):
        left = index * cell
        tile = sheet.crop((left, 0, left + cell, sheet.height)).convert("RGBA")
        tile.putalpha(mask)
        out.paste(tile, (left, 0))
    return out


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--emit", help="write the single-cell mask here")
    parser.add_argument("--clip", help="sheet to clip to the silhouette")
    parser.add_argument("--out", help="where to write the clipped sheet")
    parser.add_argument("--cells", type=int, default=3)
    args = parser.parse_args()

    if args.emit:
        silhouette().save(args.emit)
        print(f"wrote {args.emit}")
    if args.clip:
        if not args.out:
            raise SystemExit("--clip needs --out")
        sheet = Image.open(args.clip)
        sheet.load()
        clip(sheet, args.cells).save(args.out)
        print(f"wrote {args.out}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
