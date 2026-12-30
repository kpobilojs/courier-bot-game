#!/usr/bin/env python3
"""Tests for the drop-off report.

Run from the repository root:

    python3 -m unittest discover -s tool -p test_events_report.py

`unittest` and the standard library only, like `server/test_events.py`, so CI
runs it in the part of the job that installs nothing.

Most tests pass their own catalogue rather than reading the real one, so that
moving a level -- which the owner does (D-055) -- cannot break a test
about counting. The fixture's catalogue deliberately puts `starter-014` after
`starter-030`, because a report that sorted by id would get exactly that wrong.
"""

from __future__ import annotations

import contextlib
import csv
import datetime
import io
import json
import pathlib
import sys
import tempfile
import unittest
from unittest import mock

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))

import check_docs  # noqa: E402
import events_report as report  # noqa: E402
import events  # noqa: E402  on the path because events_report put it there

FIXTURE = pathlib.Path(__file__).resolve().parent / 'fixtures' / 'events_sample.jsonl'

# Out of id order on purpose: position 3 is starter-030, position 4 is
# starter-014.
CATALOGUE = ['starter-001', 'starter-002', 'starter-030', 'starter-014']

NOW = datetime.datetime(2026, 9, 17, 8, 30, tzinfo=datetime.timezone.utc)


def fixture_lines() -> list[str]:
    return FIXTURE.read_text(encoding='utf-8').splitlines(keepends=True)


def stored(event: str, **fields) -> str:
    """The line the endpoint would append for this body.

    Through `events.parse` and `events.line`, which is what `server/main.py`
    appends, so a test built on it cannot use a row the endpoint would refuse.
    """
    fields.setdefault('version', '0.1.0')
    body = json.dumps({'event': event, **fields}).encode()
    return events.line(events.parse(body, now=NOW))


def stored_before_the_value_rules(event: str, **fields) -> str:
    """A line the endpoint appended before it checked values as well as types.

    Until `server/events.py` gained `STRINGS` and `INTEGERS`, a string field
    took any 1 to 64 code points and an integer anything from 0 to 10,000, so
    rows like this can be in the file, and the file is append-only. The shape
    is still held to what it was then -- one of the four events, exactly its
    fields, the right types -- so this cannot build a row that was never
    accepted.
    """
    fields.setdefault('version', '0.1.0')
    shape = {**events.SCHEMA[event], **events.COMMON}
    if set(fields) != set(shape):
        raise ValueError(f'{event} takes {sorted(shape)}, not {sorted(fields)}')
    row = {'event': event}
    for field, kind in shape.items():
        value = fields[field]
        if type(value) is not kind or not (
            1 <= len(value) <= 64 if kind is str else 0 <= value <= 10_000
        ):
            raise ValueError(f'{event}.{field} was never accepted: {value!r}')
        row[field] = value
    row['hour'] = events.stamp(NOW)
    return events.line(row)


def counts_at(result, position: int):
    return result.levels[result.catalogue[position - 1]]


class TheFixtureIsCountedByPosition(unittest.TestCase):
    def setUp(self):
        self.result = report.tally(fixture_lines(), CATALOGUE)

    def test_the_six_test_rows_are_skipped_by_default(self):
        self.assertEqual(report.TEST_ROWS, 6)
        self.assertEqual(self.result.lines_total, 24)
        self.assertEqual(self.result.skipped, 6)
        self.assertEqual(self.result.counted, 14)
        # Every test row is from 2026-09-16; none of them may leak in.
        self.assertEqual(self.result.first_hour, '2026-09-17T08')
        self.assertEqual(self.result.last_hour, '2026-09-17T11')

    def test_starts_completions_and_failed_runs(self):
        first = counts_at(self.result, 1)
        self.assertEqual((first.starts, first.completions, first.failed_runs),
                         (1, 1, 1))
        second = counts_at(self.result, 2)
        self.assertEqual((second.starts, second.completions,
                          second.failed_runs), (2, 2, 0))

    def test_rates(self):
        first = counts_at(self.result, 1)
        self.assertEqual(first.completion_rate(), 1.0)
        # A failed run and then a solve, from one screen opening.
        self.assertEqual(first.runs_per_start(), 2.0)
        third = counts_at(self.result, 3)
        self.assertEqual(third.completion_rate(), 0.0)
        self.assertEqual(third.runs_per_start(), 0.0)

    def test_a_level_nobody_started_has_no_rate_rather_than_zero(self):
        empty = report.LevelCounts()
        self.assertIsNone(empty.completion_rate())
        self.assertIsNone(empty.runs_per_start())

    def test_position_follows_the_catalogue_not_the_id(self):
        self.assertEqual(self.result.catalogue[2], 'starter-030')
        self.assertEqual(counts_at(self.result, 3).starts, 1)
        self.assertEqual(self.result.catalogue[3], 'starter-014')
        self.assertEqual(counts_at(self.result, 4).failed_runs, 1)
        csv_rows = list(csv.DictReader(io.StringIO(self.csv())))
        self.assertEqual([r['level'] for r in csv_rows], CATALOGUE)
        self.assertEqual([r['position'] for r in csv_rows],
                         ['1', '2', '3', '4'])

    def test_opened_rows_are_counted_whatever_levels_open_said(self):
        # The fixture's rows are from before D-080 and carry levels_open, which
        # the report no longer reads.
        self.assertEqual(self.result.opens(), 3)

    def test_an_unknown_level_is_counted_apart_and_not_dropped(self):
        self.assertEqual(set(self.result.unknown_levels), {'daily-001'})
        self.assertEqual(self.result.unknown_levels['daily-001'].starts, 1)
        self.assertEqual(self.result.unknown_rows(), 1)
        self.assertNotIn('daily-001', self.result.levels)

    def test_malformed_lines_are_counted_with_their_numbers(self):
        self.assertEqual(
            [number for number, _ in self.result.malformed], [18, 21, 22, 23])
        reasons = dict(self.result.malformed)
        self.assertEqual(reasons[18], 'not JSON')
        self.assertEqual(reasons[21], 'no event, or not one of the four')
        self.assertIn('surface is none of', reasons[22])
        self.assertEqual(reasons[23], 'blank line')

    def test_skip_first_zero_counts_the_test_rows(self):
        result = report.tally(fixture_lines(), CATALOGUE, skip_first=0)
        self.assertEqual(result.skipped, 0)
        self.assertEqual(result.opens(), 5)
        first = counts_at(result, 1)
        self.assertEqual((first.starts, first.completions, first.failed_runs),
                         (3, 2, 2))
        self.assertEqual(result.first_hour, '2026-09-16T17')

    def csv(self) -> str:
        out = io.StringIO()
        report.write_csv(self.result, out)
        return out.getvalue()


class ItDoesNotCrashOnBadInput(unittest.TestCase):
    def reason(self, line: str) -> str:
        result = report.tally([line], CATALOGUE, skip_first=0)
        self.assertEqual(result.counted, 0, line)
        self.assertEqual(len(result.malformed), 1, line)
        return result.malformed[0][1]

    def test_shapes_that_are_not_rows(self):
        for line in (
            '', '   \n', 'null', '[1, 2]', '"opened"', '{}',
            '{"event": 7}',
            '{"event": "level_started"}',
            '{"event": "level_started", "level": ""}',
            '{"event": "level_started", "level": 12}',
            '{"event": "run_failed", "level": null}',
            '{"event": "opened", "surface": "chrome"}',
            '{"event": "opened", "surface": 7}',
            '{"event": "__proto__", "level": "starter-001"}',
            # What `errors='replace'` makes of bytes that are not UTF-8.
            '\N{REPLACEMENT CHARACTER}' * 2,
            # Deep enough to raise RecursionError rather than ValueError.
            '[' * 100_000,
        ):
            with self.subTest(line=line):
                self.assertTrue(self.reason(line))

    def test_a_row_missing_what_the_report_does_not_read_still_counts(self):
        # A property added to an event later must not make every older row
        # malformed, so only the field each event is read by is required.
        result = report.tally(
            ['{"event": "level_completed", "level": "starter-002"}\n',
             '{"event": "opened"}\n'],
            CATALOGUE, skip_first=0)
        self.assertEqual(result.malformed, [])
        self.assertEqual(counts_at(result, 2).completions, 1)
        self.assertEqual(result.opens(), 1)
        self.assertEqual(dict(result.versions), {'(none)': 2})

    def test_an_opened_row_with_keys_the_schema_no_longer_has_counts(self):
        # Every `opened` row stored before 2026-12-18 carries a field the
        # schema has since dropped (D-079), every one stored before D-080
        # carries `levels_open`, and the file is append-only. A key the
        # endpoint would refuse today must not make such a row malformed, or
        # every historical open would leave the count.
        retired = ('retired_field', 'levels_open')
        bodies = [
            {'event': 'opened', 'retired_field': 'a', 'levels_open': 25,
             'version': '0.1.3', 'surface': 'web'},
            {'event': 'opened', 'retired_field': 'b', 'levels_open': 13,
             'version': '0.1.3'},
            {'event': 'opened', 'levels_open': 50, 'version': '0.1.3',
             'surface': 'itch'},
        ]
        lines = []
        for sent_body in bodies:
            # The retired keys are the only thing today's endpoint objects to.
            with self.assertRaises(events.Rejected):
                events.parse(json.dumps(sent_body).encode(), now=NOW)
            without = {k: v for k, v in sent_body.items() if k not in retired}
            events.parse(json.dumps(without).encode(), now=NOW)
            lines.append(json.dumps({**sent_body, 'hour': '2026-12-01T10'},
                                    separators=(',', ':')) + '\n')
        result = report.tally(lines, CATALOGUE, skip_first=0)
        self.assertEqual(result.malformed, [])
        self.assertEqual(result.opens(), 3)

    def test_a_file_shorter_than_skip_first(self):
        result = report.tally(fixture_lines()[:4], CATALOGUE)
        self.assertEqual((result.skipped, result.counted), (4, 0))
        text = report.report(result, 6, 'short.jsonl')
        self.assertIn('fewer lines than --skip-first 6', text)

    def test_every_row_the_endpoint_accepts_is_readable(self):
        # The endpoint's own schema is the one the report judges by, so a row
        # it could have written is never reported as malformed.
        valid = {
            'opened': {},
            'level_started': {'level': 'starter-001'},
            'level_completed': {'level': 'starter-001', 'commands': 5,
                                'par': 5},
            'run_failed': {'level': 'starter-001', 'outcome': 'blocked'},
        }
        self.assertEqual(set(valid), set(events.SCHEMA))
        self.assertEqual(set(report.READ_BY), set(events.SCHEMA))
        lines = [stored(name, **props) for name, props in valid.items()]
        result = report.tally(lines, CATALOGUE, skip_first=0)
        self.assertEqual(result.malformed, [])
        self.assertEqual(result.counted, 4)


class WhatARowSaysIsPrintedSafely(unittest.TestCase):
    """Until its value rules, the endpoint took any short string in `level`
    and `version` from anyone, and the file is append-only: a bad row stored
    then is in every later report. So the report must print such a row, not
    be stopped or steered by it."""

    # A lone surrogate, which UTF-8 cannot encode; and a clear-screen escape
    # with a newline, which would otherwise start a line of the report's own.
    HOSTILE = ('\ud800', '\x1b[2J\nMALFORMED LINES\nNone.', '\x1b]0;t\x07\x7f')

    def lines(self) -> list[str]:
        lines = []
        for value in self.HOSTILE:
            lines.append(stored_before_the_value_rules(
                'level_started', level=value, version=value))
            # In the shape `opened` had then, with the count of open levels
            # it lost in D-080: the endpoint's current schema cannot build it.
            lines.append(events.line({
                'event': 'opened', 'levels_open': 25, 'version': value,
                'hour': events.stamp(NOW),
            }))
        return lines

    def assert_printable(self, text: str) -> None:
        text.encode('utf-8')  # raises on a surrogate
        unsafe = sorted({hex(ord(c)) for c in text
                         if (ord(c) < 0x20 and c != '\n') or ord(c) == 0x7f})
        self.assertEqual(unsafe, [])

    def test_the_endpoint_stored_these_once_and_refuses_them_now(self):
        for line in self.lines():
            with self.subTest(line=line):
                self.assertTrue(json.loads(line))
        for value in self.HOSTILE:
            with self.subTest(value=value):
                with self.assertRaises(events.Rejected):
                    stored('level_started', level=value)
                with self.assertRaises(events.Rejected):
                    stored('opened', version=value)

    def test_the_report_escapes_them_and_counts_them(self):
        result = report.tally(self.lines(), CATALOGUE, skip_first=0)
        self.assertEqual(len(result.unknown_levels), len(self.HOSTILE))
        self.assertEqual(result.opens(), len(self.HOSTILE))
        text = report.report(result, 0, 'hostile.jsonl')
        self.assert_printable(text)
        self.assertIn(r'\ud800', text)
        self.assertIn(r'\x1b[2J\nMALFORMED LINES\nNone.', text)
        # The only real MALFORMED LINES heading is the report's own.
        self.assertEqual(text.count('MALFORMED LINES\n'), 1)

    def test_the_command_line_finishes_and_writes_the_csv(self):
        with tempfile.TemporaryDirectory() as directory:
            source = pathlib.Path(directory) / 'events.jsonl'
            source.write_text(''.join(self.lines()), encoding='utf-8')
            target = pathlib.Path(directory) / 'levels.csv'
            # A strict UTF-8 stream, as a terminal is; StringIO would accept
            # the surrogate and hide the crash.
            raw = io.BytesIO()
            out = io.TextIOWrapper(raw, encoding='utf-8', write_through=True)
            code = report.main(
                [str(source), '--skip-first', '0', '--csv', str(target)],
                stdout=out, stderr=io.StringIO())
            self.assertEqual(code, 0)
            self.assert_printable(raw.getvalue().decode('utf-8'))
            self.assertTrue(target.read_text(encoding='utf-8'))

    def test_open_ended_values_are_listed_up_to_a_limit(self):
        # The rows from before the value rules are still in the file.
        old = stored_before_the_value_rules
        extra = 5
        lines = []
        for index in range(report.LISTED + extra):
            lines.append(old('level_started', level=f'junk-{index:03}',
                             version=f'v{index:03}'))
        # One id clearly ahead, so it must be one of the ones kept.
        lines.append(old('level_started', level='junk-014'))
        text = report.report(report.tally(lines, CATALOGUE, skip_first=0), 0,
                             'many.jsonl')

        unknown = text.split('UNKNOWN LEVEL IDS')[1].split('MALFORMED')[0]
        self.assertEqual(unknown.count('junk-'), report.LISTED)
        self.assertIn('junk-014', unknown)
        self.assertIn(f'and {extra} more id(s), with {extra} row(s)', unknown)

        # The versions are the fifteen junk ones plus the default '0.1.0',
        # which wins the tie at one row each by sorting first, so one more junk
        # version is left out.
        self.assertIn(f'and {extra + 1} more with {extra + 1} row(s)', text)


def surface_lines() -> list[str]:
    """Rows from before reports carried a surface, then from both builds.

    Built through the endpoint (`stored`), so each is a row it would write.
    """
    return [
        # Before surface: the web build as it reported until now.
        stored('opened'),
        stored('level_started', level='starter-001'),
        # The website.
        stored('opened', surface='web'),
        stored('level_started', level='starter-001', surface='web'),
        stored('level_completed', level='starter-001', commands=5, par=5,
               surface='web'),
        stored('level_started', level='daily-001', surface='web'),
        # The itch.io build.
        stored('opened', surface='itch'),
        stored('level_started', level='starter-002', surface='itch'),
        stored('run_failed', level='starter-002', outcome='blocked',
               surface='itch'),
        stored('level_completed', level='starter-002', commands=6, par=6,
               surface='itch'),
    ]


def retired_lines() -> list[str]:
    """Rows as the endpoint stored them while it still accepted `extension`.

    Written out by hand: today's endpoint refuses the name (D-081), so
    `stored` cannot make them, and the file they are in is append-only.
    """
    return [
        '{"event":"opened","levels_open":25,"version":"0.1.3",'
        '"surface":"extension","hour":"2026-10-01T09"}\n',
        '{"event":"level_started","level":"starter-002","version":"0.1.3",'
        '"surface":"extension","hour":"2026-10-01T09"}\n',
        '{"event":"run_failed","level":"starter-002","outcome":"blocked",'
        '"version":"0.1.3","surface":"extension","hour":"2026-10-01T09"}\n',
        '{"event":"level_completed","level":"starter-002","commands":6,'
        '"par":6,"version":"0.1.3","surface":"extension",'
        '"hour":"2026-10-01T10"}\n',
    ]


class RowsAreSplitBySurface(unittest.TestCase):
    def split(self, result) -> dict[str, tuple[int, int, int, int]]:
        return {
            label: (c.opens, c.starts, c.completions, c.failed_runs)
            for label, c in result.by_surface.items()
        }

    def test_the_surfaces_are_the_ones_the_endpoint_accepts(self):
        self.assertEqual(set(report.SURFACES), events.STRINGS['surface'])
        self.assertNotIn(report.UNKNOWN, report.STORED_SURFACES)

    def test_rows_from_a_retired_surface_are_still_read(self):
        self.assertEqual(report.RETIRED_SURFACES, ('extension',))
        self.assertFalse(
            set(report.RETIRED_SURFACES) & events.STRINGS['surface'])
        # The endpoint would refuse the same reports today.
        for line in retired_lines():
            sent_body = json.loads(line)
            del sent_body['hour']
            sent_body.pop('levels_open', None)
            with self.assertRaises(events.Rejected):
                events.parse(json.dumps(sent_body).encode(), now=NOW)

        lines = surface_lines() + retired_lines()
        result = report.tally(lines, CATALOGUE, skip_first=0)
        self.assertEqual(result.malformed, [])
        self.assertEqual(result.counted, 14)
        self.assertEqual(self.split(result)['extension'], (1, 1, 1, 1))
        # They are in the curve with every other row.
        self.assertEqual(counts_at(result, 2).rows(), 6)
        self.assertEqual(result.opens(), 4)

        # And can be counted alone.
        alone = report.tally(lines, CATALOGUE, skip_first=0,
                             surface='extension')
        self.assertEqual((alone.counted, alone.other_surfaces), (4, 10))
        self.assertEqual(alone.opens(), 1)
        self.assertEqual(counts_at(alone, 2).rows(), 3)

    def test_a_retired_surface_is_listed_only_when_it_has_rows(self):
        def split(lines, surface=None):
            text = report.report(
                report.tally(lines, CATALOGUE, skip_first=0, surface=surface),
                0, 'surfaces.jsonl')
            return text.split('BY SURFACE\n')[1].split('BY CATALOGUE')[0]

        self.assertNotIn('extension', split(surface_lines()))
        self.assertRegex(split(surface_lines() + retired_lines()),
                         r'\nextension +1 +1 +1 +1 +4\n')
        self.assertRegex(split(surface_lines(), 'extension'),
                         r'\nextension \* +0 +0 +0 +0 +0\n')

    def test_every_surface_is_counted_and_rows_without_one_apart(self):
        result = report.tally(surface_lines(), CATALOGUE, skip_first=0)
        self.assertEqual(result.malformed, [])
        self.assertEqual(result.counted, 10)
        self.assertEqual(result.other_surfaces, 0)
        self.assertEqual(self.split(result), {
            'web': (1, 2, 1, 0),
            'android': (0, 0, 0, 0),
            'itch': (1, 1, 1, 1),
            'extension': (0, 0, 0, 0),
            report.BEFORE_SURFACE: (1, 1, 0, 0),
        })
        self.assertEqual(report.BEFORE_SURFACE, 'unknown (before surface)')
        # With no --surface, every surface is in the curve.
        self.assertEqual(counts_at(result, 1).starts, 2)
        self.assertEqual(counts_at(result, 2).rows(), 3)
        self.assertEqual(result.opens(), 3)

    def test_one_surface_alone(self):
        web = report.tally(surface_lines(), CATALOGUE, skip_first=0,
                           surface='web')
        self.assertEqual((web.counted, web.other_surfaces), (4, 6))
        self.assertEqual(counts_at(web, 1).starts, 1)
        self.assertEqual(counts_at(web, 1).completions, 1)
        self.assertEqual(counts_at(web, 2).rows(), 0)
        self.assertEqual(web.opens(), 1)
        self.assertEqual(set(web.unknown_levels), {'daily-001'})

        itch = report.tally(surface_lines(), CATALOGUE, skip_first=0,
                            surface='itch')
        self.assertEqual((itch.counted, itch.other_surfaces), (4, 6))
        self.assertEqual(counts_at(itch, 1).rows(), 0)
        second = counts_at(itch, 2)
        self.assertEqual((second.starts, second.completions,
                          second.failed_runs), (1, 1, 1))
        self.assertEqual(itch.opens(), 1)
        self.assertEqual(itch.unknown_levels, {})

        android = report.tally(surface_lines(), CATALOGUE, skip_first=0,
                               surface='android')
        self.assertEqual((android.counted, android.other_surfaces), (0, 10))

        # Whatever is chosen, the split is the whole file's.
        for result in (web, itch, android):
            self.assertEqual(
                self.split(result),
                self.split(report.tally(surface_lines(), CATALOGUE,
                                        skip_first=0)),
            )

    def test_unknown_counts_the_rows_that_name_no_surface(self):
        result = report.tally(surface_lines(), CATALOGUE, skip_first=0,
                              surface=report.UNKNOWN)
        self.assertEqual((result.counted, result.other_surfaces), (2, 8))
        self.assertEqual(counts_at(result, 1).starts, 1)
        self.assertEqual(result.opens(), 1)

    def test_every_row_in_the_fixture_is_from_before_surface(self):
        result = report.tally(fixture_lines(), CATALOGUE)
        self.assertEqual(result.by_surface[report.BEFORE_SURFACE].rows(),
                         result.counted)
        for surface in report.STORED_SURFACES:
            self.assertEqual(result.by_surface[surface].rows(), 0)

    def test_the_test_rows_are_not_in_the_split(self):
        result = report.tally(surface_lines(), CATALOGUE, skip_first=2)
        self.assertEqual(result.by_surface[report.BEFORE_SURFACE].rows(), 0)
        self.assertEqual(result.counted, 8)

    def test_a_surface_the_endpoint_never_stored_is_malformed(self):
        for value in ('chrome', 'Web', '', None, 7, True, ['web'], {}):
            line = json.dumps({
                'event': 'level_started', 'level': 'starter-001',
                'version': '0.1.0', 'surface': value,
                'hour': '2026-09-17T08',
            })
            with self.subTest(value=value):
                with self.assertRaises(events.Rejected):
                    events.parse(line.encode(), now=NOW)
                result = report.tally([line], CATALOGUE, skip_first=0)
                self.assertEqual(result.counted, 0)
                self.assertEqual(
                    [reason for _, reason in result.malformed],
                    ['level_started: surface is none of web, android, itch, '
                     'extension'],
                )
                self.assertEqual(
                    sum(c.rows() for c in result.by_surface.values()), 0)

    def test_an_unknown_surface_name_is_refused(self):
        with self.assertRaises(ValueError):
            report.tally([], CATALOGUE, surface='chrome')

    def test_the_report_prints_the_split_and_the_choice(self):
        text = report.report(
            report.tally(surface_lines(), CATALOGUE, skip_first=0), 0,
            'surfaces.jsonl')
        split = text.split('BY SURFACE\n')[1].split('BY CATALOGUE')[0]
        rows = {line.split('  ')[0].strip(): line.split()[-5:]
                for line in split.splitlines()[2:] if line.strip()}
        self.assertEqual(rows['web'], ['1', '2', '1', '0', '4'])
        self.assertEqual(rows['itch'], ['1', '1', '1', '1', '4'])
        self.assertEqual(rows['android'], ['0', '0', '0', '0', '0'])
        self.assertEqual(rows['unknown (before surface)'],
                         ['1', '1', '0', '0', '2'])
        self.assertNotIn('*', split)
        self.assertIn('10 line(s): 0 skipped as test rows, 10 counted, 0 '
                      'malformed.\n', text)

        chosen = report.report(
            report.tally(surface_lines(), CATALOGUE, skip_first=0,
                         surface='itch'), 0, 'surfaces.jsonl')
        self.assertIn('4 counted, 0 malformed, 6 from another surface.\n',
                      chosen)
        self.assertIn('--surface itch: only rows the itch build '
                      'sent are counted below.', chosen)
        self.assertIn('itch *', chosen)

        unknown = report.report(
            report.tally(surface_lines(), CATALOGUE, skip_first=0,
                         surface=report.UNKNOWN), 0, 'surfaces.jsonl')
        self.assertIn('unknown (before surface) *', unknown)
        self.assertIn('--surface unknown: only rows that name no surface',
                      unknown)


class TheReportSaysWhatTheNumbersCannotMean(unittest.TestCase):
    def test_the_header_names_each_limit(self):
        text = report.report(report.tally(fixture_lines(), CATALOGUE), 6,
                             str(FIXTURE))
        head = text.split('THE FILE')[0]
        for phrase in ('cannot be linked', 'Replays count',
                       'Every level is open from the first launch',
                       'partly the calendar', 'Counts are a floor',
                       'The first 6 line(s) were skipped',
                       'Surfaces are added together unless --surface',
                       'unknown (before surface)'):
            with self.subTest(phrase=phrase):
                self.assertIn(phrase, head)

    def test_the_sections_are_all_there(self):
        text = report.report(report.tally(fixture_lines(), CATALOGUE), 6,
                             str(FIXTURE))
        for section in ('BY SURFACE', 'BY CATALOGUE POSITION', 'OPENED',
                        'UNKNOWN LEVEL IDS', 'MALFORMED LINES'):
            self.assertIn(section, text)
        self.assertIn('daily-001', text)
        self.assertIn('line(s) 18, 21, 22, 23', text)


class TheRealCatalogue(unittest.TestCase):
    def test_it_is_read_the_way_check_docs_reads_it(self):
        ids = report.load_catalogue()
        paths = check_docs.catalogue_paths()
        self.assertEqual(len(ids), len(paths))
        # The game refuses a catalogue with a repeated id, and so must this:
        # two positions sharing an id would split one level's rows.
        self.assertEqual(len(set(ids)), len(ids))
        for level_id in ids:
            self.assertIsInstance(level_id, str)
            self.assertTrue(level_id)


class TheCommandLine(unittest.TestCase):
    def run_main(self, *argv):
        out, err = io.StringIO(), io.StringIO()
        code = report.main(list(argv), stdout=out, stderr=err)
        return code, out.getvalue(), err.getvalue()

    def test_the_fixture_against_the_real_catalogue(self):
        code, out, _ = self.run_main(str(FIXTURE))
        self.assertEqual(code, 0)
        position = report.load_catalogue().index('starter-014') + 1
        row = next(line for line in out.splitlines()
                   if line.split()[:2] == [str(position), 'starter-014'])
        self.assertEqual(row.split()[2:5], ['1', '0', '1'])

    def test_csv_to_standard_output_is_only_csv(self):
        code, out, _ = self.run_main(str(FIXTURE), '--csv', '-')
        self.assertEqual(code, 0)
        rows = list(csv.reader(io.StringIO(out)))
        self.assertEqual(tuple(rows[0]), report.CSV_COLUMNS)
        self.assertEqual(len(rows) - 1, len(report.load_catalogue()))
        first = dict(zip(rows[0], rows[1]))
        self.assertEqual(first['completion_rate'], '1.0000')
        self.assertEqual(first['runs_per_start'], '2.0000')

    def test_csv_to_a_file_alongside_the_report(self):
        with tempfile.TemporaryDirectory() as directory:
            target = pathlib.Path(directory) / 'levels.csv'
            code, out, _ = self.run_main(str(FIXTURE), '--csv', str(target))
            self.assertEqual(code, 0)
            self.assertIn('BY CATALOGUE POSITION', out)
            with target.open(encoding='utf-8') as handle:
                rows = list(csv.DictReader(handle))
        never_started = [r for r in rows if r['starts'] == '0']
        self.assertTrue(never_started)
        self.assertEqual(never_started[0]['completion_rate'], '')

    def test_surface_on_the_command_line(self):
        with tempfile.TemporaryDirectory() as directory:
            source = pathlib.Path(directory) / 'events.jsonl'
            source.write_text(''.join(surface_lines()), encoding='utf-8')
            code, out, _ = self.run_main(str(source), '--skip-first', '0',
                                         '--surface', 'itch')
            self.assertEqual(code, 0)
            self.assertIn('6 from another surface', out)

            code, out, _ = self.run_main(str(source), '--skip-first', '0',
                                         '--surface', 'itch', '--csv',
                                         '-')
            self.assertEqual(code, 0)
            by_level = {row['level']: row
                        for row in csv.DictReader(io.StringIO(out))}
            self.assertEqual(by_level['starter-001']['starts'], '0')
            self.assertEqual(by_level['starter-002']['starts'], '1')
            self.assertEqual(by_level['starter-002']['failed_runs'], '1')
            # A spreadsheet made from one surface says which, on every row.
            self.assertEqual({row['surface'] for row in by_level.values()},
                             {'itch'})

            code, out, _ = self.run_main(str(source), '--skip-first', '0',
                                         '--surface', 'unknown')
            self.assertEqual(code, 0)
            self.assertIn('8 from another surface', out)

            code, out, _ = self.run_main(str(source), '--skip-first', '0',
                                         '--surface', 'unknown', '--csv', '-')
            self.assertEqual(code, 0)
            rows = list(csv.DictReader(io.StringIO(out)))
            self.assertEqual({row['surface'] for row in rows}, {'unknown'})

            code, out, _ = self.run_main(str(source), '--skip-first', '0',
                                         '--csv', '-')
            self.assertEqual(code, 0)
            rows = list(csv.DictReader(io.StringIO(out)))
            self.assertEqual({row['surface'] for row in rows}, {'all'})
            by_level = {row['level']: row for row in rows}
            self.assertEqual(by_level['starter-001']['starts'], '2')

    def test_the_csv_columns_and_their_places(self):
        # A spreadsheet built on the CSV reads its columns by position, so
        # their order is pinned. `surface` was added last; the column of opens
        # with each level open went with the daily calendar (D-080).
        self.assertEqual(report.CSV_COLUMNS[-1], 'surface')
        self.assertEqual(report.CSV_COLUMNS[:-1], (
            'position', 'level', 'starts', 'completions', 'failed_runs',
            'completion_rate', 'runs_per_start',
        ))

    def test_a_surface_that_is_not_one_is_a_usage_error(self):
        err = io.StringIO()
        with contextlib.redirect_stderr(err), \
                self.assertRaises(SystemExit) as stopped:
            self.run_main(str(FIXTURE), '--surface', 'chrome')
        self.assertEqual(stopped.exception.code, 2)
        self.assertIn('--surface', err.getvalue())

    def test_a_missing_file_is_an_error_not_a_traceback(self):
        with tempfile.TemporaryDirectory() as directory:
            code, _, err = self.run_main(str(pathlib.Path(directory) / 'no'))
        self.assertEqual(code, 2)
        self.assertIn('Cannot read', err)

    def test_a_negative_skip_is_refused(self):
        code, _, err = self.run_main(str(FIXTURE), '--skip-first', '-1')
        self.assertEqual(code, 2)
        self.assertIn('negative', err)

    # Synthetic rows in the shape the receiver stores. The real lists are rows
    # from a private data file, so the public module ships them empty and these
    # tests patch in their own.
    OWNER_ROW = ('{"event":"level_started","level":"starter-001",'
                 '"version":"0.1.3","surface":"web","hour":"2026-01-01T12"}')
    OWNER_ROWS = {
        OWNER_ROW: 1,
        '{"event":"level_completed","level":"starter-001","commands":5,'
        '"par":5,"version":"0.1.3","surface":"web","hour":"2026-01-01T12"}': 1,
    }
    UNATTRIBUTED_ROW = ('{"event":"level_started","level":"starter-004",'
                        '"version":"0.1.3","surface":"itch",'
                        '"hour":"2026-01-02T18"}')

    def owner_rows(self):
        return mock.patch.dict(report.OWNER_TESTS, self.OWNER_ROWS, clear=True)

    def unattributed_rows(self):
        return mock.patch.dict(report.UNATTRIBUTED,
                               {self.UNATTRIBUTED_ROW: 1}, clear=True)

    def test_the_public_lists_hold_no_real_rows(self):
        """They are rows from the real data file, which is not published."""
        self.assertEqual(report.OWNER_TESTS, {})
        self.assertEqual(report.UNATTRIBUTED, {})

    def test_a_row_the_owner_sent_is_left_out_but_a_second_one_is_not(self):
        """OWNER_TESTS drops what it names, and only as often as it says.

        The guard matters because a real player can play in the same hour as
        the owner's own check: one more identical row must be counted, not
        deleted as his.
        """
        with self.owner_rows():
            row = self.OWNER_ROW
            counted = report.tally([row], report.load_catalogue(),
                                   skip_first=0)
            self.assertEqual(counted.owner_tests, 1)
            self.assertEqual(counted.counted, 0)

            again = report.tally([row, row], report.load_catalogue(),
                                 skip_first=0)
            self.assertEqual(again.owner_tests, 1, 'only the counted one goes')
            self.assertEqual(again.counted, 1, 'the second is somebody else')

    def test_include_tests_counts_the_owner_rows(self):
        with self.owner_rows():
            rows = list(report.OWNER_TESTS)
            kept = report.tally(rows, report.load_catalogue(), skip_first=0,
                                include_tests=True)
        self.assertEqual(kept.owner_tests, 0)
        self.assertEqual(kept.counted, len(rows))

    def test_every_listed_row_is_one_the_endpoint_would_have_stored(self):
        """A typo in either list would silently stop matching anything."""
        for row in [*self.OWNER_ROWS, self.UNATTRIBUTED_ROW,
                    *report.OWNER_TESTS, *report.UNATTRIBUTED]:
            with self.subTest(row=row[:60]):
                self.assertNotIsInstance(report._read(row), str)

    def test_an_unattributed_row_is_kept_out_but_not_claimed(self):
        """UNATTRIBUTED is a third answer: not the owner's, not a player's."""
        with self.unattributed_rows():
            row = self.UNATTRIBUTED_ROW
            result = report.tally([row], report.load_catalogue(),
                                  skip_first=0)
            self.assertEqual(result.unattributed, 1)
            self.assertEqual(result.owner_tests, 0, 'it is not claimed as his')
            self.assertEqual(result.counted, 0, 'and not counted as a player')

            again = report.tally([row, row], report.load_catalogue(),
                                 skip_first=0)
            self.assertEqual(again.unattributed, 1)
            self.assertEqual(again.counted, 1, 'a second one is somebody else')

    def test_the_report_names_what_it_did_not_count(self):
        with self.owner_rows(), self.unattributed_rows():
            rows = [*report.OWNER_TESTS, *report.UNATTRIBUTED]
            text = report.report(
                report.tally(rows, report.load_catalogue(), skip_first=0), 0,
                'both.jsonl')
        self.assertIn("left out as the owner's own testing", text)
        self.assertIn('left out as unattributed', text)
        self.assertIn('Rows nobody can attribute', text)

    def test_the_default_path_is_ignored_by_git(self):
        ignored = (report.ROOT / '.gitignore').read_text(encoding='utf-8')
        directory = report.DEFAULT_PATH.parent.relative_to(report.ROOT)
        self.assertIn(f'/{directory}/', ignored.splitlines())


if __name__ == '__main__':
    unittest.main()
