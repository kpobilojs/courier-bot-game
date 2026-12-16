#!/usr/bin/env python3
"""Tests for what the endpoint accepts.

Run from the repository root:  python3 -m unittest discover -s server

Deliberately `unittest` and deliberately over `events.py` alone, so the whole
suite runs with **no dependencies installed** -- the same reason
`tool/test_handoff.py` is written this way. FastAPI is needed to serve the
thing, not to decide whether a body is legitimate, and CI should not have to
install a web framework to check the part that can be wrong. The HTTP layer
has its own tests in `test_main.py`, which skip themselves without FastAPI.
"""

from __future__ import annotations

import asyncio
import datetime
import json
import pathlib
import re
import sys
import unittest
from unittest import mock

sys.path.insert(0, str(pathlib.Path(__file__).parent))

import events  # noqa: E402

ROOT = pathlib.Path(__file__).resolve().parent.parent
NOW = datetime.datetime(2026, 9, 8, 19, 45, 30, tzinfo=datetime.UTC)


def body(payload: dict) -> bytes:
    return json.dumps(payload).encode()


def sent(payload: dict) -> bytes:
    """The body exactly as the game posts it.

    `HttpAnalytics.send` is `jsonEncode({...event.toJson(), 'version': ...,
    'surface': ...})`: compact, `event` first, and `version` then `surface`
    last. A build from before `surface` ends at `version`, and the bodies
    below are those, unless a test adds one.
    """
    return json.dumps(payload, separators=(',', ':')).encode()


VALID = {
    'opened': {'edition': 'full', 'levels_open': 25, 'version': '0.1.0'},
    'level_started': {'level': 'starter-001', 'version': '0.1.0'},
    'level_completed': {
        'level': 'starter-001', 'commands': 5, 'par': 5, 'version': '0.1.0',
    },
    'run_failed': {
        'level': 'starter-001', 'outcome': 'blocked', 'version': '0.1.0',
    },
}

# What the endpoint wrote for these bodies before its rules were tightened,
# produced by the `server/` that was deployed on 2026-09-16 and pasted here.
# Tightening what is refused must not change a single byte of what is kept:
# the rows already on the disk were written this way, and anything that reads
# the file reads old and new rows alike.
STORED_BEFORE = [
    (
        {'event': 'opened', 'edition': 'full', 'levels_open': 25,
         'version': '0.1.0'},
        '{"event":"opened","edition":"full","levels_open":25,'
        '"version":"0.1.0","hour":"2026-09-08T19"}\n',
    ),
    (
        {'event': 'opened', 'edition': 'demo', 'levels_open': 13,
         'version': '0.1.0'},
        '{"event":"opened","edition":"demo","levels_open":13,'
        '"version":"0.1.0","hour":"2026-09-08T19"}\n',
    ),
    (
        {'event': 'level_started', 'level': 'starter-001', 'version': '0.1.0'},
        '{"event":"level_started","level":"starter-001","version":"0.1.0",'
        '"hour":"2026-09-08T19"}\n',
    ),
    (
        {'event': 'level_completed', 'level': 'starter-001', 'commands': 5,
         'par': 5, 'version': '0.1.0'},
        '{"event":"level_completed","level":"starter-001","commands":5,'
        '"par":5,"version":"0.1.0","hour":"2026-09-08T19"}\n',
    ),
    (
        {'event': 'level_completed', 'level': 'starter-014', 'commands': 13,
         'par': 13, 'version': '0.1.0'},
        '{"event":"level_completed","level":"starter-014","commands":13,'
        '"par":13,"version":"0.1.0","hour":"2026-09-08T19"}\n',
    ),
] + [
    (
        {'event': 'run_failed', 'level': 'starter-050', 'outcome': outcome,
         'version': '0.1.0'},
        '{"event":"run_failed","level":"starter-050","outcome":"'
        + outcome + '","version":"0.1.0","hour":"2026-09-08T19"}\n',
    )
    for outcome in ('blocked', 'invalidAction', 'objectiveNotMet',
                    'carriedInLoop')
]


SURFACES = ('web', 'extension', 'android', 'itch')


def with_surface(line: str, surface: str) -> str:
    """`line` as it is stored when the same body also carries `surface`.

    Spelled out by hand rather than computed through `events.line`, so a
    change to where the key lands in a row fails a test instead of moving
    silently: it goes after `version` and before `hour`.
    """
    head, hour = line.split(',"hour":')
    return f'{head},"surface":"{surface}","hour":{hour}'


class TheFourEventsAreAccepted(unittest.TestCase):
    def test_each_one_round_trips(self):
        for name, payload in VALID.items():
            with self.subTest(name):
                row = events.parse(body({'event': name, **payload}), now=NOW)
                self.assertEqual(row['event'], name)
                for field, value in payload.items():
                    self.assertEqual(row[field], value)

    def test_the_hour_is_recorded_and_the_minute_is_not(self):
        row = events.parse(body({'event': 'level_started', **VALID['level_started']}), now=NOW)
        self.assertEqual(row['hour'], '2026-09-08T19')
        # The privacy page promises no event can be joined into a person's
        # history. A minute or a second would make two events obviously the
        # same player; an hour does not.
        self.assertNotIn('45', row['hour'])


class WhatTheGameSendsIsStoredAsBefore(unittest.TestCase):
    def test_every_event_the_game_sends_stores_the_same_line(self):
        for payload, before in STORED_BEFORE:
            with self.subTest(payload):
                row = events.parse(sent(payload), now=NOW)
                self.assertEqual(events.line(row), before)

    def test_the_line_is_what_main_py_used_to_write(self):
        # `append` used to spell this out itself; it now calls `events.line`.
        for payload, _ in STORED_BEFORE:
            with self.subTest(payload):
                row = events.parse(sent(payload), now=NOW)
                self.assertEqual(
                    events.line(row),
                    json.dumps(row, separators=(',', ':')) + '\n',
                )

    def test_a_body_without_a_surface_is_stored_as_it_always_was(self):
        # Every build live before `surface` existed sends none, and an
        # installed extension keeps sending none until it updates. Its rows
        # must be the rows the disk already holds, byte for byte.
        for payload, before in STORED_BEFORE:
            with self.subTest(payload):
                self.assertNotIn('surface', payload)
                row = events.parse(sent(payload), now=NOW)
                self.assertNotIn('surface', row)
                self.assertEqual(events.line(row), before)

    def test_a_surface_is_stored_after_version_and_before_hour(self):
        self.assertEqual(
            with_surface(STORED_BEFORE[0][1], 'web'),
            '{"event":"opened","edition":"full","levels_open":25,'
            '"version":"0.1.0","surface":"web","hour":"2026-09-08T19"}\n',
        )
        for surface in SURFACES:
            for payload, before in STORED_BEFORE:
                with self.subTest(surface=surface, payload=payload):
                    # As `HttpAnalytics.send` builds it: `surface` last.
                    row = events.parse(
                        sent({**payload, 'surface': surface}), now=NOW,
                    )
                    self.assertEqual(
                        events.line(row), with_surface(before, surface),
                    )

    def test_where_the_body_puts_surface_does_not_move_it_in_the_row(self):
        payload, before = STORED_BEFORE[3]
        reordered = {'surface': 'extension', **payload}
        self.assertEqual(next(iter(reordered)), 'surface')
        row = events.parse(sent(reordered), now=NOW)
        self.assertEqual(events.line(row), with_surface(before, 'extension'))

    def test_the_sizes_the_live_check_saw(self):
        # The end-to-end check after the first deploy: opening the site took `/healthz`
        # from 287 to 381 bytes, and finishing the first level took it to 582.
        opened, _, started, completed = (
            len(before.encode()) for _, before in STORED_BEFORE[:4]
        )
        self.assertEqual(opened, 381 - 287)
        self.assertEqual(started + completed, 582 - 381)


class EverythingElseIsRejected(unittest.TestCase):
    def reject(self, payload_bytes: bytes) -> None:
        with self.assertRaises(events.Rejected):
            events.parse(payload_bytes, now=NOW)

    def test_unknown_event_name(self):
        self.reject(body({'event': 'purchased', 'version': '0.1.0'}))

    def test_missing_field(self):
        self.reject(body({'event': 'level_started', 'version': '0.1.0'}))

    def test_extra_field(self):
        self.reject(body({
            'event': 'level_started', 'level': 'starter-001',
            'version': '0.1.0', 'ip': '203.0.113.9',
        }))

    def test_extra_field_beside_a_valid_surface(self):
        # `surface` being allowed does not make the key set open.
        self.reject(body({
            'event': 'level_started', 'level': 'starter-001',
            'version': '0.1.0', 'surface': 'web', 'platform': 'web',
        }))

    def test_a_surface_does_not_stand_in_for_version(self):
        self.reject(body({
            'event': 'level_started', 'level': 'starter-001',
            'surface': 'web',
        }))

    def test_wrong_type(self):
        self.reject(body({
            'event': 'level_completed', 'level': 'starter-001',
            'commands': '5', 'par': 5, 'version': '0.1.0',
        }))

    def test_a_bool_is_not_an_int(self):
        self.reject(body({
            'event': 'opened', 'edition': 'full',
            'levels_open': True, 'version': '0.1.0',
        }))

    def test_overlong_string(self):
        self.reject(body({
            'event': 'level_started', 'level': 'x' * 65, 'version': '0.1.0',
        }))

    def test_empty_string(self):
        self.reject(body({
            'event': 'level_started', 'level': '', 'version': '0.1.0',
        }))

    def test_oversized_body(self):
        self.reject(b'{"event":"level_started","level":"' + b'x' * 4000 + b'"}')

    def test_not_json(self):
        self.reject(b'level_started')

    def test_json_that_is_not_an_object(self):
        self.reject(b'["level_started"]')

    def test_empty_body(self):
        self.reject(b'')


class OnlyValuesTheGameSendsAreStored(unittest.TestCase):
    """Each field holds what a build of the game can put there, and no more."""

    def with_value(self, name: str, field: str, value) -> bytes:
        return sent({'event': name, **{**VALID[name], field: value}})

    def assert_refused(self, name: str, field: str, values) -> None:
        for value in values:
            with self.subTest(field=field, value=value):
                with self.assertRaises(events.Rejected):
                    events.parse(self.with_value(name, field, value), now=NOW)

    def assert_kept(self, name: str, field: str, values) -> None:
        for value in values:
            with self.subTest(field=field, value=value):
                row = events.parse(self.with_value(name, field, value), now=NOW)
                self.assertEqual(row[field], value)

    def test_edition_is_one_of_the_two_builds(self):
        self.assert_kept('opened', 'edition', ['full', 'demo'])
        self.assert_refused('opened', 'edition', [
            'Full', 'full ', 'premium', 'fu​ll', 'ｆｕｌｌ',
        ])

    def test_outcome_is_a_failure_the_simulation_names(self):
        self.assert_kept('run_failed', 'outcome', [
            'blocked', 'invalidAction', 'objectiveNotMet', 'carriedInLoop',
        ])
        # `completed` is a real outcome, but the game reports it as
        # `level_completed`, never as a failed run.
        self.assert_refused('run_failed', 'outcome', [
            'completed', 'Blocked', 'invalid_action', 'timeout',
            'blocked\n',
        ])

    def test_level_is_a_pack_word_and_three_digits(self):
        self.assert_kept('level_started', 'level', [
            'starter-001', 'starter-014', 'starter-050', 'depot-999', 'a-000',
            'abcdefghijklmnop-123',
        ])
        self.assert_refused('level_started', 'level', [
            'starter-01', 'starter-0001', 'Starter-001', 'starter_001',
            'starter001', '-001', 'starter-', 'starter-001\n', ' starter-001',
            'abcdefghijklmnopq-123',  # seventeen letters
            'stårter-001',
            'starter-００１',  # fullwidth digits
            'starter-٠٠١',  # Arabic-Indic digits
            'starter-\U0001F600',
            '\U0001F600' * 64,
        ])

    def test_version_is_three_short_numbers(self):
        self.assert_kept('level_started', 'version', [
            '0.1.0', '1.0.0', '10.20.30', '9999.9999.9999',
        ])
        self.assert_refused('level_started', 'version', [
            '0.1', '0.1.0.0', '0.1.0-rc1', 'v0.1.0', '0.1.0+1', '10000.0.0',
            '0..0', '0.1.0\n', '٠.١.٠', '0.1.0 ',
        ])

    def test_surface_is_one_of_the_three_names_exactly(self):
        for name in VALID:
            self.assert_kept(name, 'surface', list(SURFACES))
            self.assert_refused(name, 'surface', [
                'Web', 'WEB', ' web', 'web ', 'web\n', 'extensions', 'ext',
                'chrome', 'chrome-extension', 'ios', 'androi', 'android\x00',
                '', '\uff57\uff45\uff42', 'w\u00e9b', 'w\u200beb',
                '\U0001F600', 'web' * 32,
            ])

    def test_surface_is_a_string_or_absent_and_nothing_else(self):
        for value in (None, True, False, 0, 1, 1.0, [], ['web'], {},
                      {'surface': 'web'}):
            with self.subTest(value=value):
                with self.assertRaises(events.Rejected):
                    events.parse(
                        sent({'event': 'opened', **VALID['opened'],
                              'surface': value}),
                        now=NOW,
                    )

    def test_levels_open_is_between_one_and_the_catalogue(self):
        self.assert_kept('opened', 'levels_open', [1, 13, 25, 50, 999])
        self.assert_refused('opened', 'levels_open', [0, -1, 1000, 10_000])

    def test_commands_and_par_fit_in_a_level(self):
        for field in ('commands', 'par'):
            self.assert_kept('level_completed', field, [1, 5, 17, 99])
            self.assert_refused('level_completed', field, [0, -5, 100, 10_000])

    def test_a_number_that_is_not_an_integer(self):
        for value in (5.0, 5.5, '5', None, [5]):
            self.assert_refused('level_completed', 'commands', [value])
        self.assert_refused('opened', 'levels_open', [True, False])
        self.assertFalse(events.allowed('levels_open', True))
        self.assertFalse(events.allowed('level', b'starter-001'))
        # json.loads turns these into floats, so they are not ints either.
        for raw in (b'1e2', b'NaN', b'Infinity', b'1e400'):
            with self.subTest(raw=raw):
                with self.assertRaises(events.Rejected):
                    events.parse(
                        b'{"event":"opened","edition":"full","levels_open":'
                        + raw + b',"version":"0.1.0"}',
                        now=NOW,
                    )

    def test_escaped_ascii_is_the_same_value(self):
        # JSON may spell an ASCII letter as `s`. The value is still the
        # one the game sends, and it is stored in its plain form.
        row = events.parse(
            b'{"event":"level_started","level":"\\u0073tarter-001",'
            b'"version":"0.1.0"}',
            now=NOW,
        )
        self.assertEqual(
            events.line(row),
            '{"event":"level_started","level":"starter-001",'
            '"version":"0.1.0","hour":"2026-09-08T19"}\n',
        )


class ARowCannotBeInflated(unittest.TestCase):
    """The disk is 1 GB, and what fills it is bytes per row."""

    # The longest value each rule allows.
    LONGEST = {
        'edition': 'demo',
        'outcome': 'objectiveNotMet',
        'level': 'abcdefghijklmnop-999',
        'version': '9999.9999.9999',
        'levels_open': 999,
        'commands': 99,
        'par': 99,
        'surface': 'extension',
    }

    def test_the_longest_values_are_really_the_longest(self):
        for field, rule in events.STRINGS.items():
            with self.subTest(field):
                longest = self.LONGEST[field]
                self.assertTrue(events.allowed(field, longest))
                if isinstance(rule, frozenset):
                    self.assertEqual(len(longest), max(map(len, rule)))
                else:
                    # Every part of it is at its limit: repeating any one
                    # character -- a letter, a digit, a separator -- is refused.
                    for index in range(len(longest)):
                        grown = longest[:index + 1] + longest[index:]
                        self.assertFalse(events.allowed(field, grown), grown)
        for field, bounds in events.INTEGERS.items():
            with self.subTest(field):
                self.assertEqual(self.LONGEST[field], bounds[-1])

    def largest_row(self, *, optional: bool) -> int:
        largest = 0
        for name, fields in events.SCHEMA.items():
            payload = {'event': name}
            shape = {**fields, **events.COMMON}
            if optional:
                shape.update(events.OPTIONAL)
            for field in shape:
                payload[field] = self.LONGEST[field]
            row = events.parse(sent(payload), now=NOW)
            largest = max(largest, len(events.line(row).encode()))
        return largest

    def test_the_largest_row_is_154_bytes(self):
        # 132 and `,"surface":"extension"`, the longest name the rule allows.
        self.assertEqual(self.largest_row(optional=True), 154)

    def test_the_largest_row_without_a_surface_is_still_132_bytes(self):
        # What a build from before `surface` can cost the disk has not moved.
        self.assertEqual(self.largest_row(optional=False), 132)

    def test_the_rows_the_game_writes(self):
        # `events.py` states these ranges; they are measured here, over the
        # bodies in `STORED_BEFORE`, so the comment cannot drift.
        def sizes(surface=None):
            found = []
            for payload, _ in STORED_BEFORE:
                if surface is not None:
                    payload = {**payload, 'surface': surface}
                row = events.parse(sent(payload), now=NOW)
                found.append(len(events.line(row).encode()))
            return min(found), max(found)

        self.assertEqual(sizes(), (89, 114))
        self.assertEqual(sizes('web'), (105, 130))
        self.assertEqual(sizes('extension'), (111, 136))
        largest_body = max(
            len(sent({**payload, 'surface': 'extension'}))
            for payload, _ in STORED_BEFORE
        )
        self.assertEqual(largest_body, 112)

    def test_the_emoji_body_that_filled_the_disk_is_refused(self):
        # Found on 2026-09-16: three string fields of 64 emoji each, sent as
        # raw UTF-8, were accepted and written with every emoji escaped to
        # twelve bytes -- 827 bytes in, 2,387 stored.
        emoji = '\U0001F600' * 64
        crafted = json.dumps(
            {'event': 'run_failed', 'level': emoji, 'outcome': emoji,
             'version': emoji},
            separators=(',', ':'), ensure_ascii=False,
        ).encode()
        self.assertEqual(len(crafted), 827)
        with self.assertRaises(events.Rejected):
            events.parse(crafted, now=NOW)

    def test_a_stored_line_is_ascii(self):
        for payload, _ in STORED_BEFORE:
            for extra in ({}, *({'surface': s} for s in SURFACES)):
                row = events.parse(sent({**payload, **extra}), now=NOW)
                self.assertTrue(events.line(row).isascii())


class ParseRaisesNothingButRejected(unittest.TestCase):
    """`server/main.py` answers 204 to `Rejected`; anything else is a 500."""

    def test_no_body_raises_anything_else(self):
        for raw in (
            # `[] in SCHEMA` is a TypeError, and the first three were 500s.
            b'{"event":[]}',
            b'{"event":{}}',
            b'{"event":{"a":1}}',
            b'{"event":null}',
            b'{"event":7}',
            b'[' * events.MAX_BODY_BYTES,
            b'{"a":' * (events.MAX_BODY_BYTES // 5),
            b'\xff\xfe\x00',
            b'\x00' * 16,
            '{"event":"opened"}'.encode('utf-16'),
            b'{"event":"level_started","level":"\\ud800","version":"0.1.0"}',
            b'{"event":"level_started","level":"starter-001",'
            b'"version":"0.1.0","version":"0.1.0"}',
            b'{"event":"level_started","level":"starter-001",'
            b'"version":"0.1.0","surface":[]}',
            b'{"event":"level_started","level":"starter-001",'
            b'"version":"0.1.0","surface":{"web":1}}',
            b'{"event":"level_started","level":"starter-001",'
            b'"version":"0.1.0","surface":"\\ud800"}',
        ):
            with self.subTest(raw=raw[:40]):
                try:
                    events.parse(raw, now=NOW)
                except events.Rejected:
                    pass

    def test_a_recursion_error_is_a_rejection(self):
        # Which exception deep nesting produces depends on the Python version,
        # so the path is exercised directly rather than hoped for.
        with mock.patch.object(events.json, 'loads', side_effect=RecursionError):
            with self.assertRaises(events.Rejected):
                events.parse(b'[[[]]]', now=NOW)


class TheBodyIsReadNoFurtherThanTheCap(unittest.TestCase):
    """`read_body` stops asking for chunks once the total would pass the cap."""

    def read(self, chunks, limit=events.MAX_BODY_BYTES):
        pulled = []

        async def stream():
            for chunk in chunks:
                pulled.append(len(chunk))
                yield chunk

        return asyncio.run(events.read_body(stream(), limit)), pulled

    def test_a_body_in_chunks_is_joined(self):
        received, _ = self.read([b'{"event":', b'"opened"', b'}'])
        self.assertEqual(received, b'{"event":"opened"}')

    def test_an_empty_body(self):
        self.assertEqual(self.read([])[0], b'')

    def test_exactly_the_cap_is_read(self):
        received, _ = self.read([b'x' * 1000, b'x' * 1048])
        self.assertEqual(len(received), events.MAX_BODY_BYTES)

    def test_one_byte_over_the_cap_is_refused(self):
        with self.assertRaises(events.Rejected):
            self.read([b'x' * 1000, b'x' * 1049])

    def test_a_long_body_stops_at_the_chunk_that_passes_the_cap(self):
        pulled = []

        async def stream():
            # Ten megabytes rather than endless, so a reader that does not
            # stop fails this test instead of hanging it.
            for _ in range(10_000):
                pulled.append(1000)
                yield b'x' * 1000

        with self.assertRaises(events.Rejected):
            asyncio.run(events.read_body(stream()))
        # 1000 + 1000 fits in 2048; the third chunk would not, and nothing
        # after it is asked for.
        self.assertEqual(pulled, [1000, 1000, 1000])

    def test_one_huge_chunk_is_refused_without_being_kept(self):
        with self.assertRaises(events.Rejected):
            self.read([b'x' * (64 * 1024)])


class TheSchemaMatchesTheGame(unittest.TestCase):
    """The receiver's event list must be the game's event list.

    This is the whole reason the service lives in this repository. The events
    are defined in Dart and enforced again in Python; nothing but a test holds
    the two together, and a drift between them is silent -- the game keeps
    sending, the endpoint keeps answering 204, and the rows stop arriving.
    """

    def dart_events(self) -> dict[str, set[str]]:
        source = (ROOT / 'lib/analytics/analytics.dart').read_text()
        found = {}
        for name, properties in re.findall(
            r"AnalyticsEvent\(\s*'(\w+)'\s*,\s*\{(.*?)\}\s*\)",
            source,
            re.DOTALL,
        ):
            found[name] = set(re.findall(r"'(\w+)':", properties))
        return found

    def test_the_names_match(self):
        self.assertEqual(
            set(self.dart_events()),
            set(events.SCHEMA),
            'lib/analytics/analytics.dart and server/events.py disagree about '
            'which events exist',
        )

    def test_the_properties_match(self):
        for name, properties in self.dart_events().items():
            with self.subTest(name):
                self.assertEqual(
                    properties,
                    set(events.SCHEMA[name]),
                    f'{name} carries different properties in Dart and Python',
                )

    def test_the_client_adds_version_to_every_event(self):
        # `HttpAnalytics.send` merges it in, which is why it is in COMMON here
        # rather than in each event's own shape.
        client = (ROOT / 'lib/analytics/http_analytics.dart').read_text()
        self.assertIn("'version': version", client)
        self.assertEqual(set(events.COMMON), {'version'})

    def test_the_client_adds_surface_to_every_event(self):
        # Merged in beside `version`. It is OPTIONAL here rather than COMMON
        # only because the builds from before it send none.
        client = (ROOT / 'lib/analytics/http_analytics.dart').read_text()
        self.assertIn("'surface': surface.name", client)
        self.assertIn('final ReportSurface surface;', client)
        self.assertEqual(set(events.OPTIONAL), {'surface'})
        self.assertFalse(set(events.OPTIONAL) & set(events.COMMON))
        for shape in events.SCHEMA.values():
            self.assertFalse(set(events.OPTIONAL) & set(shape))


class TheRulesMatchTheGame(unittest.TestCase):
    """Every value rule is read against the code that produces the value.

    A rule narrower than the game is worse than no rule: the game keeps
    sending, the endpoint keeps answering 204, and one kind of row quietly
    stops arriving. So each one fails here first.
    """

    def levels(self) -> list[dict]:
        found = [
            json.loads(path.read_text())
            for path in sorted((ROOT / 'assets/levels').rglob('*.json'))
        ]
        self.assertGreater(len(found), 0)
        return found

    def test_every_field_has_exactly_one_rule_of_its_type(self):
        fields = {}
        for shape in [*events.SCHEMA.values(), events.COMMON,
                      events.OPTIONAL]:
            fields.update(shape)
        self.assertEqual(set(fields), set(events.STRINGS) | set(events.INTEGERS))
        self.assertFalse(set(events.STRINGS) & set(events.INTEGERS))
        for field, kind in fields.items():
            with self.subTest(field):
                rules = events.STRINGS if kind is str else events.INTEGERS
                self.assertIn(field, rules)

    def test_outcomes_are_the_simulation_outcomes_less_completed(self):
        source = (ROOT / 'lib/game/domain/simulation.dart').read_text()
        body = re.search(r'enum SimulationOutcome \{(.*?)\}', source, re.DOTALL)
        without_comments = re.sub(r'//[^\n]*', '', body.group(1))
        names = set(re.findall(r'\b([a-zA-Z]\w*)\b', without_comments))
        self.assertIn('completed', names)
        self.assertEqual(events.STRINGS['outcome'], names - {'completed'})
        # And it is the enum's name that is sent, not a label.
        screen = (ROOT / 'lib/game/presentation/game_screen.dart').read_text()
        self.assertRegex(screen, r'GameEvents\.runFailed\([^;]*outcome\.name\)')

    def test_editions_are_the_ones_the_build_script_makes(self):
        script = (ROOT / 'tool/build_web.sh').read_text()
        built = set(re.findall(r'"\$edition" != "(\w+)"', script))
        self.assertEqual(events.STRINGS['edition'], built)
        catalog = (ROOT / 'lib/levels/level_catalog.dart').read_text()
        default = re.search(
            r"'COURIER_EDITION',\s*defaultValue: '(\w+)'", catalog,
        ).group(1)
        self.assertIn(default, events.STRINGS['edition'])

    def test_surfaces_are_the_ones_the_game_names(self):
        source = (ROOT / 'lib/analytics/analytics.dart').read_text()
        body = re.search(r'enum ReportSurface \{(.*?)\}', source, re.DOTALL)
        without_comments = re.sub(r'//[^\n]*', '', body.group(1))
        names = set(re.findall(r'\b([a-zA-Z]\w*)\b', without_comments))
        self.assertEqual(events.STRINGS['surface'], names)

    def test_a_build_told_no_surface_reports_as_its_platform(self):
        # `web` for a web build, `android` for any other -- and the only other
        # build this project makes is the Android app, so one given an endpoint
        # and not the surface is not counted as the website.
        reporting = (ROOT / 'lib/analytics/reporting.dart').read_text()
        default = re.search(
            r"'COURIER_SURFACE',\s*"
            r"defaultValue: kIsWeb \? '(\w+)' : '(\w+)',?\s*\)",
            reporting,
        )
        self.assertIsNotNone(default, 'the default in reporting.dart moved')
        self.assertEqual(default.groups(), ('web', 'android'))
        for surface in default.groups():
            self.assertTrue(events.allowed('surface', surface), surface)

    @staticmethod
    def build_files() -> dict[str, str]:
        """Every workflow and build script, as it runs: comments removed."""
        found = {}
        for path in sorted([*(ROOT / '.github/workflows').glob('*.yml'),
                            *(ROOT / 'tool').glob('*.sh')]):
            text = re.sub(r'^\s*#.*$', '', path.read_text(), flags=re.MULTILINE)
            found[str(path.relative_to(ROOT))] = text
        return found

    def surfaces_passed(self, name: str, text: str) -> list[str]:
        """Each `COURIER_SURFACE` value `text` passes, a `$variable` resolved.

        A `case` pattern that refuses the flag from a caller is not a value.
        """
        text = re.sub(r'^\s*--dart-define=COURIER_\w+=\*\)\s*$', '', text,
                      flags=re.MULTILINE)
        values = []
        for raw in re.findall(r'COURIER_SURFACE=(\S*)', text):
            value = raw.strip('"\'')
            variable = re.fullmatch(r'\$\{?(\w+)\}?', value)
            if variable:
                assigned = re.findall(
                    rf'^\s*{variable.group(1)}=(\S*)\s*$', text, re.MULTILINE)
                self.assertEqual(
                    len(assigned), 1,
                    f'{name}: ${variable.group(1)} should be assigned once')
                value = assigned[0].strip('"\'')
            values.append(value)
        return values

    def test_every_surface_a_build_passes_is_one_the_receiver_accepts(self):
        # A value the receiver refuses would make that build report nothing
        # (`Reporting.openSession`), which no check downstream would notice.
        passed = {name: self.surfaces_passed(name, text)
                  for name, text in self.build_files().items()}
        for name, values in passed.items():
            for value in values:
                with self.subTest(file=name, surface=value):
                    self.assertTrue(events.allowed('surface', value))
        # And the two builds that report say what they are, not merely
        # something accepted.
        self.assertEqual(passed['.github/workflows/deploy-web.yml'], ['web'])
        self.assertEqual(passed['tool/build_extension.sh'], ['extension'])
        self.assertEqual(passed['tool/build_itch.sh'], ['itch'])

    def test_every_build_given_an_endpoint_names_its_surface(self):
        # The extension is a web build, so without the flag it would report as
        # `web`; so would any new web workflow. A file that passes the endpoint
        # -- or, like the packer, takes it from its caller -- passes a surface.
        files = self.build_files()
        reporting = [name for name, text in files.items()
                     if 'COURIER_ANALYTICS_ENDPOINT' in text]
        self.assertIn('.github/workflows/deploy-web.yml', reporting)
        self.assertIn('tool/build_extension.sh', reporting)
        for name in reporting:
            with self.subTest(name):
                self.assertTrue(self.surfaces_passed(name, files[name]),
                                f'{name} passes an endpoint and no surface')

    def test_every_bundled_level_id_is_a_level_id(self):
        for level in self.levels():
            with self.subTest(level['id']):
                self.assertTrue(events.allowed('level', level['id']))

    def test_the_app_version_is_a_version(self):
        source = (ROOT / 'lib/main.dart').read_text()
        version = re.search(r"const appVersion = '([^']*)';", source).group(1)
        self.assertTrue(events.allowed('version', version), version)

    def test_levels_open_covers_the_catalogue(self):
        count = len(self.levels())
        self.assertTrue(events.allowed('levels_open', count))
        # The fewest `unlockedCount` returns is one: the catalogue is never
        # empty, and the first-visit allowance is positive.
        clock = (ROOT / 'lib/persistence/access_clock.dart').read_text()
        first = int(re.search(r'openAtFirstVisit = (\d+)', clock).group(1))
        self.assertTrue(events.allowed('levels_open', min(first, count)))
        self.assertTrue(events.allowed('levels_open', 1))

    def test_commands_and_par_cover_every_level(self):
        for level in self.levels():
            with self.subTest(level['id']):
                slots = level['instructionLimit'] + level['procedureSlots']
                self.assertTrue(events.allowed('commands', 1))
                self.assertTrue(events.allowed('commands', slots))
                self.assertTrue(events.allowed('par', level['parCommands']))


if __name__ == '__main__':
    unittest.main()
