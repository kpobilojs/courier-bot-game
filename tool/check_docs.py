#!/usr/bin/env python3
"""The documents that describe *now* are held to what the code actually does.

Every number in this project that a test can reach has stayed true. The
catalogue is checked by the solver on every run, the translations by
`tool/l10n/check_translations.py`, the sprite sheets by `tool/art_metrics.py`.
The numbers that went stale were the ones written in prose, where nothing
looked at them: `docs/STATUS.md` said nine levels and forty-two levels in the
same file while the catalogue held fifty, and said the analytics client was not
started while `lib/analytics/` was on disk.

So this reads the facts out of the code and holds the prose to them. It is
deliberately narrow -- seven checks, each one a mistake this repository has
actually made -- because a checker that flags plausible prose gets switched
off, and a switched-off checker is what we already had.

`docs/DECISIONS.md`, `docs/EXTERNAL_REVIEW.md` and `docs/art/HANDOFF.md` are
exempt from the count checks and always will be. They are records of a moment:
an entry that said "the catalogue holds 42 levels" in September was true when
it was written, and editing it to say fifty would destroy the only thing a log
is for. What a log owes instead is a visible date and status on every entry,
which `check_decision_log_metadata` requires.

Run it from the repository root:  python3 tool/check_docs.py
"""
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent

# Documents that describe the project as it is today, and must therefore agree
# with it. Everything under docs/ is included except the records of a moment;
# a new document joins this list by existing.
#
# `DECISIONS.md` and `EXTERNAL_REVIEW.md` record what was decided and what was
# found, on a date. `art/HANDOFF.md` is an append-only thread between two
# agents. Editing a past entry in any of them to match today's catalogue would
# destroy the only thing they are for. They are also where "levels" most often
# means luma, not content.
A_RECORD_OF_A_MOMENT = {
    'docs/DECISIONS.md',
    'docs/EXTERNAL_REVIEW.md',
    'docs/art/HANDOFF.md',
}

# Numbers spelled out, because half this repository's prose writes them that
# way -- "forty-two validated levels" is how the roadmap said it.
WORDS = {
    'one': 1, 'two': 2, 'three': 3, 'four': 4, 'five': 5, 'six': 6,
    'seven': 7, 'eight': 8, 'nine': 9, 'ten': 10, 'eleven': 11,
    'twelve': 12, 'thirteen': 13, 'fourteen': 14, 'fifteen': 15,
    'twenty': 20, 'twenty-five': 25, 'thirty': 30, 'forty': 40,
    'forty-two': 42, 'fifty': 50, 'sixty': 60, 'one hundred': 100,
}


def current_docs():
    """Every document that claims to describe the present."""
    found = [ROOT / 'README.md', ROOT / 'AGENTS.md']
    for path in sorted((ROOT / 'docs').rglob('*.md')):
        if rel(path) not in A_RECORD_OF_A_MOMENT:
            found.append(path)
    return found


def number(text):
    """The integer a match wrote, in digits or in words."""
    text = text.strip().lower()
    if text.isdigit():
        return int(text)
    return WORDS.get(text)


NUMBER = r'(\d+|' + '|'.join(sorted(WORDS, key=len, reverse=True)) + r')'


# --------------------------------------------------------------------------
# The facts, read out of the code rather than remembered.
# --------------------------------------------------------------------------

def catalogue_paths():
    """The level files, in the order the catalogue lists them.

    Order matters and is not the same as the filenames sorted: `starter-014`
    sits at position 29 because the owner moved it there, and its id was
    deliberately not renamed (D-055).
    """
    source = (ROOT / 'lib/levels/level_catalog.dart').read_text()
    return re.findall(r"'(assets/levels/[^']+\.json)'", source)


def cell_arrivals(paths):
    """The catalogue position each kind of cell first appears at."""
    arrivals = {}
    for position, relative in enumerate(paths, start=1):
        level = json.loads((ROOT / relative).read_text())
        for key in ('walls', 'ice', 'conveyors', 'balloons', 'turntables'):
            if level.get(key) and key not in arrivals:
                arrivals[key] = position
    return arrivals


def language_count():
    source = (ROOT / 'lib/l10n/languages.dart').read_text()
    block = source.split('const gameLanguages')[1].split('];')[0]
    return len(re.findall(r'GameLanguage\(', block))


def open_at_first_visit():
    source = (ROOT / 'lib/persistence/access_clock.dart').read_text()
    return int(re.search(r'openAtFirstVisit = (\d+)', source).group(1))


# --------------------------------------------------------------------------
# The checks.
# --------------------------------------------------------------------------

def check_level_count(problems, levels):
    """A count that claims to be the whole catalogue must be its real size.

    Only phrasings that unambiguously mean *the catalogue* are matched. A bare
    "N levels" is not one of them: this project's prose uses it for the
    cadence ("a new cell every ten levels"), for the tutorial's length, for a
    release's size, and -- in the art documents -- for units of luma. A
    checker that flagged all of those would be turned off within a week.

    The cost of being narrow is that a new phrasing evades it. The answer to
    that is not a cleverer regex but fewer places restating the number:
    `docs/STATUS.md` holds the count, and everything else should point at it.
    """
    patterns = [
        rf'{NUMBER}[ -](?:validated|bundled|authored|playable) levels?\b',
        rf'catalogue holds {NUMBER}',
        rf'{NUMBER}-level catalogue',
        rf'(?:shows|carries|holds|contains) {NUMBER} levels?\b',
        rf'there are {NUMBER} levels?\b',
        rf'{NUMBER} levels? on the\b',
    ]
    for path in current_docs():
        for line_number, line in enumerate(path.read_text().splitlines(), 1):
            for pattern in patterns:
                for match in re.finditer(pattern, line, re.IGNORECASE):
                    said = number(match.group(1))
                    if said is None or said == levels:
                        continue
                    problems.append(
                        f'{rel(path)}:{line_number}: says {match.group(0)!r}, '
                        f'but the catalogue holds {levels}')


def check_language_count(problems, languages):
    for path in current_docs():
        for line_number, line in enumerate(path.read_text().splitlines(), 1):
            for match in re.finditer(rf'{NUMBER} languages\b', line, re.I):
                said = number(match.group(1))
                if said is not None and said != languages:
                    problems.append(
                        f'{rel(path)}:{line_number}: says {match.group(0)!r}, '
                        f'but the game offers {languages}')


def check_cell_grid(problems, arrivals):
    """The backlog's shipped list must name the positions cells arrive at.

    D-024 promised a new kind of cell at a fixed position, which is a promise
    to the player rather than a filing convention, so a heading that puts ice
    at a level it does not arrive at is worth catching.
    """
    path = ROOT / 'docs/MECHANICS_BACKLOG.md'
    names = {
        'ice': 'ice', 'conveyor': 'conveyors',
        'balloon': 'balloons', 'turntable': 'turntables',
    }
    # Walls take a slot on D-024's grid but were never a candidate: they are
    # part of the original MVP board, and this file is the backlog of cells
    # that had to earn their way on.
    seen = {'walls'}
    for line_number, line in enumerate(path.read_text().splitlines(), 1):
        heading = re.match(r'### (\w+) — levels? (\d+)', line)
        if not heading:
            continue
        name, first = heading.group(1).lower(), int(heading.group(2))
        key = names.get(name)
        if key is None:
            continue
        seen.add(key)
        arrived = arrivals.get(key)
        if arrived is None:
            problems.append(
                f'{rel(path)}:{line_number}: {name} is listed but no level '
                f'uses it')
        elif arrived != first:
            problems.append(
                f'{rel(path)}:{line_number}: {name} is headed "levels {first}-" '
                f'but its first level is {arrived}')
    for key in sorted(set(arrivals) - seen):
        problems.append(
            f'{rel(path)}: {key} arrives at level {arrivals[key]} and is not '
            f'listed under Shipped')


def check_status_facts_table(problems, levels, languages, open_first):
    """`docs/STATUS.md` is where the numbers live, so it is checked by name.

    Every other document is checked by phrasing, which a new sentence can slip
    past. This one cannot: the table is addressed by its row labels, so a value
    that goes stale is caught whatever prose surrounds it. If this table and
    the code ever disagree, the table is the one that is wrong.
    """
    path = ROOT / 'docs/STATUS.md'
    rows = dict(re.findall(r'^\| ([^|]+?) +\| (.+?) +\|$',
                           path.read_text(), re.MULTILINE))
    expected = {
        'Levels in the catalogue': str(levels),
        'Languages offered': str(languages),
        'Open on a first visit': str(open_first),
    }
    for label, want in expected.items():
        if label not in rows:
            problems.append(
                f'{rel(path)}: the facts table has no "{label}" row')
        elif not re.search(rf'\b{want}\b', rows[label]):
            problems.append(
                f'{rel(path)}: the facts table says "{label}: {rows[label]}", '
                f'but the code says {want}')


def check_readme_lists_every_document(problems):
    """A document nobody links to is a document nobody reads.

    Sixteen of them accumulated, including the whole `docs/agents/` protocol.
    """
    readme = (ROOT / 'README.md').read_text()
    linked = set(re.findall(r'\((docs/[A-Za-z0-9_/.\-]+\.md)\)', readme))
    for path in sorted((ROOT / 'docs').rglob('*.md')):
        relative = rel(path)
        if relative not in linked:
            problems.append(f'README.md does not link {relative}')
    for relative in sorted(linked):
        if not (ROOT / relative).exists():
            problems.append(f'README.md links {relative}, which does not exist')


def check_architecture_map(problems):
    """The module map must name every directory under `lib/`, and no phantoms.

    It listed `level_validator.dart`, which has never existed, and omitted
    `lib/l10n/`, which is thirteen languages of the product.
    """
    path = ROOT / 'docs/ARCHITECTURE.md'
    text = path.read_text()
    fenced = re.search(r'```text\n(.*?)```', text, re.DOTALL)
    if fenced is None:
        problems.append(f'{rel(path)}: the module map is gone')
        return
    mapped = fenced.group(1)
    # The map covers lib/ and then assets/. Search only the first half for
    # library directories, or an `assets/audio/` entry would answer for a
    # `lib/audio/` that nothing documents.
    lib_map = mapped.split('\nassets/')[0]
    for directory in sorted(p for p in (ROOT / 'lib').iterdir() if p.is_dir()):
        if f'{directory.name}/' not in lib_map:
            problems.append(
                f'{rel(path)}: the module map does not mention lib/'
                f'{directory.name}/')
    # A file named in the map must exist, unless it sits under a directory the
    # map marks "planned" -- naming a boundary before building it is half of
    # what the map is for. `experiments/ # planned lightweight seam` covers
    # the files indented beneath it, so the marker is carried down until the
    # indent returns to that level or shallower.
    planned_at = None
    for line in mapped.splitlines():
        if not line.strip():
            continue
        indent = len(line) - len(line.lstrip())
        if planned_at is not None and indent <= planned_at:
            planned_at = None
        if 'planned' in line.lower():
            planned_at = indent
            continue
        named = re.match(r'\s+([a-z0-9_]+\.dart)\b', line)
        if not named or planned_at is not None:
            continue
        if not list((ROOT / 'lib').rglob(named.group(1))):
            problems.append(
                f'{rel(path)}: the module map names {named.group(1)}, which is '
                f'not in lib/')


def check_decision_log_metadata(problems):
    """Every decision carries a date and a status (AGENTS.md section 12), and
    every number appears once.

    Without a date and status a reader cannot tell a live decision from one
    that was quietly overtaken, which is the failure the log exists to prevent.

    The uniqueness check was added after it happened: two sessions working in
    parallel each wrote a D-065, neither able to see the other's, and both
    reached `master`. Nothing caught it -- every reference to "D-065" in the
    repository then pointed at whichever of the two the reader found first.
    A decision number is an identifier the whole repository cites, so a
    repeated one is worse than a missing one.
    """
    path = ROOT / 'docs/DECISIONS.md'
    text = path.read_text()

    seen = {}
    for name in re.findall(r'^## (D-\d+)', text, re.MULTILINE):
        seen[name] = seen.get(name, 0) + 1
    for name, count in sorted(seen.items()):
        if count > 1:
            problems.append(
                f'{rel(path)}: {name} appears {count} times. A decision number '
                f'is cited across the repository, so it has to mean one thing; '
                f'give the later entry the next free number and repoint what '
                f'referred to it.')

    entries = re.split(r'\n## (D-\d+)', text)
    for i in range(1, len(entries), 2):
        name, body = entries[i], entries[i + 1]
        missing = [
            field for field in ('Date', 'Status')
            if f'**{field}:**' not in body
        ]
        if missing:
            problems.append(
                f'{rel(path)}: {name} has no ' + ' and no '.join(missing))


def rel(path):
    return str(pathlib.Path(path).relative_to(ROOT))


def main():
    paths = catalogue_paths()
    levels = len(paths)
    arrivals = cell_arrivals(paths)
    languages = language_count()

    problems = []
    check_level_count(problems, levels)
    check_language_count(problems, languages)
    check_status_facts_table(
        problems, levels, languages, open_at_first_visit())
    check_cell_grid(problems, arrivals)
    check_readme_lists_every_document(problems)
    check_architecture_map(problems)
    check_decision_log_metadata(problems)

    if problems:
        print(f'{len(problems)} document(s) disagree with the code:\n')
        print('\n'.join(problems))
        return 1

    arrival_list = ', '.join(
        f'{key} at {position}'
        for key, position in sorted(arrivals.items(), key=lambda kv: kv[1]))
    print(
        f'Documents agree with the code: {levels} levels ({arrival_list}), '
        f'{languages} languages, {open_at_first_visit()} open on a first '
        f'visit.')
    return 0


if __name__ == '__main__':
    sys.exit(main())
