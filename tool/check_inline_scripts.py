#!/usr/bin/env python3
"""Prints every inline <script> in the built pages, and nothing when there are none.

A Chrome extension page runs under the manifest's
`script-src 'self' 'wasm-unsafe-eval'`, and Manifest V3 has no 'unsafe-inline'
to grant. An inline script there is not degraded, it is refused: Chrome blocks
it and whatever it was going to do never happens.

Courier Bot 0.1.2 went to the store with the boot screen's own script inline.
Nothing called the Flutter loader, and every player watched "Loading..." for
ever. The website has no such policy and was fine throughout, which is why
testing the site could not have found it and why `tool/build_extension.sh`
calls this on the built output rather than on `web/`.
"""
import pathlib
import re
import sys


def inline_scripts(root: pathlib.Path) -> list[str]:
    found = []
    for page in sorted(root.rglob('*.html')):
        text = page.read_text(errors='ignore')
        for match in re.finditer(r'<script([^>]*)>(.*?)</script>', text, re.S):
            body = match.group(2).strip()
            if body:
                where = page.relative_to(root)
                found.append(f'{where}: {len(body)} bytes of inline script')
    return found


if __name__ == '__main__':
    target = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else 'build/extension')
    print('\n'.join(inline_scripts(target)))
