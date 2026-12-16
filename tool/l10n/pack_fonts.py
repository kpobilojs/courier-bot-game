#!/usr/bin/env python3
"""Bundles a font for every script the game speaks, cut to the glyphs it uses.

The web build cannot reach a font CDN, and the engine's default font has no
Devanagari, no Bengali, no Arabic and no Han: on the built site those four
scripts came out as empty boxes, which is worse than English. A full Noto CJK
face is over ten megabytes, so the fonts are cut to exactly the characters in
the ARB files -- which is why this runs after translation, never before.

Cut by Google Fonts rather than locally on purpose: for Arabic and the Indic
scripts the glyphs a reader sees are not the code points in the text but
contextual forms reached through the font's own substitution tables, and the
subsetter that serves those scripts to browsers every day is better placed to
keep them than a one-off script is.

Regenerating needs the network. Playing does not: the cut fonts are committed.

The faces are under the SIL Open Font License, which travels with them as
`assets/fonts/OFL.txt`. This script does not write it and leaves it alone. A
re-cut that adds a face, or brings a new copyright year, needs that file's
copyright lines edited by hand; `test/theme/fonts_carry_their_licence_test.dart`
fails until they match the files.
"""
import json
import pathlib
import re
import sys
import time
import urllib.parse
import urllib.request

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from plurals import shown  # noqa: E402 - the path above is what finds it

ROOT = pathlib.Path(__file__).resolve().parents[2]
ARB = ROOT / 'lib' / 'l10n'
LANGUAGES = ROOT / 'lib' / 'l10n' / 'languages.dart'
OUT = ROOT / 'assets' / 'fonts'
UA = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) Chrome/120 Safari/537.36'

# Which locales need a face the engine does not already have, and which one.
# Latin and Cyrillic are left out: they render correctly as shipped.
FACES = {
    'hi': 'Noto Sans Devanagari',
    'bn': 'Noto Sans Bengali',
    'ar': 'Noto Sans Arabic',
    # Nastaliq, not naskh. Urdu is written in a hanging, strongly sloped
    # style; setting it in the Arabic naskh face is legible and reads as
    # foreign, the way English set in blackletter would.
    'ur': 'Noto Nastaliq Urdu',
    'zh': 'Noto Sans SC',
    'ja': 'Noto Sans JP',
    'ko': 'Noto Sans KR',
    'th': 'Noto Sans Thai',
}

WEIGHTS = [400, 700]


def characters(locale):
    """Every character the game can show a reader of this locale."""
    path = ARB / f'app_{locale}.arb'
    if not path.exists():
        return set()
    data = json.loads(path.read_text())
    chars = set()
    for key, value in data.items():
        if key.startswith('@') or not isinstance(value, str):
            continue
        # A plural's sentences, not its syntax.
        chars |= set(shown(value))
    # The placeholders are filled with numbers at runtime, and a level's own
    # English title is the fallback for a level translated later.
    chars |= set('0123456789')
    return {c for c in chars if c.isprintable() and not c.isspace()}


def language_names():
    """The picker's rows: code -> the language's name in itself.

    Every build shows all of them at once, so these characters have to be
    drawable no matter which language the player is reading. They are not in
    any ARB file -- a name written in its own script is the same string in all
    thirteen builds -- so without this the globe opens on a list with two rows
    of empty boxes.

    Read out of the Dart rather than repeated here. A copy would be a second
    place to forget.
    """
    source = LANGUAGES.read_text()
    pairs = re.findall(r"GameLanguage\('([a-z]{2})', '([^']+)'\)", source)
    if not pairs:
        raise RuntimeError(f'no languages found in {LANGUAGES}')
    return dict(pairs)


def fetch(family, weight, chars):
    text = ''.join(sorted(chars))
    query = urllib.parse.urlencode({
        'family': f'{family}:wght@{weight}',
        'text': text,
    })
    css = request(f'https://fonts.googleapis.com/css2?{query}')
    for line in css.splitlines():
        if 'src: url(' in line:
            url = line.split('url(', 1)[1].split(')', 1)[0]
            return request(url, binary=True)
    raise RuntimeError(f'no font url in the stylesheet for {family} {weight}')


def request(url, binary=False, attempts=4):
    last = None
    for attempt in range(attempts):
        try:
            req = urllib.request.Request(url, headers={'User-Agent': UA})
            with urllib.request.urlopen(req, timeout=120) as response:
                body = response.read()
            return body if binary else body.decode('utf-8')
        except Exception as error:  # noqa: BLE001 - report and retry
            last = error
            time.sleep(2 ** attempt)
    raise RuntimeError(f'{url}: {last}')


def slug(family):
    return family.replace(' ', '')


def covered_by(path):
    """The code points a built font can actually draw."""
    from fontTools.ttLib import TTFont

    with TTFont(path, lazy=True) as font:
        return set(font.getBestCmap().keys())


def check():
    """Every character the game can show must be drawable by something.

    The failure this exists for is silent: add a string, forget to re-cut the
    fonts, and one locale ships a row of empty boxes that no test and no
    English-reading reviewer will ever see.
    """
    from fontTools.ttLib import TTFont  # noqa: F401 - fail early if missing

    # Not manifest.json: the Chrome Web Store refuses a package that holds
    # more than one file by that name, and the extension's own manifest is the
    # one that has to keep it (tool/build_extension.sh checks for this now).
    manifest_path = OUT / 'faces.json'
    if not manifest_path.exists():
        print('no faces.json: run this script without --check first')
        return 1

    manifest = json.loads(manifest_path.read_text())
    coverage = {}
    for family, weights in manifest.items():
        points = None
        for name in weights.values():
            drawable = covered_by(OUT / name)
            points = drawable if points is None else (points & drawable)
        coverage[family] = points or set()

    problems = []
    checked = []
    for locale, family in FACES.items():
        chars = characters(locale)
        if not chars:
            # No ARB for this locale: the game does not speak it yet. Said
            # plainly rather than counted as checked -- a tally that includes
            # what it skipped is how a gap gets reported as coverage.
            continue
        checked.append(locale)
        if family not in coverage:
            problems.append(f'{locale}: needs {family}, which is not bundled')
            continue
        missing = sorted(c for c in chars if ord(c) not in coverage[family])
        if missing:
            shown = ' '.join(f'{c!r}' for c in missing[:12])
            problems.append(
                f'{locale}: {family} cannot draw {len(missing)} character(s): {shown}')

    for code, name in sorted(language_names().items()):
        family = FACES.get(code)
        if family is None:
            # Latin or Cyrillic: the engine's own font draws these, which is
            # why they were never bundled.
            continue
        if family not in coverage:
            problems.append(f'{code}: {name} needs {family}, which is not bundled')
            continue
        missing = sorted(c for c in name if ord(c) not in coverage[family])
        if missing:
            shown = ' '.join(f'{c!r}' for c in missing)
            problems.append(
                f'the language picker cannot draw {name!r} ({code}): {shown}')

    if problems:
        print('\n'.join(problems))
        print('\nRe-cut the fonts: python3 tool/l10n/pack_fonts.py')
        return 1
    # Locales the game speaks that need no bundled face. Named rather than
    # left out: a report that lists only what it looked at reads as a report
    # on everything.
    translated = sorted(
        path.stem.removeprefix('app_') for path in ARB.glob('app_*.arb'))
    engine = [loc for loc in translated if loc not in FACES]
    skipped = sorted(set(FACES) - set(checked))

    print(f'every character is drawable in: {", ".join(sorted(checked))}')
    if engine:
        print(f'no bundled face needed, the engine draws these: '
              f'{", ".join(engine)}')
    if skipped:
        print(f'not translated yet, nothing to check: {", ".join(skipped)}')
    return 0


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    names = language_names()
    wanted = {}
    for locale, family in FACES.items():
        chars = characters(locale)
        if not chars:
            continue
        # Its own name goes in even for a face whose locale is not the one
        # being read: the list shows every language to every player.
        chars |= set(names.get(locale, ''))
        wanted.setdefault(family, set()).update(chars)

    if not wanted:
        print('no locale needs a bundled face')
        return

    manifest = {}
    for family, chars in sorted(wanted.items()):
        files = {}
        for weight in WEIGHTS:
            data = fetch(family, weight, chars)
            name = f'{slug(family)}-{weight}.ttf'
            (OUT / name).write_bytes(data)
            files[weight] = name
            print(f'{name:34} {len(chars):5} glyphs  {len(data) / 1024:8.1f} KB')
        manifest[family] = files

    (OUT / 'faces.json').write_text(
        json.dumps(manifest, ensure_ascii=False, indent=2) + '\n')
    print(f'\n{len(manifest)} families in {OUT.relative_to(ROOT)}')


if __name__ == '__main__':
    sys.exit(check() if '--check' in sys.argv else main())
