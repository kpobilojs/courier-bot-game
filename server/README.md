# The analytics endpoint

One service. It accepts four kinds of event from the game, writes each as a
line, and answers 204. That is the whole product.

It exists because there is no playtest gate any more (D-064), so these events
are the only evidence the project has about whether the game works. It runs as
its own small service (D-065), and it lives in *this* repository rather than its own for one reason: the events are defined in
`lib/analytics/analytics.dart` and enforced again in `server/events.py`, and
`server/test_events.py` reads the Dart and fails if the two ever disagree —
about which events exist, and about which values each field can hold.

```
server/
  events.py         pure: what a legitimate body is, how much of one is read,
                    and the line it becomes. No HTTP, no disk.
  main.py           the HTTP layer: CORS, the two routes, the append.
  test_events.py    tests, dependency-free, including the anti-drift checks.
  test_main.py      tests of main.py; they need requirements.txt, and skip
                    without it.
  requirements.txt  pinned, because this runs unattended.
```

The public build of the game sends nothing: the endpoint address is compiled in
only when a build is given `--dart-define=COURIER_ANALYTICS_ENDPOINT=https://…`,
and no workflow in this repository passes one. Nothing here is deployed.

## Run the tests

```
python3 -m unittest discover -s server
```

Everything that decides what is kept is in `events.py`, and its tests need no
dependencies — that is deliberate. `test_main.py` runs the app itself, so it
needs FastAPI and uvicorn; without them it reports one skip. Install
`requirements.txt` (in a virtual environment) to run it. CI does, and sets
`COURIER_HTTP_TESTS=required` so a missing framework is a failure there rather
than a skip.

## Run it locally

```
pip install -r server/requirements.txt
COURIER_DATA_DIR=/tmp/evdata python3 -m uvicorn main:app \
  --app-dir server --port 8099 --no-access-log
```

`test_main.py` covers the same ground in CI; these are for seeing it with your
own eyes. Never run the `POST` against a deployed instance — it adds a row that
would be counted as a player:

```
curl -i http://127.0.0.1:8099/healthz

curl -i -X OPTIONS http://127.0.0.1:8099/v1/events \
  -H 'Origin: chrome-extension://aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa' \
  -H 'Access-Control-Request-Method: POST' \
  -H 'Access-Control-Request-Headers: content-type'

curl -i -X POST http://127.0.0.1:8099/v1/events \
  -H 'content-type: application/json' \
  -d '{"event":"opened","edition":"full","levels_open":25,"version":"0.1.0","surface":"web"}'
```

`/healthz` answers **200** with `{"ok": true, ...}` — it writes a file and
deletes it, so a 503 means the data directory is not writable. The other two
answer **204** with `access-control-allow-origin: *`, and the last leaves one
line in `$COURIER_DATA_DIR/events.jsonl`, ending
`"version":"0.1.0","surface":"web","hour":"…"}`. Without the `surface` key the
same body leaves the same line without it.

## Deploying it

Any host that runs a Python web process and gives it a persistent disk will do.
The original deployment used one always-on instance (a sleeping free instance
would lose exactly the events that wake it, because the client gives up after
five seconds), one small disk mounted at `/var/data`, and this start command:

```
pip install -r requirements.txt          # build, from server/
uvicorn main:app --host 0.0.0.0 --port $PORT --no-access-log
```

with `/healthz` as the health check. `--no-access-log` is not optional; see
below.

## Which build sent it

Every report the game sends names its **surface**: `web` for the website,
`extension` for the Chrome extension, `itch` for the itch.io package, and
`android`, which no build sends yet and is accepted now so the Android app will
not need a change here. It is the
one field that may be absent, for a reason that will not go away quickly: the
web build before it sent none, and an extension installed before it keeps
sending none until it updates. So:

- a report **without** `surface` is stored byte for byte as it was before the
  field existed;
- a report **with** one is stored with it after `version` and before `hour`,
  wherever the body put the key;
- a `surface` that is not exactly one of the four names — `Web`, `chrome`,
  an empty string, `null`, a number — is refused like any other value the game
  does not send: answered 204, and not stored.

The builds decide it, not the running game: `deploy-web.yml` passes
`COURIER_SURFACE=web`, `tool/build_extension.sh` passes `extension` and
`tool/build_itch.sh` passes `itch`; a build given none is `web` for the web and
`android` otherwise. `test_events.py` holds the names to `ReportSurface` in
`lib/analytics/analytics.dart`, and every value a workflow or build script
passes to them.

A session that skipped the calendar with a testing switch — `?open=all` on the
test site — sends nothing at all, so no row from a build that names its
surface comes from one. That is decided in the game
(`lib/analytics/reporting.dart`); nothing here can tell such a report apart,
which is exactly why it is not sent.

## Four things that are not preferences

**No IP is recorded, anywhere.** `web/legal/privacy.html` promises no
identifiers of any kind and says in so many words that we do not store IP
addresses — the hosting provider and CDN see them in transit, and nothing of
ours keeps them (D-071). That is a promise about what is *kept*, not only about
what the client sends. uvicorn logs a client address by default, so the
start command passes `--no-access-log`. Dropping that flag makes the privacy
page untrue.

The host's own request logs count too. If the hosting plan keeps HTTP request
logs with client IPs, the privacy page has to say so before the service moves
to that plan, not after (D-068, D-071).

**Times are rounded to the hour.** A millisecond timestamp would quietly break
the same promise: two events 200 ms apart are obviously one player, and a
sequence of them is a session in everything but name. An hour is coarse enough
that co-occurrence says nothing, and fine enough for the only two questions the
data is for — which level people stop on, and whether a release changed anything
on the day it went out.

**A rejected body gets 204 too.** The client does not retry, does not queue and
does not surface errors, so a 4xx tells it nothing and tells a prober which
guess was closer. Nothing legitimate is ever rejected: the only sender is a
build of this game, and each rule in `events.py` is tested against the code
that produces the value. Two refusals are about cost rather than shape. A body
is read a chunk at a time and never past 2 KB, so one that goes over is
answered at that point, unread beyond it and with `connection: close`; its
size cannot cost memory. And a value must be one the game can send — a level
id is lower-case ASCII and three digits, not any 64 characters — which is what
keeps a row at 154 bytes at most, and 132 without a `surface`, so the disk fills
only as fast as players do.

**The disk is not an optimisation.** Without it a typical host's filesystem is
ephemeral and a redeploy erases every event collected so far, silently. It is
the difference between keeping the data and believing you are.

## Reading the data

Every line is one event, and there is nothing to query. But the file is not a
curve until two things are corrected: level ids are not catalogue positions
(D-055), and the first rows are the operator's own setup checks. `tool/events_report.py` does both,
and says at the top of its output what the numbers cannot mean. It also prints
how many rows each surface sent, with the rows from before `surface` as
`unknown (before surface)`, and `--surface web`, `extension`, `android` or
`unknown` counts one of them alone.

Copy the file off the service's disk into `analytics-data/events.jsonl`
(ignored by git) and run `python3 tool/events_report.py`. The copy is the only
record of what players did; it stays out of the repository.
