"""The one implementation of the art acceptance numbers.

Two implementations of a metric is two metrics. A sheet was once reported as
carrying 30% more detail than the painter it replaces because the sprite was
measured one way and the baseline another; both numbers were honest and the
comparison was not. So the numbers in docs/ART_SPEC.md are defined as
"whatever this script prints", and both sides run this file.

    python3 tool/art_metrics.py docs/art/review/wall-sheet.png \
        --reference docs/art/wall-reference.png --cells 3 --block

Everything is measured on the **written file**, composited over the floor token,
because that is the only state a player ever sees.
"""

from __future__ import annotations

import argparse
import json
import pathlib
import statistics
import struct
import sys

from PIL import Image, ImageChops, ImageFilter, ImageStat

CELL = 512
FLOOR_TOKEN = (240, 224, 180, 255)
BLOCK_INSET = 31  # a wall sits inset 6% of a 512 cell
BLOCK_EDGE = 482
CALM_MIN = 0.20
CONCENTRATION_MIN = 2.2
PAIRWISE_MIN = 4.0
HF_REFERENCE_LOW = 0.7
HF_REFERENCE_HIGH = 1.6


def thresholds() -> dict[str, float]:
    return {
        "CALM_MIN": CALM_MIN,
        "CONCENTRATION_MIN": CONCENTRATION_MIN,
        "PAIRWISE_MIN": PAIRWISE_MIN,
        "HF_REFERENCE_LOW": HF_REFERENCE_LOW,
        "HF_REFERENCE_HIGH": HF_REFERENCE_HIGH,
    }


def read_png(path: str) -> Image.Image:
    """Decode fully, and refuse a file that is not a complete PNG."""
    raw = open(path, "rb").read()
    if raw[:8] != b"\x89PNG\r\n\x1a\n":
        raise SystemExit(f"{path}: not a PNG")
    offset, last = 8, None
    while offset + 8 <= len(raw):
        length = struct.unpack(">I", raw[offset : offset + 4])[0]
        last = raw[offset + 4 : offset + 8].decode("latin1")
        offset += 12 + length
        if last == "IEND":
            break
    if last != "IEND" or offset != len(raw):
        raise SystemExit(
            f"{path}: truncated PNG — no IEND, or {offset} bytes declared "
            f"against {len(raw)} on disk"
        )
    image = Image.open(path)
    image.load()
    return image


def flatten(image: Image.Image) -> Image.Image:
    ground = Image.new("RGBA", image.size, FLOOR_TOKEN)
    return Image.alpha_composite(ground, image.convert("RGBA")).convert("RGB")


def high_frequency(image: Image.Image) -> Image.Image:
    return ImageChops.difference(
        image, image.filter(ImageFilter.GaussianBlur(8))
    ).convert("L")


def measure(tile: Image.Image) -> dict[str, float]:
    detail = high_frequency(tile)
    size = 64
    blocks = [
        ImageStat.Stat(detail.crop((x, y, x + size, y + size))).stddev[0]
        for y in range(0, detail.height - size + 1, size)
        for x in range(0, detail.width - size + 1, size)
    ]
    median = statistics.median(blocks)
    return {
        # How much fine detail there is at all.
        "hf_median": round(median, 3),
        # Whether the detail is *placed* or merely everywhere. A drawing has
        # deliberate marks on a mostly calm surface; a texture swatch does not.
        "concentration": round(max(blocks) / median, 3) if median else 0.0,
        "calm_fraction": round(
            sum(1 for value in blocks if value < median * 0.5) / len(blocks), 3
        ),
    }


def mean_difference(a: Image.Image, b: Image.Image) -> float:
    stat = ImageStat.Stat(ImageChops.difference(a, b))
    return round(sum(stat.mean) / len(stat.mean), 3)


def slice_cells(image: Image.Image, cells: int, block: bool) -> list[Image.Image]:
    width = image.width // cells
    out = []
    for index in range(cells):
        left = index * width
        box = (
            (left + BLOCK_INSET, BLOCK_INSET, left + BLOCK_EDGE, BLOCK_EDGE)
            if block
            else (left, 0, left + width, image.height)
        )
        out.append(image.crop(box))
    return out


def add_check(
    checks: list[dict[str, object]],
    scope: str,
    metric: str,
    value: object,
    requirement: str,
    passed: bool | None,
    failure: str = "",
) -> None:
    checks.append(
        {
            "scope": scope,
            "metric": metric,
            "value": value,
            "requirement": requirement,
            "status": "PASS"
            if passed is True
            else "FAIL"
            if passed is False
            else "INFO",
            "failure": failure if passed is False else "",
        }
    )


def acceptance_checks(
    report: dict[str, object], sheet: Image.Image
) -> list[dict[str, object]]:
    checks: list[dict[str, object]] = []
    add_check(
        checks,
        "file",
        "mode",
        sheet.mode,
        "RGBA",
        sheet.mode == "RGBA",
        f"mode is {sheet.mode}, not RGBA",
    )
    alpha_extrema = report["alpha_extrema"]
    add_check(
        checks,
        "file",
        "alpha_extrema",
        alpha_extrema,
        "[0, 255]",
        alpha_extrema == [0, 255],
        f"alpha extrema {alpha_extrema} — transparency is not a real channel",
    )
    cells = int(report["cells"])
    expected_width = CELL * cells
    add_check(
        checks,
        "file",
        "width",
        sheet.width,
        f"{cells} × {CELL} = {expected_width}",
        sheet.width == expected_width,
        f"width {sheet.width} is not {cells} cells of {CELL}",
    )

    reference = report.get("reference")
    hf_low = hf_high = None
    if reference:
        hf_low = float(reference["hf_median"]) * HF_REFERENCE_LOW
        hf_high = float(reference["hf_median"]) * HF_REFERENCE_HIGH

    for index, variant in enumerate(report["variants"], start=1):
        scope = f"variant {index}"
        calm = float(variant["calm_fraction"])
        add_check(
            checks,
            scope,
            "calm_fraction",
            calm,
            f">= {CALM_MIN:.2f}",
            calm >= CALM_MIN,
            f"variant {index}: calm_fraction {calm} < {CALM_MIN:.2f} — the "
            "surface is textured everywhere, which is a swatch rather than a "
            "drawing",
        )
        concentration = float(variant["concentration"])
        add_check(
            checks,
            scope,
            "concentration",
            concentration,
            f">= {CONCENTRATION_MIN:g}",
            concentration >= CONCENTRATION_MIN,
            f"variant {index}: concentration {concentration} < "
            f"{CONCENTRATION_MIN:g} — the detail is spread evenly instead of "
            "placed",
        )
        hf = float(variant["hf_median"])
        if reference:
            assert hf_low is not None and hf_high is not None
            add_check(
                checks,
                scope,
                "hf_median",
                hf,
                f"{HF_REFERENCE_LOW:g}–{HF_REFERENCE_HIGH:g}× ref "
                f"({hf_low:.2f}–{hf_high:.2f})",
                hf_low <= hf <= hf_high,
                f"variant {index}: hf_median {hf} outside {hf_low:.2f}–"
                f"{hf_high:.2f} ({HF_REFERENCE_LOW:g}–{HF_REFERENCE_HIGH:g}x "
                "the reference)",
            )
        else:
            add_check(
                checks,
                scope,
                "hf_median",
                hf,
                "reported; no reference supplied",
                None,
            )

    for pair, value in report["pairwise_mean_difference"].items():
        number = float(value)
        add_check(
            checks,
            f"variants {pair}",
            "pairwise_mean_difference",
            number,
            f">= {PAIRWISE_MIN:g}/255",
            number >= PAIRWISE_MIN,
            f"variants {pair} differ by {number} < {PAIRWISE_MIN:g}/255 — the "
            "same tile with noise on it",
        )
    return checks


def markdown_summary(report: dict[str, object]) -> str:
    acceptance = report["acceptance"]
    verdict = "PASS" if acceptance["passed"] else "FAIL"
    lines = [
        f"### `{report['file']}` — {verdict}",
        "",
        "| Scope | Metric | Value | Requirement | Status |",
        "| --- | --- | ---: | --- | :---: |",
    ]
    for check in acceptance["checks"]:
        value = (
            json.dumps(check["value"], ensure_ascii=False)
            if isinstance(check["value"], (list, dict))
            else str(check["value"])
        )
        lines.append(
            f"| {check['scope']} | `{check['metric']}` | {value} | "
            f"{check['requirement']} | **{check['status']}** |"
        )
    lines.append("")
    return "\n".join(lines)


def write_text(path: str, content: str) -> None:
    target = pathlib.Path(path)
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text(content)


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("sheet", nargs="?")
    parser.add_argument(
        "--thresholds",
        action="store_true",
        help="print the canonical acceptance thresholds as JSON and exit",
    )
    parser.add_argument(
        "--reference", help="the code-drawn sheet to compare against"
    )
    parser.add_argument(
        "--cells",
        type=int,
        default=0,
        help="how many cells across; inferred from the width when omitted",
    )
    parser.add_argument(
        "--block",
        action="store_true",
        help="measure only the inset block, for cells that do not tile",
    )
    parser.add_argument(
        "--check",
        action="store_true",
        help="apply the docs/ART_SPEC.md thresholds and exit non-zero on any "
        "failure, naming it",
    )
    parser.add_argument(
        "--json-out", help="also write the machine-readable report to this path"
    )
    parser.add_argument(
        "--summary-out", help="also write a Markdown verdict table to this path"
    )
    args = parser.parse_args()

    if args.thresholds:
        json.dump(thresholds(), sys.stdout, indent=2)
        sys.stdout.write("\n")
        return 0
    if args.sheet is None:
        parser.error("sheet is required unless --thresholds is used")

    sheet = read_png(args.sheet)
    cells = args.cells or max(1, sheet.width // CELL)
    tiles = slice_cells(flatten(sheet), cells, args.block)
    report: dict[str, object] = {
        "file": args.sheet,
        "mode": sheet.mode,
        "size": list(sheet.size),
        "cells": cells,
        "alpha_extrema": list(sheet.getchannel("A").getextrema())
        if "A" in sheet.getbands()
        else None,
        "variants": [measure(tile) for tile in tiles],
        "pairwise_mean_difference": {
            f"{i + 1}-{j + 1}": mean_difference(tiles[i], tiles[j])
            for i in range(len(tiles))
            for j in range(i + 1, len(tiles))
        },
    }
    if args.reference:
        reference = flatten(read_png(args.reference))
        middle = slice_cells(reference, cells, args.block)[len(tiles) // 2]
        report["reference"] = measure(middle)

    checks = acceptance_checks(report, sheet)
    failures = [
        str(check["failure"]) for check in checks if check["status"] == "FAIL"
    ]
    report["acceptance"] = {"passed": not failures, "checks": checks}

    rendered = json.dumps(report, indent=2, ensure_ascii=False) + "\n"
    sys.stdout.write(rendered)
    if args.json_out:
        write_text(args.json_out, rendered)
    if args.summary_out:
        write_text(args.summary_out, markdown_summary(report))

    if not args.check:
        return 0
    if failures:
        sys.stderr.write("\nREJECTED by docs/ART_SPEC.md:\n")
        for failure in failures:
            sys.stderr.write(f"  - {failure}\n")
        return 1
    sys.stderr.write("\naccepted: every ART_SPEC threshold met\n")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
