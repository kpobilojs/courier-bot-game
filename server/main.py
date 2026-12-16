"""The events endpoint. It receives four kinds of event and writes them down.

Everything it must get right is a consequence of two facts about the client
(`lib/analytics/http_analytics.dart`):

**It gives up after five seconds, never retries and never queues.** So this
answers immediately and always, and a failed write costs one event rather than
holding a connection open behind a player who has already moved on. That is
also why the service runs on an always-on instance: a free instance that sleeps
after fifteen minutes takes about a minute to wake, so every event that
woke it would be lost -- and the lost ones would be the first session after
each quiet stretch, which is the drop-off curve itself (D-028).

**It posts `content-type: application/json` cross-origin.** That is not a
CORS-safelisted value, so the browser sends an `OPTIONS` preflight *before* the
`POST`. A service that answers only `POST` fails with nothing useful in the
console. `Access-Control-Allow-Origin: *` rather than an origin list, because
the extension's origin is `chrome-extension://<id>` whatever hostname this has,
and that is what lets its manifest declare no permissions at all (D-022).

**No IP is recorded, anywhere.** `web/legal/privacy.html` promises no
identifiers of any kind, and that promise is about what is *kept*, not only
about what the client sends. uvicorn's access log records a client address by
default, so the start command passes `--no-access-log`; nothing here writes one
either. If that flag is ever dropped, the privacy page stops being true.
"""

from __future__ import annotations

import datetime
import json
import os
import pathlib

from fastapi import FastAPI, Request, Response
from starlette.requests import ClientDisconnect

import events

# The host mounts a persistent disk here. Without a disk the
# filesystem is ephemeral and a redeploy erases every event collected so far,
# silently -- so the path is configurable but its default is the mount, and
# `/healthz` reports whether it is actually writable rather than assuming.
DATA_DIR = pathlib.Path(os.environ.get('COURIER_DATA_DIR', '/var/data'))
EVENTS_FILE = DATA_DIR / 'events.jsonl'

CORS = {
    'access-control-allow-origin': '*',
    'access-control-allow-methods': 'POST, OPTIONS',
    'access-control-allow-headers': 'content-type',
    # A day, so a returning player's browser does not re-ask on every event.
    'access-control-max-age': '86400',
}

app = FastAPI(docs_url=None, redoc_url=None, openapi_url=None)


@app.options('/v1/events')
def preflight() -> Response:
    """Answer the preflight the browser sends before the POST."""
    return Response(status_code=204, headers=CORS)


@app.post('/v1/events')
async def receive(request: Request) -> Response:
    """Accept one event, or quietly decline it. Either way, answer 204.

    A rejected body gets 204 too, and that is deliberate rather than lazy. The
    client cannot act on a 4xx -- it does not retry, does not queue and does not
    surface errors -- so a status code here only tells a prober which of its
    guesses was closer. Nothing legitimate is ever rejected: the only sender is
    a build of this game.

    The body is read a chunk at a time and never past `events.MAX_BODY_BYTES`.
    One that goes over is answered at once, with the rest unread, and
    `connection: close` tells uvicorn to drop the connection after the answer
    instead of draining whatever the sender is still sending.
    """
    try:
        body = await events.read_body(request.stream())
    except events.Rejected:
        return Response(
            status_code=204, headers={**CORS, 'connection': 'close'},
        )
    except ClientDisconnect:
        # The sender hung up mid-body, so nobody will read this answer. It is
        # returned rather than raised to keep an ordinary hang-up out of the
        # error log.
        return Response(status_code=204, headers=CORS)

    try:
        row = events.parse(body, now=datetime.datetime.now(datetime.UTC))
    except events.Rejected:
        return Response(status_code=204, headers=CORS)

    try:
        append(row)
    except OSError:
        # The disk is full, missing or read-only. One lost event is a lost
        # event; a 500 here would be a lost event *and* a slower answer.
        # `/healthz` is where this becomes visible, because that is what the host
        # watches and what a person would look at.
        pass

    return Response(status_code=204, headers=CORS)


def append(row: dict) -> None:
    """One JSON object per line, opened and closed per event.

    Append mode with a line-sized write is atomic enough for this: a row is at
    most 154 bytes (`events.py` says why), far under the pipe buffer, and there
    is one instance writing (a persistent disk pins the service to one). Holding
    the file open would be faster and would lose the tail on a restart.
    """
    DATA_DIR.mkdir(parents=True, exist_ok=True)
    with EVENTS_FILE.open('a', encoding='utf-8') as handle:
        handle.write(events.line(row))


@app.get('/healthz')
def healthz() -> Response:
    """What the host polls, and what a person checks first.

    It reports whether the disk can actually be written, because the failure
    this service is most likely to have is not crashing -- it is answering 204
    cheerfully while writing nothing.
    """
    try:
        DATA_DIR.mkdir(parents=True, exist_ok=True)
        probe = DATA_DIR / '.writable'
        probe.write_text('ok', encoding='utf-8')
        probe.unlink()
    except OSError as error:
        return Response(
            status_code=503,
            media_type='application/json',
            content=json.dumps({'ok': False, 'storage': str(error)}),
        )

    events_bytes = EVENTS_FILE.stat().st_size if EVENTS_FILE.exists() else 0
    return Response(
        status_code=200,
        media_type='application/json',
        content=json.dumps({'ok': True, 'bytes': events_bytes}),
    )
