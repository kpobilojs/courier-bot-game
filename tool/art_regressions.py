"""Every sheet we turned down, re-run against the thresholds we turned it down with.

Rule 6 of docs/agents/PROTOCOL.md. A rejection that leaves no trace lets the
same round happen again, so the rejected artefact is committed and this asserts
what we claimed about it:

  caught: metric  -- a threshold rejects it, and must keep rejecting it. If a
                     later loosening lets one of these through, that is a
                     regression in the acceptance criteria and this fails.
  caught: eyes    -- rejected by judgement, and no number separates it from
                     acceptable work. Printed as an open gap on every run and
                     never asserted, because inventing a threshold to close a
                     gap under deadline is exactly how the first two got past.

    python3 tool/art_regressions.py
"""

from __future__ import annotations

import json
import pathlib
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
INDEX = ROOT / "docs" / "art" / "rejected" / "index.json"


def main() -> int:
    index = json.loads(INDEX.read_text())
    failures: list[str] = []
    gaps: list[str] = []

    for fixture in index["fixtures"]:
        path = INDEX.parent / fixture["file"]
        if not path.exists():
            failures.append(f"{fixture['file']}: missing")
            continue

        run = subprocess.run(
            [sys.executable, str(ROOT / "tool" / "art_metrics.py"), str(path)]
            + list(fixture.get("args", []))
            + ["--check"],
            capture_output=True,
            text=True,
            cwd=ROOT,
        )

        caught = fixture.get("caught", "eyes")
        explanation = fixture.get("by") or fixture.get("reason") or caught

        if caught == "metric":
            if run.returncode == 0:
                failures.append(
                    f"{fixture['file']}: passes --check, but it was rejected "
                    f"for {explanation}. Either a threshold was loosened "
                    "or this fixture is now acceptable; say which in the thread."
                )
            else:
                print(f"  rejected, as recorded  {fixture['file']}")
        else:
            gaps.append(f"{fixture['file']}: {explanation}")
            print(
                f"  {'still passes' if run.returncode == 0 else 'now rejected'}"
                f"        {fixture['file']}  (caught by eyes only)"
            )

    if gaps:
        sys.stderr.write(
            "\nOpen gaps — rejected by judgement, no number to catch them:\n"
        )
        for gap in gaps:
            sys.stderr.write(f"  - {gap}\n")

    if failures:
        sys.stderr.write("\nFAILED:\n")
        for failure in failures:
            sys.stderr.write(f"  - {failure}\n")
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
