"""Packs hand-drawn turntable art into the atlases the game reads.

    python3 tool/pack_turntable_art.py

Takes three drawings -- the square base plate and the two arrow discs -- and
lays them out on the project's grid. It only ever *reduces*: nothing here draws
a shape, so what ships is what was drawn (docs/art/HANDOFF.md, the superseded
generator).

The discs are rotated at runtime from one image rather than shipped pre-lit at
four angles, which is the owner's call: a turning plate whose light turns with
it is a smaller wrong than a plate that cannot turn at all.
"""

from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SELECTED = ROOT / "docs" / "art" / "reference" / "selected"
PROPS = ROOT / "assets" / "art" / "props"

# The mip ladder every cell-sized material uses (docs/ART_SPEC.md), and the
# cell each tier is centred in.
MIP_SIZES = (24, 32, 48, 64, 96, 128)
MIP_CELL = 144

# One atlas row, three columns, at the size the other material masters use.
SPRITE_SIDE = 512

# name -> the drawing it comes from. Order fixes the atlas columns.
SOURCES = (
    ("base", "turntable-base-master.png"),
    ("left", "turntable-arrow-left-master.png"),
    ("right", "turntable-arrow-right-master.png"),
)


def _load(name: str) -> Image.Image:
    path = SELECTED / name
    if not path.exists():
        raise SystemExit(
            f"missing drawing: {path}\n"
            "Expected the three masters in docs/art/reference/selected/:\n"
            + "\n".join(f"  {file}" for _, file in SOURCES)
        )
    image = Image.open(path).convert("RGBA")
    if image.width != image.height:
        raise SystemExit(f"{name} is {image.width}x{image.height}; it must be square")
    return image


def _reduce(image: Image.Image, side: int) -> Image.Image:
    """One high-quality reduction from the master, never a chain of them.

    Reducing 1024 -> 512 -> 256 -> 128 compounds the softening at every hop;
    going straight to the target keeps the edge the drawing has.
    """
    if image.width == side:
        return image.copy()
    return image.resize((side, side), Image.Resampling.LANCZOS)


def build_atlas(masters: dict[str, Image.Image]) -> Image.Image:
    atlas = Image.new("RGBA", (SPRITE_SIDE * len(SOURCES), SPRITE_SIDE))
    for column, (name, _) in enumerate(SOURCES):
        atlas.paste(_reduce(masters[name], SPRITE_SIDE), (column * SPRITE_SIDE, 0))
    return atlas


def build_mips(masters: dict[str, Image.Image]) -> Image.Image:
    sheet = Image.new(
        "RGBA", (len(MIP_SIZES) * MIP_CELL, len(SOURCES) * MIP_CELL)
    )
    for row, (name, _) in enumerate(SOURCES):
        for column, size in enumerate(MIP_SIZES):
            tile = _reduce(masters[name], size)
            left = column * MIP_CELL + (MIP_CELL - size) // 2
            top = row * MIP_CELL + (MIP_CELL - size) // 2
            sheet.paste(tile, (left, top))
    return sheet


def build_proof(masters: dict[str, Image.Image]) -> Image.Image:
    """Every tier at its true size, on the floor colour, for a human to judge.

    ART_SPEC says the turntable's marks are redrawn per tier rather than
    reduced, precisely because a thin line does not survive 24px. This sheet is
    how that gets checked rather than assumed: if a tier has gone to mush it is
    visible here, and that tier needs a heavier drawing.
    """
    pad = 12
    width = sum(size + pad for size in MIP_SIZES) + pad
    height = (max(MIP_SIZES) + pad) * len(SOURCES) + pad
    proof = Image.new("RGB", (width, height), (248, 211, 141))
    for row, (name, _) in enumerate(SOURCES):
        x = pad
        y = pad + row * (max(MIP_SIZES) + pad)
        for size in MIP_SIZES:
            tile = _reduce(masters[name], size)
            proof.paste(tile, (x, y + (max(MIP_SIZES) - size) // 2), tile)
            x += size + pad
    return proof


def main() -> int:
    masters = {name: _load(file) for name, file in SOURCES}
    for name, image in masters.items():
        print(f"{name}: {image.width}x{image.height}")

    PROPS.mkdir(parents=True, exist_ok=True)
    atlas = build_atlas(masters)
    mips = build_mips(masters)
    proof = build_proof(masters)

    atlas.save(PROPS / "turntable-atlas.png")
    mips.save(PROPS / "turntable-mips.png")
    proof.save(SELECTED / "turntable-mip-proof.png")

    print(f"atlas {atlas.width}x{atlas.height} -> assets/art/props/turntable-atlas.png")
    print(f"mips  {mips.width}x{mips.height} -> assets/art/props/turntable-mips.png")
    print(f"proof {proof.width}x{proof.height} -> docs/art/reference/selected/turntable-mip-proof.png")
    return 0


if __name__ == "__main__":
    sys.exit(main())
