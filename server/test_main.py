#!/usr/bin/env python3
"""Tests for the HTTP layer: what `main.py` answers, reads and writes.

Run from the repository root:  python3 -m unittest discover -s server

These need the pinned web framework (`pip install -r server/requirements.txt`),
unlike `test_events.py`. Without it they skip, so the dependency-free suite
still runs anywhere. CI installs the requirements and sets
`COURIER_HTTP_TESTS=required`, which turns that skip into a failure, so CI
cannot report green over tests that quietly did not run. Before these existed,
`main.py` had never been run by CI at all -- only by hand-run `curl`
checks against the deployed service.

Most tests call the ASGI app directly with a `receive` that counts what is
pulled from it, which is the one thing a real client cannot observe: whether
the app stopped reading. One starts uvicorn on a loopback port, because
closing the connection is uvicorn's doing, not the app's.
"""

from __future__ import annotations

import asyncio
import json
import os
import pathlib
import socket
import sys
import tempfile
import threading
import time
import unittest
from unittest import mock

sys.path.insert(0, str(pathlib.Path(__file__).parent))

try:
    import fastapi  # noqa: F401
    import uvicorn
except ModuleNotFoundError:
    if os.environ.get('COURIER_HTTP_TESTS') == 'required':
        raise
    raise unittest.SkipTest(
        'the web framework is not installed; '
        'pip install -r server/requirements.txt to run these',
    )

import events  # noqa: E402
import main  # noqa: E402
from test_events import STORED_BEFORE, SURFACES, with_surface  # noqa: E402

HOUR = '2026-09-08T19'  # the hour STORED_BEFORE was written with
CORS = {
    'access-control-allow-origin': '*',
    'access-control-allow-methods': 'POST, OPTIONS',
    'access-control-allow-headers': 'content-type',
    'access-control-max-age': '86400',
}


class Answer:
    def __init__(self, status: int, headers: dict[str, str], body: bytes,
                 pulled: int):
        self.status = status
        self.headers = headers
        self.body = body
        self.pulled = pulled


def call(method: str, path: str, chunks=(), *, hang_up_after: int | None = None,
         client=('203.0.113.9', 50123)) -> Answer:
    """Run one request through the app and collect what it sends back.

    `chunks` is any iterable of bytes, endless included; each is delivered as
    one `http.request` message. `pulled` counts the messages the app asked for.
    """
    source = iter(chunks)
    pending = next(source, None)
    pulled = 0

    async def receive():
        nonlocal pending, pulled
        pulled += 1
        if hang_up_after is not None and pulled > hang_up_after:
            return {'type': 'http.disconnect'}
        if pending is None:
            return {'type': 'http.request', 'body': b'', 'more_body': False}
        chunk, pending = pending, next(source, None)
        return {'type': 'http.request', 'body': chunk,
                'more_body': pending is not None}

    sent = []

    async def send(message):
        sent.append(message)

    scope = {
        'type': 'http',
        'asgi': {'version': '3.0'},
        'http_version': '1.1',
        'method': method,
        'scheme': 'http',
        'path': path,
        'raw_path': path.encode(),
        'query_string': b'',
        'root_path': '',
        'headers': [(b'content-type', b'application/json')],
        'client': client,
        'server': ('127.0.0.1', 8099),
    }
    asyncio.run(main.app(scope, receive, send))

    start = next(m for m in sent if m['type'] == 'http.response.start')
    headers = {k.decode().lower(): v.decode() for k, v in start['headers']}
    body = b''.join(m.get('body', b'') for m in sent
                    if m['type'] == 'http.response.body')
    return Answer(start['status'], headers, body, pulled)


def sent_by_the_game(payload: dict) -> bytes:
    return json.dumps(payload, separators=(',', ':')).encode()


class WithADataDirectory(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.data = pathlib.Path(directory.name)
        for name, value in (('DATA_DIR', self.data),
                            ('EVENTS_FILE', self.data / 'events.jsonl')):
            patcher = mock.patch.object(main, name, value)
            patcher.start()
            self.addCleanup(patcher.stop)
        patcher = mock.patch.object(events, 'stamp', return_value=HOUR)
        patcher.start()
        self.addCleanup(patcher.stop)

    def stored(self) -> bytes:
        path = self.data / 'events.jsonl'
        return path.read_bytes() if path.exists() else b''

    def assert_answered_204(self, answer: Answer) -> None:
        self.assertEqual(answer.status, 204)
        self.assertEqual(answer.body, b'')
        for name, value in CORS.items():
            self.assertEqual(answer.headers.get(name), value, name)


class WhatTheGameSendsIsStored(WithADataDirectory):
    def test_each_event_is_answered_204_and_stored_as_before(self):
        for payload, before in STORED_BEFORE:
            with self.subTest(payload):
                answer = call('POST', '/v1/events', [sent_by_the_game(payload)])
                self.assert_answered_204(answer)
                self.assertNotIn('connection', answer.headers)
        self.assertEqual(
            self.stored().decode(),
            ''.join(before for _, before in STORED_BEFORE),
        )

    def test_a_surface_is_stored_and_its_absence_changes_nothing(self):
        # The web build from before `surface` and the one after it post to the
        # same service at the same time while a deploy rolls out, and an
        # installed extension can send none for as long as it is not updated.
        expected = []
        for surface in (None, *SURFACES):
            for payload, before in STORED_BEFORE:
                with self.subTest(surface=surface, payload=payload):
                    if surface is not None:
                        payload = {**payload, 'surface': surface}
                        before = with_surface(before, surface)
                    answer = call('POST', '/v1/events',
                                  [sent_by_the_game(payload)])
                    self.assert_answered_204(answer)
                    expected.append(before)
        self.assertEqual(self.stored().decode(), ''.join(expected))

    def test_a_body_that_arrives_in_pieces(self):
        payload, before = STORED_BEFORE[0]
        whole = sent_by_the_game(payload)
        pieces = [whole[i:i + 7] for i in range(0, len(whole), 7)]
        self.assert_answered_204(call('POST', '/v1/events', pieces))
        self.assertEqual(self.stored().decode(), before)

    def test_no_address_is_written(self):
        payload, _ = STORED_BEFORE[0]
        call('POST', '/v1/events', [sent_by_the_game(payload)],
             client=('203.0.113.9', 50123))
        self.assertTrue(self.stored())
        self.assertNotIn(b'203.0.113', self.stored())


class ABodyOverTheCapIsNotRead(WithADataDirectory):
    def test_a_long_body_is_answered_after_three_chunks(self):
        # Ten megabytes rather than endless, so an app that does read it all
        # fails this test instead of hanging it.
        answer = call('POST', '/v1/events', (b'x' * 1000 for _ in range(10_000)))
        self.assert_answered_204(answer)
        # 1000 and 1000 fit under 2048; the third would not, and the app asks
        # for nothing after it.
        self.assertEqual(answer.pulled, 3)
        self.assertEqual(answer.headers.get('connection'), 'close')
        self.assertEqual(self.stored(), b'')

    def test_one_huge_chunk(self):
        answer = call('POST', '/v1/events', [b'{' + b' ' * (8 * 1024 * 1024)])
        self.assert_answered_204(answer)
        self.assertEqual(answer.pulled, 1)
        self.assertEqual(answer.headers.get('connection'), 'close')
        self.assertEqual(self.stored(), b'')

    def test_a_valid_event_padded_past_the_cap_is_not_stored(self):
        payload, _ = STORED_BEFORE[0]
        padded = sent_by_the_game(payload)[:-1] + b' ' * 2048 + b'}'
        self.assert_answered_204(call('POST', '/v1/events', [padded]))
        self.assertEqual(self.stored(), b'')


class WhatIsRefusedIsAnswered204AndNotStored(WithADataDirectory):
    def test_refused_bodies(self):
        emoji = '\U0001F600' * 64
        for raw in (
            b'',
            b'level_started',
            b'["level_started"]',
            b'{"event":"purchased","version":"0.1.0"}',
            b'{"event":"level_started","level":"starter-001",'
            b'"version":"0.1.0","ip":"203.0.113.9"}',
            b'{"event":[]}',
            b'{"event":{"a":1}}',
            b'[' * events.MAX_BODY_BYTES,
            json.dumps({'event': 'run_failed', 'level': emoji,
                        'outcome': emoji, 'version': emoji},
                       ensure_ascii=False).encode(),
            b'{"event":"run_failed","level":"starter-001",'
            b'"outcome":"completed","version":"0.1.0"}',
            b'{"event":"opened","edition":"full","levels_open":25,'
            b'"version":"0.1.0","surface":"chrome"}',
            b'{"event":"opened","edition":"full","levels_open":25,'
            b'"version":"0.1.0","surface":"Web"}',
            b'{"event":"opened","edition":"full","levels_open":25,'
            b'"version":"0.1.0","surface":null}',
            b'{"event":"level_started","level":"starter-001",'
            b'"version":"0.1.0","surface":"web","ip":"203.0.113.9"}',
            b'{"event":"purchased","version":"0.1.0","surface":"web"}',
        ):
            with self.subTest(raw=raw[:48]):
                answer = call('POST', '/v1/events', [raw])
                self.assert_answered_204(answer)
                self.assertNotIn('connection', answer.headers)
        self.assertEqual(self.stored(), b'')

    def test_a_sender_that_hangs_up_mid_body(self):
        answer = call('POST', '/v1/events',
                      [b'{"event":"opened",', b'"edition":"full"'] * 10,
                      hang_up_after=1)
        self.assertEqual(answer.status, 204)
        self.assertEqual(self.stored(), b'')

    def test_a_disk_that_cannot_be_written(self):
        blocked = self.data / 'not-a-directory'
        blocked.write_text('in the way')
        payload, _ = STORED_BEFORE[0]
        with mock.patch.object(main, 'DATA_DIR', blocked), \
                mock.patch.object(main, 'EVENTS_FILE', blocked / 'events.jsonl'):
            answer = call('POST', '/v1/events', [sent_by_the_game(payload)])
        self.assert_answered_204(answer)


class TheOtherTwoRoutes(WithADataDirectory):
    def test_the_preflight(self):
        self.assert_answered_204(call('OPTIONS', '/v1/events'))

    def test_healthz_reports_the_bytes_written(self):
        payload, before = STORED_BEFORE[0]
        call('POST', '/v1/events', [sent_by_the_game(payload)])
        answer = call('GET', '/healthz')
        self.assertEqual(answer.status, 200)
        self.assertEqual(json.loads(answer.body),
                         {'ok': True, 'bytes': len(before)})


class UvicornDropsAnOversizedUpload(unittest.TestCase):
    """`connection: close` only helps if the server really closes.

    Without it uvicorn keeps the connection and reads the rest of the upload
    to throw it away, so a sender could keep the service busy for as long as
    it liked. Checked against a real uvicorn on 127.0.0.1.
    """

    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        data = pathlib.Path(directory.name)
        for name, value in (('DATA_DIR', data),
                            ('EVENTS_FILE', data / 'events.jsonl')):
            patcher = mock.patch.object(main, name, value)
            patcher.start()
            self.addCleanup(patcher.stop)
        self.events_file = data / 'events.jsonl'

        config = uvicorn.Config(main.app, host='127.0.0.1', port=0,
                                access_log=False, log_level='warning',
                                lifespan='off')
        self.server = uvicorn.Server(config)
        thread = threading.Thread(target=self.server.run, daemon=True)
        thread.start()

        def stop():
            self.server.should_exit = True
            thread.join(timeout=10)

        self.addCleanup(stop)
        deadline = time.monotonic() + 10
        while not self.server.started:
            if time.monotonic() > deadline or not thread.is_alive():
                self.fail('uvicorn did not start')
            time.sleep(0.01)
        self.port = self.server.servers[0].sockets[0].getsockname()[1]

    def test_the_connection_is_closed_with_the_body_unsent(self):
        declared = 64 * 1024 * 1024
        with socket.create_connection(('127.0.0.1', self.port), timeout=5) as sock:
            sock.sendall(
                b'POST /v1/events HTTP/1.1\r\nHost: 127.0.0.1\r\n'
                b'content-type: application/json\r\n'
                + f'content-length: {declared}\r\n\r\n'.encode()
                + b'x' * 16 * 1024
            )
            received = b''
            closed = False
            while not closed:
                try:
                    chunk = sock.recv(4096)
                except ConnectionResetError:
                    closed = True
                    break
                except socket.timeout:
                    self.fail(f'still open after answering: {received!r}')
                closed = not chunk
                received += chunk

        head = received.split(b'\r\n\r\n')[0].lower()
        self.assertTrue(head.startswith(b'http/1.1 204'), received)
        self.assertIn(b'connection: close', head)
        self.assertIn(b'access-control-allow-origin: *', head)
        self.assertFalse(self.events_file.exists())

    def test_an_ordinary_event_keeps_the_connection(self):
        payload, _ = STORED_BEFORE[0]
        body = sent_by_the_game(payload)
        request = (
            b'POST /v1/events HTTP/1.1\r\nHost: 127.0.0.1\r\n'
            b'content-type: application/json\r\n'
            + f'content-length: {len(body)}\r\n\r\n'.encode() + body
        )
        with socket.create_connection(('127.0.0.1', self.port), timeout=5) as sock:
            for _ in range(2):
                sock.sendall(request)
                head = sock.recv(4096).lower()
                self.assertTrue(head.startswith(b'http/1.1 204'), head)
                self.assertNotIn(b'connection: close', head)
        self.assertEqual(len(self.events_file.read_bytes().splitlines()), 2)


if __name__ == '__main__':
    unittest.main()
