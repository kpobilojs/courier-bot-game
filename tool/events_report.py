#!/usr/bin/env python3
"""Turn a copy of the endpoint's `events.jsonl` into the drop-off curve.

Run from anywhere:

    python3 tool/events_report.py                      # analytics-data/events.jsonl
    python3 tool/events_report.py path/to/events.jsonl
    python3 tool/events_report.py --csv levels.csv     # the table, for a spreadsheet
    python3 tool/events_report.py --skip-first 0       # count the test rows too
    python3 tool/events_report.py --surface extension  # one kind of build only

Copy the file off the endpoint's disk into `analytics-data/` (ignored by git).
The copy is private and stays out of the repository.

Two mistakes this exists to stop, both of which the one-liners it replaced
made:

**A level id is not a position.** The curve is read by where a level sits in
the catalogue, and ids stopped matching positions when `starter-014` was moved
to 29 without being renamed (D-055) -- progress is keyed by the id, so it never
will be. Counting by id and sorting the result gives a curve with a spike in
the wrong place. The order is read out of `lib/levels/level_catalog.dart` the
same way `tool/check_docs.py` reads it, by calling that script rather than
parsing the Dart a second time.

**The first rows are not players.** Six were sent by hand while the service was
being set up and checked, so `--skip-first` defaults to six. Nothing in a row says it was a test, so later test traffic cannot be
told apart and is counted.

**The website and the extension are different audiences.** Each report names
the build that sent it -- `web`, `extension`, and `android` for a build that
does not report yet -- so the report prints how many rows came from each, and
`--surface` counts one alone. Rows stored before reports carried a surface have
none, and are shown as `unknown (before surface)`; `--surface unknown` counts
those alone.

What a row is, and therefore what the numbers can and cannot mean, is printed
at the top of every report rather than kept here, because the report is what
gets read. Standard library only, so it runs wherever Python does.
"""

from __future__ import annotations

import argparse
import collections
import csv
import dataclasses
import io
import json
import pathlib
import sys

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parent

sys.path.insert(0, str(HERE))
sys.path.insert(0, str(ROOT / 'server'))

import check_docs  # noqa: E402  the catalogue, read the one way it is read
import events  # noqa: E402  the four event shapes the endpoint accepts

# Where the owner's copy lives by default. Ignored by git: the file is the
# only record of what players did, and it is not the repository's to publish.
DEFAULT_PATH = ROOT / 'analytics-data' / 'events.jsonl'

# The rows sent by hand before any player: three from setting the service up
# and three from the end-to-end check after the first deploy.
TEST_ROWS = 6

# Rows the operator sent themselves, written down at the time, exactly.
#
# `--skip-first` only removes rows from the top of the file, which is where the
# setup checks sit. Testing done after real traffic has arrived lands in the
# middle, and there is nothing in a row to tell it apart: the reports carry no
# identifier, which is the point of them.
#
# So the only honest way to exclude it is to write down what was done, and the
# entry has to be **exact and counted**. An earlier version keyed on the hour
# and the surface, which would have deleted any real player who happened to
# play in the same hour as the operator's own check.
#
# Each key is a whole row as the receiver stored it, and the value is how many
# of that row to drop. The count is the guard: one more identical row is
# somebody else, and it is counted. `--include-tests` counts them all.
#
# Empty in the public repository. The entries are rows from the real data
# file, and the data file is not the repository's to publish; whoever runs a
# receiver keeps their own list. The format is, for example:
#
#     '{"event":"level_started","level":"starter-001","version":"0.1.3",'
#     '"surface":"web","hour":"2026-01-01T12"}': 1,
OWNER_TESTS: dict[str, int] = {}

# Rows nobody can attribute, kept out of the counts and out of the bin.
#
# Because the reports carry no identifier, a burst of rows can be impossible
# to assign: plausibly the operator's own play, plausibly a first real player.
# That is not a defect to fix: it is what D-071 bought, and this is its price.
#
# Counting such rows would risk making the first "real player" numbers the
# developer's own. Deleting them could throw away the only real data there is.
# Both are worse than saying so: they are left out of the counts and named in
# the report, every time, so that nobody later reads them as a player or
# quietly loses them. Same format as OWNER_TESTS, and empty here for the same
# reason.
#
# What stops this recurring is not a better rule here. It is the About screen:
# the operator turns the counts off in their own copy, and their play stops
# arriving at all.
UNATTRIBUTED: dict[str, int] = {}

# What each event contributes to the report, and the one field it is read by.
# The types come from `server/events.py`, so a row is judged by the same
# schema that let it in. Only the field the report uses is required: a
# property added to an event later must not turn every older row into a
# malformed one.
READ_BY = {
    'opened': 'levels_open',
    'level_started': 'level',
    'level_completed': 'level',
    'run_failed': 'level',
}

# The surfaces a row can name, in the order the report lists them. They are
# the endpoint's rule (`events.STRINGS['surface']`), which the tests hold this
# to; a row naming anything else is not one the endpoint wrote.
SURFACES = ('web', 'extension', 'android', 'itch')

# A row with no `surface`: every row the endpoint stored before the game sent
# one, and every row from a build that still does not.
BEFORE_SURFACE = 'unknown (before surface)'

# What `--surface` is given to count those rows alone.
UNKNOWN = 'unknown'

# How many of anything open-ended the report lists before it sums the rest:
# malformed lines quoted by number, unknown level ids, editions, build
# versions. Until its value rules the endpoint took any short string in the
# last three from anyone, and those rows stay in the file, so without a limit
# enough distinct junk would bury the table it is next to.
LISTED = 10


@dataclasses.dataclass
class LevelCounts:
    starts: int = 0
    completions: int = 0
    failed_runs: int = 0

    def completion_rate(self) -> float | None:
        return self.completions / self.starts if self.starts else None

    def runs_per_start(self) -> float | None:
        if not self.starts:
            return None
        return (self.completions + self.failed_runs) / self.starts

    def rows(self) -> int:
        return self.starts + self.completions + self.failed_runs


@dataclasses.dataclass
class SurfaceCounts(LevelCounts):
    """What one surface sent: every event, whatever level it names."""

    opens: int = 0

    def rows(self) -> int:
        return self.opens + super().rows()


@dataclasses.dataclass
class Tally:
    catalogue: list[str]
    # The `--surface` asked for: one of SURFACES, UNKNOWN, or None for all.
    surface: str | None = None
    lines_total: int = 0
    skipped: int = 0
    owner_tests: int = 0
    unattributed: int = 0
    counted: int = 0
    # Readable rows from a surface other than `surface`: in `by_surface`,
    # and nowhere else.
    other_surfaces: int = 0
    # Every readable row after the test rows, by surface, whatever `surface`
    # is. Rows without one are under BEFORE_SURFACE.
    by_surface: dict[str, SurfaceCounts] = dataclasses.field(
        default_factory=dict)
    opened: collections.Counter = dataclasses.field(
        default_factory=collections.Counter)  # (edition, levels_open) -> n
    levels: dict[str, LevelCounts] = dataclasses.field(default_factory=dict)
    unknown_levels: dict[str, LevelCounts] = dataclasses.field(
        default_factory=dict)
    malformed: list[tuple[int, str]] = dataclasses.field(default_factory=list)
    versions: collections.Counter = dataclasses.field(
        default_factory=collections.Counter)
    first_hour: str | None = None
    last_hour: str | None = None

    def __post_init__(self) -> None:
        for level_id in self.catalogue:
            self.levels.setdefault(level_id, LevelCounts())
        for label in (*SURFACES, BEFORE_SURFACE):
            self.by_surface.setdefault(label, SurfaceCounts())

    def opens(self) -> int:
        return sum(self.opened.values())

    def opens_with_open(self, position: int) -> int:
        """Opens whose `levels_open` reached this position."""
        return sum(n for (_, open_), n in self.opened.items()
                   if open_ >= position)

    def unknown_rows(self) -> int:
        return sum(c.rows() for c in self.unknown_levels.values())


def load_catalogue() -> list[str]:
    """Level ids in catalogue order: index 0 is position 1.

    The id is read from each level file rather than from its name. They agree
    today, but the id is what the game sends, and a file renamed without its
    id would otherwise count its rows under a level that does not exist.
    """
    return [
        json.loads((check_docs.ROOT / path).read_text(encoding='utf-8'))['id']
        for path in check_docs.catalogue_paths()
    ]


def surface_label(row: dict) -> str:
    """The surface a readable row names, or BEFORE_SURFACE if it names none."""
    return row.get('surface', BEFORE_SURFACE)


def tally(lines, catalogue: list[str], skip_first: int = TEST_ROWS,
          surface: str | None = None, include_tests: bool = False) -> Tally:
    """Count `lines` (an iterable of str) against `catalogue`.

    Never raises on content. A line that is not a row the endpoint could have
    written is recorded as malformed, with its number, and left out.

    `surface` counts the rows of one surface alone -- one of SURFACES, or
    UNKNOWN for the rows that name none. Every readable row is still counted
    in `by_surface`, so the split can be read whatever was chosen.

    Rows matching OWNER_TESTS are left out unless `include_tests`, and counted
    in `owner_tests` so the report can say how many went.
    """
    if surface is not None and surface not in (*SURFACES, UNKNOWN):
        raise ValueError(f'no surface is called {surface!r}')
    wanted = BEFORE_SURFACE if surface == UNKNOWN else surface
    result = Tally(catalogue=list(catalogue), surface=surface)
    known = set(result.catalogue)
    # A copy, so a second tally in the same process starts with the full count
    # again rather than with what the first one used up.
    remaining = dict(OWNER_TESTS)
    unclaimed = dict(UNATTRIBUTED)

    for number, line in enumerate(lines, start=1):
        result.lines_total += 1
        if number <= skip_first:
            result.skipped += 1
            continue

        problem = _read(line)
        if isinstance(problem, str):
            result.malformed.append((number, problem))
            continue
        row = problem
        if not include_tests:
            key = line.strip()
            if remaining.get(key, 0) > 0:
                remaining[key] -= 1
                result.owner_tests += 1
                continue
            if unclaimed.get(key, 0) > 0:
                unclaimed[key] -= 1
                result.unattributed += 1
                continue
        name = row['event']
        label = surface_label(row)
        by_surface = result.by_surface[label]
        if name == 'opened':
            by_surface.opens += 1
        elif name == 'level_started':
            by_surface.starts += 1
        elif name == 'level_completed':
            by_surface.completions += 1
        else:
            by_surface.failed_runs += 1
        if wanted is not None and label != wanted:
            result.other_surfaces += 1
            continue

        result.counted += 1

        version = row.get('version')
        result.versions[version if isinstance(version, str) else '(none)'] += 1
        hour = row.get('hour')
        if isinstance(hour, str):
            if result.first_hour is None or hour < result.first_hour:
                result.first_hour = hour
            if result.last_hour is None or hour > result.last_hour:
                result.last_hour = hour

        if name == 'opened':
            edition = row.get('edition')
            edition = edition if isinstance(edition, str) else '(none)'
            result.opened[(edition, row['levels_open'])] += 1
            continue

        level_id = row['level']
        if level_id in known:
            counts = result.levels[level_id]
        else:
            counts = result.unknown_levels.setdefault(level_id, LevelCounts())
        if name == 'level_started':
            counts.starts += 1
        elif name == 'level_completed':
            counts.completions += 1
        else:
            counts.failed_runs += 1

    return result


def _read(line: str):
    """The row on this line, or a short reason it is not one."""
    text = line.strip()
    if not text:
        return 'blank line'
    try:
        row = json.loads(text)
    except (ValueError, RecursionError):
        # RecursionError is what a line of ten thousand '[' raises. Nothing
        # the endpoint writes looks like that, but a damaged file is exactly
        # when this must not stop.
        return 'not JSON'
    if not isinstance(row, dict):
        return 'JSON, but not an object'
    name = row.get('event')
    if not isinstance(name, str) or name not in events.SCHEMA:
        # Not echoed: the endpoint never stored one, so this is a damaged or
        # foreign file, and its contents are nobody's business in a report.
        return 'no event, or not one of the four'
    field = READ_BY.get(name)
    if field is None:
        return f'{name}: this report does not know how to read it'
    kind = events.SCHEMA[name][field]
    value = row.get(field)
    if isinstance(value, bool) or not isinstance(value, kind):
        return f'{name}: {field} is missing or not {kind.__name__}'
    if kind is str and not value:
        return f'{name}: {field} is empty'
    # Optional, and read by every section once it is there. The endpoint has
    # only ever stored one of the three names, so anything else is a damaged
    # or foreign line -- and counting it under a surface of its own would add
    # a row to the split that no build sent. Not echoed, like the event name.
    if 'surface' in row and row['surface'] not in SURFACES:
        return f'{name}: surface is none of {", ".join(SURFACES)}'
    return row


# --------------------------------------------------------------------------
# Output.
# --------------------------------------------------------------------------

def header(skip_first: int, catalogue_size: int) -> str:
    open_first = check_docs.open_at_first_visit()
    return f"""\
WHAT THESE NUMBERS ARE
======================
Every row is one event with no identifier: no player, device or session id,
and a time rounded to the arrival hour (UTC). So:

- Rows cannot be linked. A "start" is a level screen opening, not a player.
  Nothing here counts people, follows one through the game, or measures
  retention. Opens are app starts, not visitors.
- Replays count. Reopening a level is another start, every solve is another
  completion (re-solving under par included), and every failed run counts.
  Completion rate can therefore exceed 100%, and runs per start is attempts
  per screen opening, not per player.
- The calendar caps what can be started. A browser sees {open_first} levels on its
  first day and one more per calendar day after, up to {catalogue_size}. The
  URL unlock on the test site opens all {catalogue_size} at once, but a build
  whose rows name a surface sends nothing while it is on; rows without a
  surface can include such sessions. Open levels can be played in any order,
  so a start does not mean the level before it was solved. Fewer starts past
  position {open_first} is partly the calendar, not difficulty: read a
  position's starts against "opens with it open", the opens whose levels_open
  reached that position.
- Positions are today's catalogue (lib/levels/level_catalog.dart). A row sent
  by a build that ordered the levels differently is counted where its id sits
  now.
- Counts are a floor. The client never retries or queues, so a blocked or
  offline player sends nothing.
- Surfaces are added together unless --surface picks one. Each row names the
  build that sent it (web, extension, android); rows stored before reports
  carried one name none and are shown as "{BEFORE_SURFACE}".
- The first {skip_first} line(s) were skipped as test rows (--skip-first).
  Testing done later has no marker in the row, so each such row is written out
  in full, with a count, in OWNER_TESTS; --include-tests counts them. A row
  beyond that count is somebody else and is counted.
- Small numbers mean little. A rate over a handful of starts is an anecdote.
"""


def _shown(value: str) -> str:
    """A string from a row, in a form that is safe to print.

    The endpoint is unauthenticated, and until its value rules
    (`server/events.py`) it stored any short string in `level`, `edition` and
    `version`. Those rows stay in the append-only file, and JSON can spell
    every code point in one:
    `\\u001b` is an escape that retitles or clears the owner's terminal,
    `\\n` starts a line that looks like the report's own, and a lone surrogate
    such as `\\ud800` cannot be encoded as UTF-8 at all, so printing it raised
    and stopped every later run on the same append-only file. `ascii()` turns
    all of those into visible escapes and leaves an ordinary id as it is. It
    is also one-to-one, so two different values never print the same.
    """
    return ascii(value)[1:-1]


def _top(counts, limit: int = LISTED):
    """The `limit` largest (value, n) pairs, then how many values and how
    much n were left out. Ties go to the smaller value, so a run is stable."""
    ranked = sorted(counts.items(), key=lambda item: (-item[1], item[0]))
    rest = ranked[limit:]
    return ranked[:limit], len(rest), sum(n for _, n in rest)


def _rate(value: float | None) -> str:
    return '-' if value is None else f'{value:.0%}'


def _ratio(value: float | None) -> str:
    return '-' if value is None else f'{value:.2f}'


def report(result: Tally, skip_first: int, source: str) -> str:
    out = io.StringIO()
    write = out.write
    write(header(skip_first, len(result.catalogue)))
    write('\n')

    write('THE FILE\n========\n')
    write(f'{source}\n')
    other = ''
    if result.surface is not None:
        other = f', {result.other_surfaces} from another surface'
    marked = ''
    if result.owner_tests:
        marked = (f', {result.owner_tests} left out as the owner\'s own '
                  'testing (--include-tests counts them)')
    if result.unattributed:
        marked += (f', {result.unattributed} left out as unattributed')
    write(f'{result.lines_total} line(s): {result.skipped} skipped as test '
          f'rows{marked}, {result.counted} counted, {len(result.malformed)} '
          f'malformed{other}.\n')
    if result.owner_tests:
        write('  The owner\'s own play, listed row by row in OWNER_TESTS and '
              'never removed more often than listed.\n')
    if result.unattributed:
        write('  Rows nobody can attribute: possibly the owner\'s own play, '
              'possibly a player, and the reports carry nothing that could '
              'tell. Counting them could make the first player numbers the '
              'developer\'s; deleting them could throw away the only real '
              'data there is. They are kept, named, and not counted '
              '(UNATTRIBUTED).\n')
    if result.surface == UNKNOWN:
        write(f'--surface {UNKNOWN}: only rows that name no surface are '
              f'counted below.\n')
    elif result.surface is not None:
        write(f'--surface {result.surface}: only rows the {result.surface} '
              f'build sent are counted below.\n')
    if result.skipped < skip_first:
        write(f'The file has fewer lines than --skip-first {skip_first}; '
              f'nothing in it was counted.\n')
    if result.first_hour is not None:
        write(f'Counted rows arrived between {_shown(result.first_hour)}:00 '
              f'and {_shown(result.last_hour)}:59 UTC.\n')
    if result.versions:
        listed, more, more_rows = _top(result.versions)
        versions = ', '.join(f'{_shown(v)} x{n}' for v, n in sorted(listed))
        if more:
            versions += f', and {more} more with {more_rows} row(s)'
        write(f'Build versions: {versions}.\n')
    write('\n')

    write('BY SURFACE\n==========\n')
    write('Every readable row after the test rows, whatever --surface says.\n')
    surface_rows = []
    for label in (*SURFACES, BEFORE_SURFACE):
        c = result.by_surface[label]
        chosen = result.surface is not None and label == (
            BEFORE_SURFACE if result.surface == UNKNOWN else result.surface)
        surface_rows.append((
            label + (' *' if chosen else ''), str(c.opens), str(c.starts),
            str(c.completions), str(c.failed_runs), str(c.rows()),
        ))
    write(_table(('surface', 'opens', 'starts', 'completed', 'failed runs',
                  'rows'), surface_rows, left=(0,)))
    if result.surface is not None:
        write('* the one counted below.\n')
    write('\n')

    write('BY CATALOGUE POSITION\n=====================\n')
    columns = ('pos', 'level', 'starts', 'completed', 'failed runs',
               'completion', 'runs/start', 'opens with it open')
    rows = []
    for position, level_id in enumerate(result.catalogue, start=1):
        counts = result.levels[level_id]
        rows.append((
            str(position), level_id, str(counts.starts),
            str(counts.completions), str(counts.failed_runs),
            _rate(counts.completion_rate()), _ratio(counts.runs_per_start()),
            str(result.opens_with_open(position)),
        ))
    write(_table(columns, rows, left=(1,)))
    write('\n')

    write('OPENED\n======\n')
    write(f'{result.opens()} open(s).\n')
    if result.opened:
        by_edition = collections.Counter()
        by_value = collections.Counter()
        for (edition, open_), n in result.opened.items():
            by_edition[edition] += n
            by_value[open_] += n
        listed, more, _ = _top(by_edition)
        editions = sorted(edition for edition, _ in listed)
        columns = ['levels_open', *(_shown(e) for e in editions)]
        if more:
            # One column for the rest, so a row still adds up to every open
            # at that value and "opens with it open" can be checked by hand.
            columns.append(f'{more} more')
        dist_rows = []
        for value in sorted(by_value):
            cells = [result.opened[(edition, value)] for edition in editions]
            if more:
                cells.append(by_value[value] - sum(cells))
            dist_rows.append((str(value), *map(str, cells)))
        write('levels_open, by edition:\n')
        write(_table(columns, dist_rows))
        if more:
            write(f'The {more} edition(s) with the fewest opens share the '
                  f'last column.\n')
    write('\n')

    write('UNKNOWN LEVEL IDS\n=================\n')
    if not result.unknown_levels:
        write('None: every level row names a level in the catalogue.\n')
    else:
        write(f'{result.unknown_rows()} row(s) name a level the catalogue does '
              f'not have. Not counted above.\n')
        listed, more, more_rows = _top({
            level_id: c.rows()
            for level_id, c in result.unknown_levels.items()
        })
        unknown = []
        for level_id, _ in listed:
            c = result.unknown_levels[level_id]
            unknown.append((_shown(level_id), str(c.starts),
                            str(c.completions), str(c.failed_runs)))
        write(_table(('level', 'starts', 'completed', 'failed runs'), unknown,
                     left=(0,)))
        if more:
            write(f'  and {more} more id(s), with {more_rows} row(s)\n')
    write('\n')

    write('MALFORMED LINES\n===============\n')
    if not result.malformed:
        write('None.\n')
    else:
        reasons = collections.Counter(reason for _, reason in result.malformed)
        write(f'{len(result.malformed)} line(s) skipped as unreadable. Not '
              f'counted anywhere above.\n')
        for reason, n in sorted(reasons.items()):
            write(f'  {n} x {reason}\n')
        quoted = ', '.join(str(number) for number, _ in
                           result.malformed[:LISTED])
        more = len(result.malformed) - LISTED
        write(f'  line(s) {quoted}' + (f' and {more} more' if more > 0 else '')
              + '\n')
    return out.getvalue()


def _table(columns, rows, left=()) -> str:
    widths = [len(c) for c in columns]
    for row in rows:
        widths = [max(w, len(cell)) for w, cell in zip(widths, row)]

    def line(cells):
        return '  '.join(
            cell.ljust(width) if index in left else cell.rjust(width)
            for index, (cell, width) in enumerate(zip(cells, widths))
        ).rstrip() + '\n'

    return line(columns) + ''.join(line(row) for row in rows)


CSV_COLUMNS = (
    'position', 'level', 'starts', 'completions', 'failed_runs',
    'completion_rate', 'runs_per_start', 'opens_with_level_open', 'surface',
)

# What the CSV's `surface` column says when --surface picked none.
ALL_SURFACES = 'all'


def write_csv(result: Tally, handle) -> None:
    """One row per catalogue position. Rates are blank where nothing started.

    The last column is the surface the rows were counted for -- the name
    --surface was given, or `all` -- on every row, so a spreadsheet made from
    one surface says so wherever it is pasted. It is last so that the columns
    before it keep the places they had before it existed.
    """
    writer = csv.writer(handle, lineterminator='\n')
    writer.writerow(CSV_COLUMNS)
    counted = ALL_SURFACES if result.surface is None else result.surface
    for position, level_id in enumerate(result.catalogue, start=1):
        counts = result.levels[level_id]
        rate = counts.completion_rate()
        runs = counts.runs_per_start()
        writer.writerow((
            position, level_id, counts.starts, counts.completions,
            counts.failed_runs,
            '' if rate is None else f'{rate:.4f}',
            '' if runs is None else f'{runs:.4f}',
            result.opens_with_open(position),
            counted,
        ))


def main(argv=None, stdout=None, stderr=None) -> int:
    stdout = stdout or sys.stdout
    stderr = stderr or sys.stderr
    parser = argparse.ArgumentParser(
        description='The drop-off curve from a local copy of events.jsonl, '
                    'by catalogue position.')
    parser.add_argument(
        'path', nargs='?', default=str(DEFAULT_PATH),
        help=f'the pulled file (default: {DEFAULT_PATH.relative_to(ROOT)})')
    parser.add_argument(
        '--skip-first', type=int, default=TEST_ROWS, metavar='N',
        help=f'lines at the top of the file that are test rows, not players '
             f'(default: {TEST_ROWS})')
    parser.add_argument(
        '--surface', choices=(*SURFACES, UNKNOWN),
        help='count only the rows this kind of build sent; '
             f"'{UNKNOWN}' is the rows that name no surface, which is every "
             'row stored before reports carried one. The by-surface summary '
             'still shows them all. --csv is counted the same way, and its '
             f"surface column holds this name, or '{ALL_SURFACES}' without it")
    parser.add_argument(
        '--include-tests', action='store_true',
        help='count the rows OWNER_TESTS marks as the owner\'s own testing. '
             'They are left out by default: they are real rows from a real '
             'install, and the only thing that tells them from a player is '
             'that somebody wrote down what they were doing at the time')
    parser.add_argument(
        '--csv', metavar='PATH',
        help="also write the per-position table as CSV to PATH; '-' writes "
             'only the CSV, to standard output')
    args = parser.parse_args(argv)

    if args.skip_first < 0:
        print('--skip-first cannot be negative', file=stderr)
        return 2

    path = pathlib.Path(args.path)
    try:
        with path.open(encoding='utf-8', errors='replace') as handle:
            result = tally(handle, load_catalogue(), args.skip_first,
                           args.surface, args.include_tests)
    except OSError as error:
        print(f'Cannot read {path}: {error.strerror or error}', file=stderr)
        print('Copy events.jsonl off the endpoint\'s disk first '
              '(server/README.md, "Reading the data").', file=stderr)
        return 2

    if args.csv == '-':
        write_csv(result, stdout)
        return 0

    stdout.write(report(result, args.skip_first, str(path)))
    if args.csv:
        with open(args.csv, 'w', encoding='utf-8', newline='') as handle:
            write_csv(result, handle)
        stdout.write(f'\nCSV written to {args.csv}\n')
    return 0


if __name__ == '__main__':
    sys.exit(main())
