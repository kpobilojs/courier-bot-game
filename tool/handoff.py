"""Claim work and hand it over through one canonical Git token.

The journal is append-only evidence. ``turn.json`` is the compare-and-swap
token. A GitHub comment or an alarm only tells a role to inspect that token.

Read-only startup:

    python3 tool/handoff.py --whose
    python3 tool/handoff.py --mine codex

Claim the current message before doing work:

    python3 tool/handoff.py --claim codex \
        --message-id <doorbell-message-id> --sequence 17

Commit and push that claim immediately. Keep the printed ``claim_id``. After
the work commit is pushed, append the evidence and create the next token:

    python3 tool/handoff.py --append entry.md --from codex --to review \
        --verdict REQUEST --claim-id <claim-id> \
        --message-id <claimed-message-id> --sequence 17 \
        --note "one line"

The script refuses mutations away from the home branch, against a stale
message or sequence, with another claim, or from a master that is not exactly
at the fetched remote tip. The eventual ``git push`` is the distributed CAS:
if master advances after this command, a non-fast-forward push must be treated
as a lost race and no work may continue from the rejected token.
"""

from __future__ import annotations

import argparse
import contextlib
import datetime as dt
import fcntl
import json
import os
import pathlib
import re
import subprocess
import sys
import tempfile
import uuid
from typing import Iterator

ROOT = pathlib.Path(
    os.environ.get("HANDOFF_ROOT", pathlib.Path(__file__).resolve().parent.parent)
).resolve()
THREAD = pathlib.Path(
    os.environ.get("HANDOFF_THREAD", ROOT / "docs" / "art" / "HANDOFF.md")
)
TURN = pathlib.Path(
    os.environ.get("HANDOFF_TURN", ROOT / "docs" / "art" / "turn.json")
)
SMOKE = pathlib.Path(
    os.environ.get(
        "HANDOFF_SMOKE", ROOT / "docs" / "agents" / "channel-smoke.json"
    )
)
HOME_BRANCH = os.environ.get("HANDOFF_BRANCH", "master")
DEFAULT_SIDES = ("review", "codex")
VERDICTS = ("REQUEST", "ACCEPT", "REWORK", "QUESTION", "INFO")
USER = "user"
PROTOCOL = 1
DEFAULT_MAX_ROUNDS = 8
DEFAULT_LEASE_SECONDS = 20 * 60
MIN_LEASE_SECONDS = 60
MAX_LEASE_SECONDS = 60 * 60
ENVELOPE_MARKER = "<!-- handoff-envelope:v1 -->"
DOORBELL_MARKER = "<!-- courier-agent-bus:v1 -->"


class HandoffError(RuntimeError):
    """A fail-closed protocol error."""


def _git(*args: str, check: bool = True) -> str | None:
    done = subprocess.run(
        ["git", "-C", str(ROOT), *args],
        capture_output=True,
        text=True,
    )
    if done.returncode == 0:
        return done.stdout.strip()
    if check:
        detail = done.stderr.strip() or "git command failed"
        raise HandoffError(f"git {' '.join(args)}: {detail}")
    return None


def _now() -> dt.datetime:
    return dt.datetime.now(dt.timezone.utc)


def _parse_time(value: object) -> dt.datetime | None:
    if not isinstance(value, str) or not value:
        return None
    try:
        parsed = dt.datetime.fromisoformat(value.replace("Z", "+00:00"))
    except ValueError:
        return None
    if parsed.tzinfo is None:
        parsed = parsed.replace(tzinfo=dt.timezone.utc)
    return parsed.astimezone(dt.timezone.utc)


def _canonical(value: object) -> str:
    return json.dumps(value, sort_keys=True, separators=(",", ":"), ensure_ascii=False)


def _legacy_message_id(state: dict) -> str:
    seed = {
        "turn": state.get("turn"),
        "since": state.get("since"),
        "ref": state.get("ref"),
        "verdict": state.get("verdict"),
        "note": state.get("note"),
    }
    return str(uuid.uuid5(uuid.NAMESPACE_URL, "courier-handoff:" + _canonical(seed)))


def normalize_state(raw: dict) -> dict:
    """Read legacy tokens without silently creating a second state model."""
    state = dict(raw)
    known = list(state.get("sides") or DEFAULT_SIDES)
    holder = state.get("turn", known[-1])
    state.setdefault("protocol", PROTOCOL)
    state.setdefault("state", "ready")
    state["turn"] = holder
    state["sides"] = known
    state.setdefault("task_id", "legacy-handoff")
    state.setdefault("message_id", _legacy_message_id(state))
    state.setdefault("sequence", 0)
    state.setdefault("round", 0)
    state.setdefault("max_rounds", DEFAULT_MAX_ROUNDS)
    state.setdefault("reply_to", None)
    state.setdefault("from", None)
    state.setdefault("to", holder)
    state.setdefault("kind", state.get("verdict", "REQUEST"))
    state.setdefault("repo", repository_name(required=False))
    state.setdefault("branch", HOME_BRANCH)
    state.setdefault("claim_id", None)
    state.setdefault("claimed_by", None)
    state.setdefault("claimed_at", None)
    state.setdefault("lease_until", None)
    state.setdefault("last_completed", None)
    return state


def _read_json(path: pathlib.Path) -> dict:
    if not path.exists():
        return {"turn": DEFAULT_SIDES[-1], "sides": list(DEFAULT_SIDES)}
    try:
        value = json.loads(path.read_text())
    except (OSError, json.JSONDecodeError) as error:
        raise HandoffError(f"cannot read token {path}: {error}") from error
    if not isinstance(value, dict):
        raise HandoffError(f"token {path} is not a JSON object")
    return value


def _turn_at(ref: str) -> dict | None:
    try:
        rel = TURN.resolve().relative_to(ROOT).as_posix()
    except ValueError:
        return None
    raw = _git("show", f"{ref}:{rel}", check=False)
    if not raw:
        return None
    try:
        value = json.loads(raw)
    except json.JSONDecodeError as error:
        raise HandoffError(f"invalid token at {ref}:{rel}: {error}") from error
    return value


def read_turn() -> dict:
    """Read the fetched home-branch token, never a PR snapshot."""
    for ref in (f"origin/{HOME_BRANCH}", HOME_BRANCH):
        raw = _turn_at(ref)
        if raw is not None:
            return normalize_state(raw)
    return normalize_state(_read_json(TURN))


def sides(state: dict) -> tuple[str, ...]:
    return tuple(state.get("sides") or DEFAULT_SIDES)


def current_branch() -> str:
    return _git("rev-parse", "--abbrev-ref", "HEAD", check=False) or ""


def head() -> str:
    override = os.environ.get("HANDOFF_ARTIFACT_REF")
    if override:
        if not re.fullmatch(r"[0-9a-fA-F]{40}", override):
            raise HandoffError("HANDOFF_ARTIFACT_REF must be a full 40-character SHA")
        return override.lower()
    value = _git("rev-parse", "HEAD", check=False) or ""
    if not re.fullmatch(r"[0-9a-fA-F]{40}", value):
        raise HandoffError("cannot derive a full artifact ref from HEAD")
    return value.lower()


def artifact_context(selector: str | None) -> tuple[str, str]:
    """Resolve a work branch or commit while the token itself stays on master."""
    if selector:
        value = _git("rev-parse", "--verify", f"{selector}^{{commit}}") or ""
        if not re.fullmatch(r"[0-9a-fA-F]{40}", value):
            raise HandoffError(f"cannot resolve artifact {selector!r} to a commit")
        return selector, value.lower()
    override_branch = os.environ.get("HANDOFF_ARTIFACT_BRANCH")
    if os.environ.get("HANDOFF_ARTIFACT_REF"):
        return override_branch or HOME_BRANCH, head()
    return current_branch(), head()


def repository_name(*, required: bool = True) -> str | None:
    override = os.environ.get("HANDOFF_REPO")
    if override:
        return override
    remote = _git("config", "--get", "remote.origin.url", check=False) or ""
    match = re.search(r"github\.com[/:]([^/]+)/([^/]+?)(?:\.git)?$", remote)
    if match:
        return f"{match.group(1)}/{match.group(2)}"
    if required:
        raise HandoffError("cannot derive owner/repository from remote.origin.url")
    return None


def _remote_exists() -> bool:
    return _git("remote", "get-url", "origin", check=False) is not None


def _tracked_at(ref: str, path: pathlib.Path) -> str | None:
    try:
        rel = path.resolve().relative_to(ROOT).as_posix()
    except ValueError:
        return None
    return _git("show", f"{ref}:{rel}", check=False)


def ensure_mutation_base() -> dict:
    """Fetch and require an exact home-branch base before changing state."""
    here = current_branch()
    if here != HOME_BRANCH:
        raise HandoffError(
            f"on branch {here!r}; the token lives only on {HOME_BRANCH!r}"
        )

    allow_no_remote = os.environ.get("HANDOFF_ALLOW_NO_REMOTE") == "1"
    if not _remote_exists():
        if not allow_no_remote:
            raise HandoffError("origin is required for a state mutation")
        return normalize_state(_read_json(TURN))

    _git("fetch", "--quiet", "origin", HOME_BRANCH)
    local = _git("rev-parse", "HEAD")
    remote = _git("rev-parse", f"origin/{HOME_BRANCH}")
    if local != remote:
        raise HandoffError(
            f"{HOME_BRANCH} is not synchronized with origin/{HOME_BRANCH}; "
            "pull first, and never force a stale token"
        )

    remote_turn = _turn_at(f"origin/{HOME_BRANCH}")
    if remote_turn is None:
        raise HandoffError(f"origin/{HOME_BRANCH} has no token at {TURN}")
    local_turn = _read_json(TURN)
    if _canonical(local_turn) != _canonical(remote_turn):
        raise HandoffError("working-tree token differs from fetched master")

    remote_thread = _tracked_at(f"origin/{HOME_BRANCH}", THREAD)
    if remote_thread is not None:
        if THREAD.read_text().rstrip("\n") != remote_thread.rstrip("\n"):
            raise HandoffError("working-tree journal differs from fetched master")
    return normalize_state(remote_turn)


def ensure_tracked_matches_remote(path: pathlib.Path) -> None:
    """Require an auxiliary protocol file to match fetched master."""
    if not _remote_exists():
        if os.environ.get("HANDOFF_ALLOW_NO_REMOTE") == "1":
            return
        raise HandoffError("origin is required for a state mutation")
    remote = _tracked_at(f"origin/{HOME_BRANCH}", path)
    if remote is None:
        raise HandoffError(f"origin/{HOME_BRANCH} has no tracked file at {path}")
    try:
        local = path.read_text()
    except OSError as error:
        raise HandoffError(f"cannot read tracked file {path}: {error}") from error
    if local.rstrip("\n") != remote.rstrip("\n"):
        raise HandoffError(f"working-tree {path.name} differs from fetched master")


@contextlib.contextmanager
def mutation_lock() -> Iterator[None]:
    git_dir = _git("rev-parse", "--git-dir", check=False)
    lock_root = (ROOT / git_dir).resolve() if git_dir else ROOT
    lock_path = lock_root / "handoff.lock"
    lock_path.parent.mkdir(parents=True, exist_ok=True)
    with lock_path.open("a+") as lock:
        fcntl.flock(lock.fileno(), fcntl.LOCK_EX)
        yield


def _atomic_write(path: pathlib.Path, content: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    descriptor, temporary = tempfile.mkstemp(prefix=f".{path.name}.", dir=path.parent)
    try:
        with os.fdopen(descriptor, "w") as stream:
            stream.write(content)
            stream.flush()
            os.fsync(stream.fileno())
        os.replace(temporary, path)
    finally:
        if os.path.exists(temporary):
            os.unlink(temporary)


def _write_group(contents: dict[pathlib.Path, str]) -> None:
    """Write a local mutation bundle and restore every file on failure."""
    originals: dict[pathlib.Path, str | None] = {}
    written: list[pathlib.Path] = []
    for path in contents:
        originals[path] = path.read_text() if path.exists() else None
    try:
        for path, content in contents.items():
            _atomic_write(path, content)
            written.append(path)
    except Exception:
        for path in reversed(written):
            original = originals[path]
            if original is None:
                path.unlink(missing_ok=True)
            else:
                _atomic_write(path, original)
        raise


def _expected_matches(state: dict, message_id: str | None, sequence: int | None) -> None:
    if message_id is not None and state.get("message_id") != message_id:
        completed = state.get("last_completed") or {}
        if completed.get("message_id") == message_id:
            raise HandoffError("message was already completed")
        raise HandoffError("stale message_id; canonical state was not changed")
    if sequence is not None and state.get("sequence") != sequence:
        if isinstance(state.get("sequence"), int) and sequence < state["sequence"]:
            raise HandoffError("sequence was already completed")
        raise HandoffError("stale sequence; canonical state was not changed")


def claim_transition(
    state: dict,
    role: str,
    *,
    message_id: str | None,
    sequence: int | None,
    claim_id: str | None,
    lease_seconds: int,
    now: dt.datetime,
) -> tuple[dict, str]:
    current_sequence = state.get("sequence")
    completed = state.get("last_completed") or {}
    if (
        message_id is not None
        and completed.get("message_id") == message_id
    ) or (
        sequence is not None
        and isinstance(current_sequence, int)
        and sequence < current_sequence
    ):
        return state, "already_completed"
    _expected_matches(state, message_id, sequence)
    if state.get("turn") != role:
        raise HandoffError(f"turn belongs to {state.get('turn')}, not {role}")

    if state.get("state") == "working":
        lease_until = _parse_time(state.get("lease_until"))
        if claim_id and claim_id == state.get("claim_id"):
            return state, "already_claimed"
        if lease_until and lease_until > now:
            return state, "already_claimed"
    elif state.get("state") != "ready":
        raise HandoffError(f"unknown token state {state.get('state')!r}")

    generated = claim_id or str(uuid.uuid4())
    updated = dict(state)
    updated.update(
        {
            "protocol": PROTOCOL,
            "state": "working",
            "claim_id": generated,
            "claimed_by": role,
            "claimed_at": now.isoformat(timespec="seconds"),
            "lease_until": (now + dt.timedelta(seconds=lease_seconds)).isoformat(
                timespec="seconds"
            ),
        }
    )
    return updated, "claimed"


def renew_transition(
    state: dict,
    role: str,
    *,
    claim_id: str,
    lease_seconds: int,
    now: dt.datetime,
) -> dict:
    if state.get("state") != "working":
        raise HandoffError("only a working token can be renewed")
    if state.get("turn") != role or state.get("claimed_by") != role:
        raise HandoffError("claim belongs to another role")
    if state.get("claim_id") != claim_id:
        raise HandoffError("claim_id does not match canonical state")
    updated = dict(state)
    updated["lease_until"] = (now + dt.timedelta(seconds=lease_seconds)).isoformat(
        timespec="seconds"
    )
    return updated


def handoff_transition(
    state: dict,
    *,
    author: str,
    to: str,
    kind: str,
    note: str,
    claim_id: str | None,
    message_id: str | None,
    sequence: int | None,
    task_id: str | None,
    max_rounds: int | None,
    reply_to: str | None,
    now: dt.datetime,
    repo: str,
    branch: str,
    artifact_ref: str,
) -> tuple[dict, dict]:
    _expected_matches(state, message_id, sequence)
    known = sides(state)
    if author not in known:
        raise HandoffError(f"{author!r} is not one of {known}")
    if to not in known + (USER,):
        raise HandoffError(f"{to!r} is not one of {known + (USER,)}")
    if kind != "INFO":
        if state.get("state") != "working":
            raise HandoffError("claim the ready message before handing it over")
        if state.get("turn") != author or state.get("claimed_by") != author:
            raise HandoffError("only the role holding the claim may hand off")
        if not claim_id or claim_id != state.get("claim_id"):
            raise HandoffError("claim_id does not match canonical state")

    next_task = task_id or state.get("task_id") or "handoff"
    same_task = next_task == state.get("task_id")
    current_round = int(state.get("round", 0))
    next_round = current_round + 1 if same_task and kind == "REWORK" else current_round
    if not same_task or next_round < 1:
        next_round = 1
    round_cap = max_rounds or int(state.get("max_rounds", DEFAULT_MAX_ROUNDS))
    if next_round > round_cap and to != USER:
        raise HandoffError(
            f"round cap {round_cap} reached; the next destination must be user"
        )

    next_message = str(uuid.uuid4())
    next_sequence = int(state.get("sequence", 0)) + (0 if kind == "INFO" else 1)
    envelope = {
        "protocol": PROTOCOL,
        "task_id": next_task,
        "message_id": next_message,
        "reply_to": reply_to if reply_to is not None else state.get("message_id"),
        "from": author,
        "to": to,
        "kind": kind,
        "repo": repo,
        "branch": branch,
        "ref": artifact_ref,
        "sequence": next_sequence,
        "round": next_round,
        "max_rounds": round_cap,
        "note": note,
        "created_at": now.isoformat(timespec="seconds"),
    }
    if kind == "INFO":
        envelope["informational"] = True
        return state, envelope

    updated = dict(state)
    updated.update(envelope)
    updated.update(
        {
            "state": "ready",
            "turn": to,
            "verdict": kind,
            "since": now.isoformat(timespec="seconds"),
            "claim_id": None,
            "claimed_by": None,
            "claimed_at": None,
            "lease_until": None,
            "last_completed": {
                "message_id": state.get("message_id"),
                "sequence": state.get("sequence"),
                "claim_id": state.get("claim_id"),
                "completed_at": now.isoformat(timespec="seconds"),
            },
        }
    )
    return updated, envelope


def resume_transition(
    state: dict,
    *,
    to: str,
    note: str,
    message_id: str | None,
    sequence: int | None,
    task_id: str | None,
    max_rounds: int | None,
    now: dt.datetime,
    repo: str,
    branch: str,
    artifact_ref: str,
) -> tuple[dict, dict]:
    """Resume a user-paused token without letting an agent claim it directly."""
    _expected_matches(state, message_id, sequence)
    known = sides(state)
    if to not in known:
        raise HandoffError(f"{to!r} is not one of {known}")
    if state.get("turn") != USER:
        raise HandoffError(f"turn belongs to {state.get('turn')}, not user")
    if state.get("state") != "ready":
        raise HandoffError("only a ready user token can be resumed")
    if not note.strip():
        raise HandoffError("resume requires a non-empty user decision note")

    next_task = task_id or state.get("task_id") or "handoff"
    same_task = next_task == state.get("task_id")
    next_round = int(state.get("round", 1)) if same_task else 1
    round_cap = max_rounds or int(state.get("max_rounds", DEFAULT_MAX_ROUNDS))
    next_message = str(uuid.uuid4())
    next_sequence = int(state.get("sequence", 0)) + 1
    envelope = {
        "protocol": PROTOCOL,
        "task_id": next_task,
        "message_id": next_message,
        "reply_to": state.get("message_id"),
        "from": USER,
        "to": to,
        "kind": "REQUEST",
        "repo": repo,
        "branch": branch,
        "ref": artifact_ref,
        "sequence": next_sequence,
        "round": next_round,
        "max_rounds": round_cap,
        "note": note,
        "created_at": now.isoformat(timespec="seconds"),
    }
    updated = dict(state)
    updated.update(envelope)
    updated.update(
        {
            "state": "ready",
            "turn": to,
            "verdict": "REQUEST",
            "since": now.isoformat(timespec="seconds"),
            "claim_id": None,
            "claimed_by": None,
            "claimed_at": None,
            "lease_until": None,
            "last_completed": {
                "message_id": state.get("message_id"),
                "sequence": state.get("sequence"),
                "claim_id": None,
                "completed_at": now.isoformat(timespec="seconds"),
            },
        }
    )
    return updated, envelope


def _required_time(value: object, field: str) -> dt.datetime:
    parsed = _parse_time(value)
    if parsed is None:
        raise HandoffError(f"smoke record has invalid {field}")
    return parsed


def smoke_hop_transition(
    record: dict,
    state: dict,
    envelope: dict,
    *,
    wake_source: str,
    repository: str,
    pull_request: int,
    event: str,
    comment_id: int | None,
    received_at: str,
    handed_off_at: dt.datetime,
) -> dict:
    """Append the only valid next smoke hop from generated handoff state."""
    if record.get("protocol") != PROTOCOL:
        raise HandoffError("smoke record protocol does not match")
    if record.get("status") != "running":
        raise HandoffError("smoke record is not running")
    if record.get("test_id") != state.get("task_id"):
        raise HandoffError("smoke test_id does not match the claimed token task_id")
    required = record.get("required_hops")
    hops = record.get("hops")
    if not isinstance(required, list) or not isinstance(hops, list):
        raise HandoffError("smoke record requires list-valued required_hops and hops")
    index = len(hops)
    if index >= len(required):
        raise HandoffError("all required smoke hops are already recorded")
    expected = required[index]
    if not isinstance(expected, dict):
        raise HandoffError("invalid required smoke hop")
    if expected.get("hop") != index + 1:
        raise HandoffError("required smoke hop numbering is not contiguous")
    if expected.get("from") != envelope.get("from") or expected.get("to") != envelope.get("to"):
        raise HandoffError("generated handoff does not match the next required smoke hop")
    if wake_source != "github":
        raise HandoffError("primary smoke hop must have wake_source=github")
    if repository != record.get("repository"):
        raise HandoffError("smoke wake repository does not match the test record")
    if pull_request != record.get("pull_request"):
        raise HandoffError("smoke wake pull request does not match the test record")
    if event != record.get("event"):
        raise HandoffError("smoke wake event does not match the test record")

    started = _required_time(record.get("started_at"), "started_at")
    deadline = _required_time(record.get("deadline_at"), "deadline_at")
    received = _required_time(received_at, "received_at")
    if received < started or received > deadline:
        raise HandoffError("smoke wake was received outside the test window")
    if handed_off_at < received or handed_off_at > deadline:
        raise HandoffError("smoke handoff was completed outside the test window")

    before = state.get("sequence")
    after = envelope.get("sequence")
    if not isinstance(before, int) or after != before + 1:
        raise HandoffError("smoke sequence must advance exactly once")
    baseline = record.get("baseline_sequence")
    if not isinstance(baseline, int) or before != baseline + index:
        raise HandoffError("smoke sequence is not contiguous from the baseline")
    expected_wake = record.get("initial_message_id") if index == 0 else hops[-1].get("message_id")
    if not isinstance(expected_wake, str) or state.get("message_id") != expected_wake:
        raise HandoffError("smoke wake message is not the expected generated message")
    if state.get("state") != "working" or not state.get("claim_id"):
        raise HandoffError("smoke hop requires a claimed working token")

    hop = {
        "test_id": record["test_id"],
        "hop": index + 1,
        "from": envelope["from"],
        "to": envelope["to"],
        "sequence_before": before,
        "sequence_after": after,
        "wake_message_id": state["message_id"],
        "claim_id": state["claim_id"],
        "message_id": envelope["message_id"],
        "wake_source": wake_source,
        "repository": repository,
        "pull_request": pull_request,
        "event": event,
        "received_at": received.isoformat(timespec="seconds"),
        "handed_off_at": handed_off_at.isoformat(timespec="seconds"),
    }
    if comment_id is not None:
        hop["comment_id"] = comment_id
    updated = json.loads(json.dumps(record))
    updated["hops"].append(hop)
    return updated


def validate_completed_smoke(record: dict, state: dict, role: str) -> None:
    """Prove the six-hop record before the terminal transition to the user."""
    if record.get("status") != "running":
        raise HandoffError("smoke record is not running")
    if record.get("test_id") != state.get("task_id"):
        raise HandoffError("smoke test_id does not match the terminal token")
    required = record.get("required_hops")
    hops = record.get("hops")
    if not isinstance(required, list) or not isinstance(hops, list) or not required:
        raise HandoffError("smoke record has no required hops")
    if len(hops) != len(required):
        raise HandoffError("smoke test cannot finish before every required hop")
    baseline = record.get("baseline_sequence")
    if not isinstance(baseline, int):
        raise HandoffError("smoke baseline_sequence is invalid")
    previous_message = record.get("initial_message_id")
    claim_ids: set[str] = set()
    for index, (expected, hop) in enumerate(zip(required, hops), start=1):
        if not isinstance(expected, dict) or not isinstance(hop, dict):
            raise HandoffError("smoke hop is not an object")
        for field in ("hop", "from", "to"):
            if hop.get(field) != expected.get(field):
                raise HandoffError(f"smoke hop {index} does not match required {field}")
        if hop.get("sequence_before") != baseline + index - 1 or hop.get("sequence_after") != baseline + index:
            raise HandoffError(f"smoke hop {index} has a non-contiguous sequence")
        if hop.get("wake_message_id") != previous_message:
            raise HandoffError(f"smoke hop {index} has an unexpected wake message")
        previous_message = hop.get("message_id")
        claim = hop.get("claim_id")
        if not isinstance(claim, str) or not claim or claim in claim_ids:
            raise HandoffError(f"smoke hop {index} has an invalid or duplicate claim")
        claim_ids.add(claim)
        if hop.get("wake_source") != "github" or hop.get("repository") != record.get("repository") or hop.get("pull_request") != record.get("pull_request") or hop.get("event") != record.get("event"):
            raise HandoffError(f"smoke hop {index} has an invalid wake source")
        received = _required_time(hop.get("received_at"), f"hop {index} received_at")
        handed = _required_time(hop.get("handed_off_at"), f"hop {index} handed_off_at")
        started = _required_time(record.get("started_at"), "started_at")
        deadline = _required_time(record.get("deadline_at"), "deadline_at")
        if received < started or handed < received or handed > deadline:
            raise HandoffError(f"smoke hop {index} lies outside the test window")
    if required[-1].get("to") != role:
        raise HandoffError("terminal smoke role does not match the final destination")
    if state.get("message_id") != previous_message or state.get("sequence") != baseline + len(hops):
        raise HandoffError("terminal token does not match the final smoke hop")


def _entry_text(
    existing: str,
    body: str,
    author: str,
    to: str,
    kind: str,
    envelope: dict,
    now: dt.datetime,
) -> str:
    header = f"## {now:%Y-%m-%d %H:%M} UTC — {author} → {to} — **{kind}**"
    generated = json.dumps(envelope, indent=2, ensure_ascii=False)
    return (
        existing.rstrip("\n")
        + f"\n\n---\n\n{header}\n\n{ENVELOPE_MARKER}\n\n"
        + f"```json\n{generated}\n```\n\n{body.rstrip()}\n\n"
        + f"— {author}, {now:%Y-%m-%d %H:%M} UTC\n"
    )


def _doorbell(envelope: dict) -> str:
    payload = {
        "protocol": PROTOCOL,
        "type": "handoff",
        "to": envelope["to"],
        "sequence": envelope["sequence"],
        "message_id": envelope["message_id"],
    }
    return DOORBELL_MARKER + "\n" + json.dumps(payload, indent=2)


def _lease_seconds(value: int) -> int:
    if not MIN_LEASE_SECONDS <= value <= MAX_LEASE_SECONDS:
        raise HandoffError(
            f"lease must be between {MIN_LEASE_SECONDS} and {MAX_LEASE_SECONDS} seconds"
        )
    return value


def _write_token(state: dict) -> None:
    _atomic_write(TURN, json.dumps(state, indent=2, ensure_ascii=False) + "\n")


def _print_receipt(value: dict) -> None:
    print(json.dumps(value, indent=2, ensure_ascii=False))


def _refuse_append_during_smoke(kind: str) -> None:
    """Refuse an ordinary handoff while a smoke run is open.

    CHANNEL.md has said since the beginning that a smoke role "may not use
    ordinary --append", and this tool cheerfully let it happen twice, which is
    what actually stopped both runs -- the hops went into the journal and the
    smoke record's `hops` array stayed empty, so the other side correctly
    fail-closed on a malformed chain.

    A rule written in prose that the code does not enforce is a rule that will
    be broken by whoever last read the prose an hour ago. The information was
    always here: an open record sits at SMOKE with status "running".

    INFO is exempt. It moves no token and can be appended by either side at any
    time -- including to report that a smoke run has gone wrong.
    """
    if kind == "INFO" or not SMOKE.exists():
        return
    try:
        record = json.loads(SMOKE.read_text())
    except (OSError, ValueError):
        return
    if record.get("status") != "running":
        return
    raise HandoffError(
        f"smoke run {record.get('test_id')} is open: use --smoke-hop, which "
        "writes the smoke record, the journal and the token together. Plain "
        "--append leaves hops empty and the other side stops on a broken chain "
        "-- which is exactly how two runs were lost."
    )


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser()
    action = parser.add_mutually_exclusive_group(required=True)
    action.add_argument("--whose", action="store_true")
    action.add_argument("--mine")
    action.add_argument("--claim")
    action.add_argument("--renew")
    action.add_argument("--resume")
    action.add_argument("--smoke-hop")
    action.add_argument("--smoke-finish")
    action.add_argument("--append", help="file holding the human-readable entry body")
    parser.add_argument("--from", dest="author")
    parser.add_argument("--to")
    parser.add_argument("--verdict", "--kind", dest="kind", choices=VERDICTS)
    parser.add_argument("--note", default="")
    parser.add_argument("--message-id")
    parser.add_argument("--sequence", type=int)
    parser.add_argument("--claim-id")
    parser.add_argument("--lease-seconds", type=int, default=DEFAULT_LEASE_SECONDS)
    parser.add_argument("--task-id")
    parser.add_argument("--max-rounds", type=int)
    parser.add_argument("--reply-to")
    parser.add_argument("--decision-file")
    parser.add_argument("--wake-source", default="github")
    parser.add_argument("--event", default="issue_comment.created")
    parser.add_argument("--pull-request", type=int)
    parser.add_argument("--comment-id", type=int)
    parser.add_argument("--received-at")
    parser.add_argument(
        "--artifact",
        help="pushed work branch or commit; defaults to the current master HEAD",
    )
    parser.add_argument("--envelope-out")
    return parser


def main(argv: list[str] | None = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)
    now = _now()

    try:
        state = read_turn()
        known = sides(state)

        if args.whose:
            _print_receipt(state)
            return 0

        if args.mine:
            if args.mine not in known:
                parser.error(f"{args.mine!r} is not one of {known}")
            if state.get("turn") != args.mine:
                print(f"not your turn (waiting on {state.get('turn')})")
                return 1
            if state.get("state") == "working":
                lease = _parse_time(state.get("lease_until"))
                if lease and lease > now:
                    print(f"turn already claimed until {state.get('lease_until')}")
                    return 1
                print("your turn; previous claim lease expired and must be reclaimed")
                return 0
            print(
                f"your turn since {state.get('since')}: {state.get('note', '')}\n"
                f"message_id={state.get('message_id')} sequence={state.get('sequence')}"
            )
            return 0

        if args.resume:
            if args.resume not in known:
                parser.error(f"{args.resume!r} is not one of {known}")
            if not args.decision_file:
                parser.error("--resume requires --decision-file")
            body = pathlib.Path(args.decision_file).read_text()
            with mutation_lock():
                state = ensure_mutation_base()
                branch, artifact_ref = artifact_context(args.artifact)
                repo = repository_name()
                updated, envelope = resume_transition(
                    state,
                    to=args.resume,
                    note=args.note,
                    message_id=args.message_id,
                    sequence=args.sequence,
                    task_id=args.task_id,
                    max_rounds=args.max_rounds,
                    now=now,
                    repo=repo,
                    branch=branch,
                    artifact_ref=artifact_ref,
                )
                old_thread = THREAD.read_text()
                new_thread = _entry_text(
                    old_thread, body, USER, args.resume, "REQUEST", envelope, now
                )
                _write_group(
                    {
                        THREAD: new_thread,
                        TURN: json.dumps(updated, indent=2, ensure_ascii=False) + "\n",
                    }
                )
                doorbell = _doorbell(envelope)
                if args.envelope_out:
                    _atomic_write(pathlib.Path(args.envelope_out), doorbell + "\n")
                _print_receipt(
                    {
                        "status": "resumed",
                        "turn": updated["turn"],
                        "message_id": envelope["message_id"],
                        "sequence": envelope["sequence"],
                        "envelope": envelope,
                        "doorbell": doorbell,
                        "next": "commit and push the journal+token resume as one CAS",
                    }
                )
            return 0

        if args.claim:
            if args.claim not in known:
                parser.error(f"{args.claim!r} is not one of {known}")
            with mutation_lock():
                state = ensure_mutation_base()
                updated, status = claim_transition(
                    state,
                    args.claim,
                    message_id=args.message_id,
                    sequence=args.sequence,
                    claim_id=args.claim_id,
                    lease_seconds=_lease_seconds(args.lease_seconds),
                    now=now,
                )
                if status == "claimed":
                    _write_token(updated)
                _print_receipt(
                    {
                        "status": status,
                        "turn": updated["turn"],
                        "message_id": updated["message_id"],
                        "sequence": updated["sequence"],
                        "claim_id": updated.get("claim_id") if status == "claimed" else None,
                        "lease_until": updated.get("lease_until"),
                        "next": "commit and push the claim before doing work",
                    }
                )
            return 0

        if args.renew:
            if not args.claim_id:
                parser.error("--renew requires --claim-id")
            with mutation_lock():
                state = ensure_mutation_base()
                updated = renew_transition(
                    state,
                    args.renew,
                    claim_id=args.claim_id,
                    lease_seconds=_lease_seconds(args.lease_seconds),
                    now=now,
                )
                _write_token(updated)
                _print_receipt(
                    {
                        "status": "renewed",
                        "claim_id": args.claim_id,
                        "lease_until": updated["lease_until"],
                        "next": "commit and push the renewed lease before continuing",
                    }
                )
            return 0

        if args.smoke_hop:
            if args.smoke_hop not in known:
                parser.error(f"{args.smoke_hop!r} is not one of {known}")
            if not (args.claim_id and args.message_id and args.sequence is not None):
                parser.error("--smoke-hop requires --claim-id, --message-id and --sequence")
            if args.pull_request is None or not args.received_at:
                parser.error("--smoke-hop requires --pull-request and --received-at")
            with mutation_lock():
                state = ensure_mutation_base()
                ensure_tracked_matches_remote(SMOKE)
                record = _read_json(SMOKE)
                required = record.get("required_hops")
                hops = record.get("hops")
                if not isinstance(required, list) or not isinstance(hops, list) or len(hops) >= len(required):
                    raise HandoffError("smoke record has no valid next hop")
                expected = required[len(hops)]
                if not isinstance(expected, dict):
                    raise HandoffError("invalid required smoke hop")
                if expected.get("from") != args.smoke_hop:
                    raise HandoffError("smoke turn does not match the next required hop")
                destination = expected.get("to")
                branch, artifact_ref = artifact_context(args.artifact)
                repo = repository_name()
                updated, envelope = handoff_transition(
                    state,
                    author=args.smoke_hop,
                    to=destination,
                    kind="REQUEST",
                    note=args.note or f"Primary channel smoke hop {len(hops) + 1}",
                    claim_id=args.claim_id,
                    message_id=args.message_id,
                    sequence=args.sequence,
                    task_id=None,
                    max_rounds=None,
                    reply_to=None,
                    now=now,
                    repo=repo,
                    branch=branch,
                    artifact_ref=artifact_ref,
                )
                updated_record = smoke_hop_transition(
                    record,
                    state,
                    envelope,
                    wake_source=args.wake_source,
                    repository=repo,
                    pull_request=args.pull_request,
                    event=args.event,
                    comment_id=args.comment_id,
                    received_at=args.received_at,
                    handed_off_at=now,
                )
                old_thread = THREAD.read_text()
                hop_number = len(updated_record["hops"])
                body = (
                    f"Primary-channel smoke hop {hop_number} was recorded atomically "
                    "with the journal and next token.\n"
                )
                new_thread = _entry_text(
                    old_thread,
                    body,
                    args.smoke_hop,
                    destination,
                    "REQUEST",
                    envelope,
                    now,
                )
                _write_group(
                    {
                        SMOKE: json.dumps(updated_record, indent=2, ensure_ascii=False) + "\n",
                        THREAD: new_thread,
                        TURN: json.dumps(updated, indent=2, ensure_ascii=False) + "\n",
                    }
                )
                doorbell = _doorbell(envelope)
                if args.envelope_out:
                    _atomic_write(pathlib.Path(args.envelope_out), doorbell + "\n")
                _print_receipt(
                    {
                        "status": "smoke_hop_recorded",
                        "hop": hop_number,
                        "turn": updated["turn"],
                        "message_id": envelope["message_id"],
                        "sequence": envelope["sequence"],
                        "doorbell": doorbell,
                        "next": "commit and push all three files, then post this exact doorbell",
                    }
                )
            return 0

        if args.smoke_finish:
            if args.smoke_finish not in known:
                parser.error(f"{args.smoke_finish!r} is not one of {known}")
            if not (args.claim_id and args.message_id and args.sequence is not None):
                parser.error("--smoke-finish requires --claim-id, --message-id and --sequence")
            with mutation_lock():
                state = ensure_mutation_base()
                ensure_tracked_matches_remote(SMOKE)
                record = _read_json(SMOKE)
                validate_completed_smoke(record, state, args.smoke_finish)
                branch, artifact_ref = artifact_context(args.artifact)
                repo = repository_name()
                updated, envelope = handoff_transition(
                    state,
                    author=args.smoke_finish,
                    to=USER,
                    kind="ACCEPT",
                    note=args.note or "Primary channel smoke passed",
                    claim_id=args.claim_id,
                    message_id=args.message_id,
                    sequence=args.sequence,
                    task_id=None,
                    max_rounds=None,
                    reply_to=None,
                    now=now,
                    repo=repo,
                    branch=branch,
                    artifact_ref=artifact_ref,
                )
                updated_record = json.loads(json.dumps(record))
                updated_record.update(
                    {
                        "status": "passed",
                        "finished_at": now.isoformat(timespec="seconds"),
                        "terminal_sequence": envelope["sequence"],
                        "failure": None,
                    }
                )
                old_thread = THREAD.read_text()
                body = (
                    f"All {len(record['hops'])} primary-channel smoke hops passed "
                    "machine validation; no seventh doorbell was emitted.\n"
                )
                new_thread = _entry_text(
                    old_thread,
                    body,
                    args.smoke_finish,
                    USER,
                    "ACCEPT",
                    envelope,
                    now,
                )
                _write_group(
                    {
                        SMOKE: json.dumps(updated_record, indent=2, ensure_ascii=False) + "\n",
                        THREAD: new_thread,
                        TURN: json.dumps(updated, indent=2, ensure_ascii=False) + "\n",
                    }
                )
                _print_receipt(
                    {
                        "status": "smoke_passed",
                        "turn": updated["turn"],
                        "message_id": envelope["message_id"],
                        "sequence": envelope["sequence"],
                        "doorbell": None,
                        "next": "commit and push all three files; do not post a seventh doorbell",
                    }
                )
            return 0

        if not (args.author and args.to and args.kind):
            parser.error("--append requires --from, --to and --verdict/--kind")
        body = pathlib.Path(args.append).read_text()
        with mutation_lock():
            state = ensure_mutation_base()
            _refuse_append_during_smoke(args.kind)
            branch, artifact_ref = artifact_context(args.artifact)
            repo = repository_name()
            updated, envelope = handoff_transition(
                state,
                author=args.author,
                to=args.to,
                kind=args.kind,
                note=args.note,
                claim_id=args.claim_id,
                message_id=args.message_id,
                sequence=args.sequence,
                task_id=args.task_id,
                max_rounds=args.max_rounds,
                reply_to=args.reply_to,
                now=now,
                repo=repo,
                branch=branch,
                artifact_ref=artifact_ref,
            )
            old_thread = THREAD.read_text()
            new_thread = _entry_text(
                old_thread, body, args.author, args.to, args.kind, envelope, now
            )
            changes = {THREAD: new_thread}
            if args.kind != "INFO":
                changes[TURN] = json.dumps(updated, indent=2, ensure_ascii=False) + "\n"
            _write_group(changes)
            doorbell = _doorbell(envelope)
            if args.envelope_out:
                _atomic_write(pathlib.Path(args.envelope_out), doorbell + "\n")
            _print_receipt(
                {
                    "status": "appended",
                    "turn": updated.get("turn"),
                    "message_id": envelope["message_id"],
                    "sequence": envelope["sequence"],
                    "envelope": envelope,
                    "doorbell": doorbell,
                    "next": "commit and push; a non-fast-forward rejection loses the CAS race",
                }
            )
        return 0
    except HandoffError as error:
        print(f"handoff refused: {error}", file=sys.stderr)
        return 3


if __name__ == "__main__":
    raise SystemExit(main())
