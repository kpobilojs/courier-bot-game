"""What the endpoint will accept, and nothing else.

Deliberately pure: no HTTP, no filesystem, no clock passed in from outside
except where a caller supplies one. Everything that decides whether a request
is legitimate lives here so it can be tested without starting a server, which
is the same split the game itself uses between `lib/game/domain/` and the
widgets. That includes how much of a body is read at all, and the exact line a
row becomes on the disk.

The shapes below are not invented here. They are the four events in
`lib/analytics/analytics.dart`, and `test_events.py` reads that file and fails
if the two lists ever stop matching. Two copies of a schema with nothing
holding them together is how this project's documentation came to claim 42
levels for a month; a receiver in one language and an emitter in another is
exactly that shape again, so it gets a test rather than a comment. The values
each field may hold are held to the game the same way.
"""

from __future__ import annotations

import json
import re
from collections.abc import AsyncIterable

# The endpoint is unauthenticated and open to the internet, so the body is
# treated as hostile: anything that is not one of these, exactly, is dropped.
#
# `version` and `surface` are added to every event by the client
# (`HttpAnalytics.send`) and are therefore not listed per-event.
#
# `opened` lost a field on 2026-12-18 (D-079). A build published before then
# still sends it, and that body is refused like any other with a key it should
# not have: the one case where a report from an older build is not kept, which
# the rule stated at `OPTIONAL` below otherwise promises.
SCHEMA: dict[str, dict[str, type]] = {
    'opened': {'levels_open': int},
    'level_started': {'level': str},
    'level_completed': {'level': str, 'commands': int, 'par': int},
    'run_failed': {'level': str, 'outcome': str},
}

# Every event carries this, whatever its name.
COMMON: dict[str, type] = {'version': str}

# And every event may carry these, whatever its name, but need not.
#
# `surface` is which kind of build sent the report: the website, the Chrome
# extension, the itch.io build, or -- reserved now so that build needs no
# change here -- the Android app. It is optional for one reason: every build
# live before it existed sends none, an installed extension cannot be updated
# on our schedule, and a report from one of those is still a report. So a body
# without it is stored exactly as it was before this field existed, byte for
# byte, and a body with it gains one key, after `version` and before `hour`.
# What it may hold is as strict as any other field: one of the four names,
# exactly, or the whole report is refused.
OPTIONAL: dict[str, type] = {'surface': str}

# A generous ceiling: the largest body a build of the game sends is about 110
# bytes. The point is not to tune it but to have one, and to enforce it while
# the body is being read (`read_body`) rather than after -- a limit checked once
# the whole body is in memory limits nothing.
MAX_BODY_BYTES = 2048

# What each field may hold: what a build of this game can send, and no more.
#
# A type and a length were not enough. Strings used to be any 1 to 64 code
# points, and `json.dumps` writes each non-ASCII one as a `\uXXXX` escape -- an
# emoji as twelve bytes -- so an 827-byte `run_failed` stored a 2,387-byte row,
# and about 450,000 of those fill the 1 GB disk. Every value below is ASCII and
# short, so nothing grows on its way to the disk. The largest row these rules
# allow is 154 bytes, and 132 without a `surface`; a build of the game writes
# 77 to 114 bytes without one, and 93 to 136 with the three surfaces a build
# sends today — `itch` is four characters, between `web` and `extension`, so
# it widened neither end of that range.
#
# Each rule is read against the game by `test_events.py` -- the outcome enum,
# every bundled level file, `appVersion` -- so a new outcome, a new id scheme
# or a new version format fails CI rather than being dropped in production.
# Patterns use `[a-z]` and `[0-9]` rather than `\w` and `\d`, which in Python
# match far more than ASCII, and are applied with `fullmatch`, so a trailing
# newline is not a match either.
STRINGS: dict[str, frozenset[str] | re.Pattern[str]] = {
    # `SimulationOutcome.name`, less `completed`, which is reported as
    # `level_completed` instead.
    'outcome': frozenset(
        {'blocked', 'invalidAction', 'objectiveNotMet', 'carriedInLoop'},
    ),
    # A level id, `starter-014`. The pack word is left open, so a new pack
    # needs no change here; its alphabet and length are not.
    'level': re.compile(r'[a-z]{1,16}-[0-9]{3}'),
    # `appVersion` in `lib/main.dart`: major.minor.patch, digits only.
    'version': re.compile(r'[0-9]{1,4}\.[0-9]{1,4}\.[0-9]{1,4}'),
    # `ReportSurface` in `lib/analytics/analytics.dart`, by name. `android` is
    # accepted before any Android build reports, so that build is not refused
    # by a receiver that was deployed without it.
    #
    # `itch` is the reason to say out loud which way the deploy has to go: a
    # name this set does not hold is refused silently -- the build keeps
    # posting, the endpoint keeps answering 204, and no row is ever written. So
    # this file is live before the build that sends the name is public, never
    # after: redeploy the receiver before publishing the build, for that
    # reason.
    'surface': frozenset({'web', 'extension', 'android', 'itch'}),
}

INTEGERS: dict[str, range] = {
    # `AccessClock.unlockedCount`: never fewer than one level, never more than
    # the catalogue holds.
    'levels_open': range(1, 1000),
    # Commands in the program that delivered, and the level's par. A delivery
    # needs at least one command, and neither can exceed the slots a level has.
    'commands': range(1, 100),
    'par': range(1, 100),
}


class Rejected(Exception):
    """The body is not one of the four events, in the shape it should be."""


async def read_body(
    chunks: AsyncIterable[bytes], limit: int = MAX_BODY_BYTES,
) -> bytes:
    """The body, read a chunk at a time and never past `limit` bytes.

    Raises `Rejected` as soon as the next chunk would take the total over the
    limit, without keeping that chunk or asking for another. The caller then
    answers without reading the rest.

    This replaced `await request.body()` followed by a length check, which
    checked too late: that call holds every byte the sender chooses to send
    before anything looks at the size. One 300 MB body took a local server
    from 42 MB to 657 MB at its peak, and the service runs in 512 MB.
    """
    received = bytearray()
    async for chunk in chunks:
        if len(received) + len(chunk) > limit:
            raise Rejected(f'body is over {limit} bytes')
        received += chunk
    return bytes(received)


def parse(body: bytes, *, now) -> dict:
    """Return the row to store, or raise `Rejected`.

    `Rejected` is the only exception it raises, whatever the bytes are:
    `server/main.py` answers 204 to that and nothing else, so anything else
    escaping from here is a 500.

    `now` is passed in rather than read here so the caller owns the clock and
    the tests do not have to wait for one.
    """
    if len(body) > MAX_BODY_BYTES:
        raise Rejected(f'body is {len(body)} bytes, over {MAX_BODY_BYTES}')

    try:
        payload = json.loads(body)
    except (ValueError, RecursionError) as error:
        # ValueError covers bad JSON and bytes that are not text. A body of
        # nothing but `[` nests as deep as the cap allows, and whether the
        # decoder calls that a ValueError or a RecursionError depends on the
        # Python it runs on.
        raise Rejected(f'not JSON: {error}') from error

    if not isinstance(payload, dict):
        raise Rejected('body is not a JSON object')

    name = payload.get('event')
    # The type is checked first because a list or an object cannot be looked
    # up in a dict at all: `[] in SCHEMA` raises TypeError, and that was a 500.
    if not isinstance(name, str) or name not in SCHEMA:
        # Deliberately does not echo the name back. An error message that
        # repeats attacker-controlled input into a log is how log injection
        # starts, and nothing legitimate ever needs to read this.
        raise Rejected('unknown event')

    required = {**SCHEMA[name], **COMMON}
    given = set(payload) - {'event'}
    missing = sorted(set(required) - given)
    unknown = sorted(given - set(required) - set(OPTIONAL))
    if missing or unknown:
        raise Rejected(f'{name}: missing {missing}, unexpected {unknown}')

    row = {'event': name}
    # Required fields first, in the schema's order, then any optional one that
    # was sent: the order a row is written in never depends on the order the
    # body happened to list its keys.
    for field, kind in {**required, **OPTIONAL}.items():
        if field not in payload:
            # Only an optional field can be absent here; a missing required
            # one was refused above.
            continue
        value = payload[field]
        # bool is a subclass of int in Python and is never a legitimate value
        # for any field here, so it is rejected rather than silently stored
        # as 0 or 1.
        if isinstance(value, bool) or not isinstance(value, kind):
            raise Rejected(f'{name}.{field} is not {kind.__name__}')
        if not allowed(field, value):
            raise Rejected(f'{name}.{field} is not a value the game sends')
        row[field] = value

    row['hour'] = stamp(now)
    return row


def allowed(field: str, value: str | int) -> bool:
    """Whether a value of the right type is one the game can send."""
    # `type() is` rather than `isinstance`, because True is an int in Python.
    if field in INTEGERS:
        return type(value) is int and value in INTEGERS[field]
    rule = STRINGS[field]
    if type(value) is not str:
        return False
    if isinstance(rule, frozenset):
        return value in rule
    return rule.fullmatch(value) is not None


def line(row: dict) -> str:
    """The row as it is appended to `events.jsonl`: compact JSON, one line.

    Here rather than in `server/main.py` so the bytes a row costs on the disk
    can be tested without a web framework. Changing this changes every row
    from now on, and `test_events.py` pins the line each event makes.
    """
    return json.dumps(row, separators=(',', ':')) + '\n'


def stamp(now) -> str:
    """The time an event arrived, rounded to the hour.

    `web/legal/privacy.html` promises that no event can be joined into a
    person's history. A millisecond timestamp quietly breaks that promise --
    two events 200 ms apart are obviously one player, and a sequence of them
    is a session in everything but name.

    An hour is coarse enough that co-occurrence says nothing about who, and
    fine enough for the only questions the data is for: which level people
    stop on, and whether a post moved anything on the day it went out.
    """
    return now.strftime('%Y-%m-%dT%H')
