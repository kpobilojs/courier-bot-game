from __future__ import annotations

import datetime as dt
import importlib.util
import json
import os
import pathlib
import subprocess
import sys
import tempfile
import unittest


SCRIPT = pathlib.Path(__file__).with_name("handoff.py").resolve()
SPEC = importlib.util.spec_from_file_location("handoff_under_test", SCRIPT)
assert SPEC and SPEC.loader
handoff = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(handoff)

NOW = dt.datetime(2026, 9, 3, 2, 0, tzinfo=dt.timezone.utc)
SHA = "a" * 40


def ready_state(**overrides: object) -> dict:
    value = {
        "protocol": 1,
        "state": "ready",
        "turn": "codex",
        "sides": ["review", "codex"],
        "task_id": "channel-bootstrap",
        "message_id": "message-7",
        "sequence": 7,
        "round": 1,
        "max_rounds": 8,
        "claim_id": None,
        "claimed_by": None,
        "claimed_at": None,
        "lease_until": None,
        "last_completed": None,
    }
    value.update(overrides)
    return value


def smoke_record(**overrides: object) -> dict:
    value = {
        "protocol": 1,
        "test_id": "channel-smoke-test",
        "status": "running",
        "repository": "kpobilojs/courier-bot",
        "pull_request": 25,
        "event": "issue_comment.created",
        "started_at": NOW.isoformat(),
        "deadline_at": (NOW + dt.timedelta(minutes=10)).isoformat(),
        "baseline_sequence": 7,
        "initial_message_id": "message-7",
        "required_hops": [
            {"hop": 1, "from": "codex", "to": "review"},
            {"hop": 2, "from": "review", "to": "codex"},
            {"hop": 3, "from": "codex", "to": "review"},
            {"hop": 4, "from": "review", "to": "codex"},
            {"hop": 5, "from": "codex", "to": "review"},
            {"hop": 6, "from": "review", "to": "codex"},
        ],
        "hops": [],
    }
    value.update(overrides)
    return value


class TransitionTest(unittest.TestCase):
    def test_user_resume_is_expected_token_cas_and_starts_new_task(self) -> None:
        paused = ready_state(
            turn="user",
            to="user",
            message_id="user-question",
            sequence=8,
            task_id="failed-smoke",
        )
        updated, envelope = handoff.resume_transition(
            paused,
            to="codex",
            note="User authorized a clean retry",
            message_id="user-question",
            sequence=8,
            task_id="channel-smoke-retry",
            max_rounds=8,
            now=NOW,
            repo="kpobilojs/courier-bot",
            branch="master",
            artifact_ref=SHA,
        )
        self.assertEqual("codex", updated["turn"])
        self.assertEqual("ready", updated["state"])
        self.assertEqual(9, updated["sequence"])
        self.assertEqual("channel-smoke-retry", updated["task_id"])
        self.assertEqual(1, updated["round"])
        self.assertEqual("user", envelope["from"])
        self.assertEqual("user-question", updated["last_completed"]["message_id"])

    def test_user_resume_refuses_an_agent_owned_token(self) -> None:
        with self.assertRaisesRegex(handoff.HandoffError, "not user"):
            handoff.resume_transition(
                ready_state(),
                to="codex",
                note="not authorized",
                message_id="message-7",
                sequence=7,
                task_id=None,
                max_rounds=None,
                now=NOW,
                repo="kpobilojs/courier-bot",
                branch="master",
                artifact_ref=SHA,
            )

    def test_claim_is_exclusive_and_retry_with_same_id_is_idempotent(self) -> None:
        claimed, status = handoff.claim_transition(
            ready_state(),
            "codex",
            message_id="message-7",
            sequence=7,
            claim_id="claim-a",
            lease_seconds=120,
            now=NOW,
        )
        self.assertEqual("claimed", status)
        self.assertEqual("working", claimed["state"])
        self.assertEqual("claim-a", claimed["claim_id"])

        same, status = handoff.claim_transition(
            claimed,
            "codex",
            message_id="message-7",
            sequence=7,
            claim_id="claim-a",
            lease_seconds=120,
            now=NOW + dt.timedelta(seconds=10),
        )
        self.assertEqual("already_claimed", status)
        self.assertIs(same, claimed)

        other, status = handoff.claim_transition(
            claimed,
            "codex",
            message_id="message-7",
            sequence=7,
            claim_id="claim-b",
            lease_seconds=120,
            now=NOW + dt.timedelta(seconds=10),
        )
        self.assertEqual("already_claimed", status)
        self.assertIs(other, claimed)

    def test_expired_lease_can_be_reclaimed(self) -> None:
        expired = ready_state(
            state="working",
            claim_id="old-claim",
            claimed_by="codex",
            lease_until=(NOW - dt.timedelta(seconds=1)).isoformat(),
        )
        reclaimed, status = handoff.claim_transition(
            expired,
            "codex",
            message_id="message-7",
            sequence=7,
            claim_id="new-claim",
            lease_seconds=120,
            now=NOW,
        )
        self.assertEqual("claimed", status)
        self.assertEqual("new-claim", reclaimed["claim_id"])

    def test_only_claim_owner_can_handoff_and_envelope_is_generated(self) -> None:
        claimed, _ = handoff.claim_transition(
            ready_state(),
            "codex",
            message_id="message-7",
            sequence=7,
            claim_id="claim-a",
            lease_seconds=120,
            now=NOW,
        )
        updated, envelope = handoff.handoff_transition(
            claimed,
            author="codex",
            to="review",
            kind="REQUEST",
            note="review the claim implementation",
            claim_id="claim-a",
            message_id="message-7",
            sequence=7,
            task_id=None,
            max_rounds=None,
            reply_to=None,
            now=NOW + dt.timedelta(seconds=20),
            repo="kpobilojs/courier-bot",
            branch="master",
            artifact_ref=SHA,
        )
        self.assertEqual("ready", updated["state"])
        self.assertEqual("review", updated["turn"])
        self.assertEqual(8, updated["sequence"])
        self.assertEqual(1, updated["round"])
        self.assertIsNone(updated["claim_id"])
        self.assertEqual("message-7", envelope["reply_to"])
        self.assertEqual(SHA, envelope["ref"])
        self.assertEqual("claim-a", updated["last_completed"]["claim_id"])

        replay, status = handoff.claim_transition(
            updated,
            "codex",
            message_id="message-7",
            sequence=7,
            claim_id="another",
            lease_seconds=120,
            now=NOW + dt.timedelta(seconds=30),
        )
        self.assertEqual("already_completed", status)
        self.assertIs(replay, updated)

    def test_info_appends_without_mutating_the_token(self) -> None:
        state = ready_state()
        updated, envelope = handoff.handoff_transition(
            state,
            author="review",
            to="codex",
            kind="INFO",
            note="correction",
            claim_id=None,
            message_id="message-7",
            sequence=7,
            task_id=None,
            max_rounds=None,
            reply_to=None,
            now=NOW,
            repo="kpobilojs/courier-bot",
            branch="master",
            artifact_ref=SHA,
        )
        self.assertIs(updated, state)
        self.assertEqual(7, envelope["sequence"])
        self.assertTrue(envelope["informational"])

    def test_round_cap_requires_user_destination(self) -> None:
        claimed = ready_state(
            state="working",
            round=8,
            claim_id="claim-a",
            claimed_by="codex",
        )
        with self.assertRaisesRegex(handoff.HandoffError, "destination must be user"):
            handoff.handoff_transition(
                claimed,
                author="codex",
                to="review",
                kind="REWORK",
                note="too many rounds",
                claim_id="claim-a",
                message_id="message-7",
                sequence=7,
                task_id=None,
                max_rounds=None,
                reply_to=None,
                now=NOW,
                repo="kpobilojs/courier-bot",
                branch="master",
                artifact_ref=SHA,
            )

    def test_questions_advance_sequence_but_not_rework_round(self) -> None:
        claimed = ready_state(
            state="working",
            round=1,
            max_rounds=2,
            claim_id="claim-a",
            claimed_by="codex",
        )
        updated, _ = handoff.handoff_transition(
            claimed,
            author="codex",
            to="review",
            kind="QUESTION",
            note="which option?",
            claim_id="claim-a",
            message_id="message-7",
            sequence=7,
            task_id=None,
            max_rounds=None,
            reply_to=None,
            now=NOW,
            repo="kpobilojs/courier-bot",
            branch="master",
            artifact_ref=SHA,
        )
        self.assertEqual(8, updated["sequence"])
        self.assertEqual(1, updated["round"])

    def test_smoke_hop_is_derived_from_required_hop_and_claim(self) -> None:
        claimed, _ = handoff.claim_transition(
            ready_state(task_id="channel-smoke-test"),
            "codex",
            message_id="message-7",
            sequence=7,
            claim_id="claim-1",
            lease_seconds=120,
            now=NOW,
        )
        next_state, envelope = handoff.handoff_transition(
            claimed,
            author="codex",
            to="review",
            kind="REQUEST",
            note="hop 1",
            claim_id="claim-1",
            message_id="message-7",
            sequence=7,
            task_id=None,
            max_rounds=None,
            reply_to=None,
            now=NOW + dt.timedelta(seconds=10),
            repo="kpobilojs/courier-bot",
            branch="master",
            artifact_ref=SHA,
        )
        record = handoff.smoke_hop_transition(
            smoke_record(),
            claimed,
            envelope,
            wake_source="github",
            repository="kpobilojs/courier-bot",
            pull_request=25,
            event="issue_comment.created",
            comment_id=None,
            received_at=(NOW + dt.timedelta(seconds=2)).isoformat(),
            handed_off_at=NOW + dt.timedelta(seconds=10),
        )
        hop = record["hops"][0]
        self.assertEqual("message-7", hop["wake_message_id"])
        self.assertEqual("claim-1", hop["claim_id"])
        self.assertEqual(envelope["message_id"], hop["message_id"])
        self.assertEqual(next_state["sequence"], hop["sequence_after"])

    def test_smoke_hop_refuses_wrong_pr_before_recording(self) -> None:
        claimed, _ = handoff.claim_transition(
            ready_state(task_id="channel-smoke-test"),
            "codex",
            message_id="message-7",
            sequence=7,
            claim_id="claim-1",
            lease_seconds=120,
            now=NOW,
        )
        _, envelope = handoff.handoff_transition(
            claimed,
            author="codex",
            to="review",
            kind="REQUEST",
            note="hop 1",
            claim_id="claim-1",
            message_id="message-7",
            sequence=7,
            task_id=None,
            max_rounds=None,
            reply_to=None,
            now=NOW + dt.timedelta(seconds=10),
            repo="kpobilojs/courier-bot",
            branch="master",
            artifact_ref=SHA,
        )
        with self.assertRaisesRegex(handoff.HandoffError, "pull request"):
            handoff.smoke_hop_transition(
                smoke_record(),
                claimed,
                envelope,
                wake_source="github",
                repository="kpobilojs/courier-bot",
                pull_request=23,
                event="issue_comment.created",
                comment_id=1,
                received_at=(NOW + dt.timedelta(seconds=2)).isoformat(),
                handed_off_at=NOW + dt.timedelta(seconds=10),
            )

    def test_completed_smoke_validates_unique_claims_and_contiguous_messages(self) -> None:
        record = smoke_record()
        state = ready_state(task_id="channel-smoke-test")
        for index, required in enumerate(record["required_hops"], start=1):
            claimed, status = handoff.claim_transition(
                state,
                required["from"],
                message_id=state["message_id"],
                sequence=state["sequence"],
                claim_id=f"claim-{index}",
                lease_seconds=120,
                now=NOW + dt.timedelta(seconds=index * 10),
            )
            self.assertEqual("claimed", status)
            next_state, envelope = handoff.handoff_transition(
                claimed,
                author=required["from"],
                to=required["to"],
                kind="REQUEST",
                note=f"hop {index}",
                claim_id=f"claim-{index}",
                message_id=claimed["message_id"],
                sequence=claimed["sequence"],
                task_id=None,
                max_rounds=None,
                reply_to=None,
                now=NOW + dt.timedelta(seconds=index * 10 + 5),
                repo="kpobilojs/courier-bot",
                branch="master",
                artifact_ref=SHA,
            )
            record = handoff.smoke_hop_transition(
                record,
                claimed,
                envelope,
                wake_source="github",
                repository="kpobilojs/courier-bot",
                pull_request=25,
                event="issue_comment.created",
                comment_id=index,
                received_at=(NOW + dt.timedelta(seconds=index * 10)).isoformat(),
                handed_off_at=NOW + dt.timedelta(seconds=index * 10 + 5),
            )
            state = next_state
        terminal, _ = handoff.claim_transition(
            state,
            "codex",
            message_id=state["message_id"],
            sequence=state["sequence"],
            claim_id="terminal-claim",
            lease_seconds=120,
            now=NOW + dt.timedelta(seconds=70),
        )
        handoff.validate_completed_smoke(record, terminal, "codex")

        record["hops"][5]["claim_id"] = "claim-5"
        with self.assertRaisesRegex(handoff.HandoffError, "duplicate claim"):
            handoff.validate_completed_smoke(record, terminal, "codex")


class CliCasTest(unittest.TestCase):
    def setUp(self) -> None:
        self.temporary = tempfile.TemporaryDirectory()
        root = pathlib.Path(self.temporary.name)
        self.remote = root / "remote.git"
        self.repo = root / "repo"
        self.other = root / "other"
        self.run_git(root, "init", "--bare", str(self.remote))
        self.run_git(root, "init", "-b", "master", str(self.repo))
        self.run_git(self.repo, "config", "user.email", "test@example.invalid")
        self.run_git(self.repo, "config", "user.name", "Handoff Test")
        (self.repo / "docs" / "art").mkdir(parents=True)
        (self.repo / "docs" / "agents").mkdir(parents=True)
        (self.repo / "docs" / "art" / "HANDOFF.md").write_text("# Journal\n")
        (self.repo / "docs" / "art" / "turn.json").write_text(
            json.dumps(ready_state(), indent=2) + "\n"
        )
        (self.repo / "docs" / "agents" / "channel-smoke.json").write_text(
            json.dumps(smoke_record(), indent=2) + "\n"
        )
        self.run_git(self.repo, "add", ".")
        self.run_git(self.repo, "commit", "-m", "initial token")
        self.run_git(self.repo, "remote", "add", "origin", str(self.remote))
        self.run_git(self.repo, "push", "-u", "origin", "master")

    def tearDown(self) -> None:
        self.temporary.cleanup()

    @staticmethod
    def run_git(cwd: pathlib.Path, *args: str) -> subprocess.CompletedProcess[str]:
        return subprocess.run(
            ["git", *args], cwd=cwd, text=True, capture_output=True, check=True
        )

    def run_handoff(self, *args: str) -> subprocess.CompletedProcess[str]:
        environment = os.environ.copy()
        environment.update(
            {
                "HANDOFF_ROOT": str(self.repo),
                "HANDOFF_REPO": "kpobilojs/courier-bot",
            }
        )
        return subprocess.run(
            [sys.executable, str(SCRIPT), *args],
            cwd=self.repo,
            env=environment,
            text=True,
            capture_output=True,
        )

    def test_claim_then_handoff_and_generated_journal_envelope(self) -> None:
        # Ordinary --append is only legal outside a smoke run, so close the one
        # the shared fixture opens. The fixture contradicted this test's intent.
        self._write_smoke(smoke_record(status="finished"))
        claim = self.run_handoff(
            "--claim", "codex", "--message-id", "message-7", "--sequence", "7"
        )
        self.assertEqual(0, claim.returncode, claim.stderr)
        receipt = json.loads(claim.stdout)
        claim_id = receipt["claim_id"]
        self.run_git(self.repo, "add", "docs/art/turn.json")
        self.run_git(self.repo, "commit", "-m", "claim")
        self.run_git(self.repo, "push", "origin", "master")

        entry = self.repo / "entry.md"
        entry.write_text("Implementation and focused tests are ready.\n")
        result = self.run_handoff(
            "--append",
            str(entry),
            "--from",
            "codex",
            "--to",
            "review",
            "--verdict",
            "REQUEST",
            "--claim-id",
            claim_id,
            "--message-id",
            "message-7",
            "--sequence",
            "7",
            "--note",
            "focused review requested",
        )
        self.assertEqual(0, result.returncode, result.stderr)
        state = json.loads((self.repo / "docs" / "art" / "turn.json").read_text())
        self.assertEqual("review", state["turn"])
        self.assertEqual(8, state["sequence"])
        self.assertEqual("ready", state["state"])
        journal = (self.repo / "docs" / "art" / "HANDOFF.md").read_text()
        self.assertIn(handoff.ENVELOPE_MARKER, journal)
        self.assertIn('"repo": "kpobilojs/courier-bot"', journal)
        self.assertIn(handoff.DOORBELL_MARKER, result.stdout)

    def test_stale_master_fails_closed_before_touching_token(self) -> None:
        self.run_git(self.repo.parent, "clone", str(self.remote), str(self.other))
        self.run_git(self.other, "config", "user.email", "other@example.invalid")
        self.run_git(self.other, "config", "user.name", "Other Runner")
        (self.other / "advance.txt").write_text("advance\n")
        self.run_git(self.other, "add", "advance.txt")
        self.run_git(self.other, "commit", "-m", "advance master")
        self.run_git(self.other, "push", "origin", "master")

        before = (self.repo / "docs" / "art" / "turn.json").read_text()
        result = self.run_handoff("--claim", "codex")
        self.assertEqual(3, result.returncode)
        self.assertIn("not synchronized", result.stderr)
        self.assertEqual(before, (self.repo / "docs" / "art" / "turn.json").read_text())

    def test_smoke_hop_cli_updates_record_journal_and_token_together(self) -> None:
        current = dt.datetime.now(dt.timezone.utc).replace(microsecond=0)
        state = ready_state(task_id="channel-smoke-test")
        record = smoke_record(
            started_at=(current - dt.timedelta(seconds=5)).isoformat(),
            deadline_at=(current + dt.timedelta(minutes=10)).isoformat(),
        )
        (self.repo / "docs" / "art" / "turn.json").write_text(
            json.dumps(state, indent=2) + "\n"
        )
        (self.repo / "docs" / "agents" / "channel-smoke.json").write_text(
            json.dumps(record, indent=2) + "\n"
        )
        self.run_git(self.repo, "add", "docs/art/turn.json", "docs/agents/channel-smoke.json")
        self.run_git(self.repo, "commit", "-m", "arm smoke")
        self.run_git(self.repo, "push", "origin", "master")

        claim = self.run_handoff(
            "--claim", "codex", "--message-id", "message-7", "--sequence", "7"
        )
        self.assertEqual(0, claim.returncode, claim.stderr)
        claim_id = json.loads(claim.stdout)["claim_id"]
        self.run_git(self.repo, "add", "docs/art/turn.json")
        self.run_git(self.repo, "commit", "-m", "claim smoke")
        self.run_git(self.repo, "push", "origin", "master")

        result = self.run_handoff(
            "--smoke-hop",
            "codex",
            "--claim-id",
            claim_id,
            "--message-id",
            "message-7",
            "--sequence",
            "7",
            "--pull-request",
            "25",
            "--received-at",
            current.isoformat(),
        )
        self.assertEqual(0, result.returncode, result.stderr)
        receipt = json.loads(result.stdout)
        self.assertEqual("smoke_hop_recorded", receipt["status"])
        next_state = json.loads(
            (self.repo / "docs" / "art" / "turn.json").read_text()
        )
        next_record = json.loads(
            (self.repo / "docs" / "agents" / "channel-smoke.json").read_text()
        )
        journal = (self.repo / "docs" / "art" / "HANDOFF.md").read_text()
        self.assertEqual("review", next_state["turn"])
        self.assertEqual(1, len(next_record["hops"]))
        self.assertEqual(claim_id, next_record["hops"][0]["claim_id"])
        self.assertIn("smoke hop 1 was recorded atomically", journal)

    def _write_smoke(self, record: dict) -> None:
        path = self.repo / "docs" / "agents" / "channel-smoke.json"
        path.write_text(json.dumps(record, indent=2) + "\n")
        self.run_git(self.repo, "add", "docs/agents/channel-smoke.json")
        self.run_git(self.repo, "commit", "-m", "smoke record")
        self.run_git(self.repo, "push", "origin", "master")

    def test_plain_append_is_refused_while_a_smoke_run_is_open(self) -> None:
        """The rule CHANNEL.md always stated, now enforced by the tool.

        Both lost smoke runs were lost this way: a hop made with --append put
        its record in the journal, left the smoke record's hops array empty,
        and the other side correctly stopped on a broken chain. Prose said not
        to; nothing refused.
        """
        claim = self.run_handoff(
            "--claim", "codex", "--message-id", "message-7", "--sequence", "7"
        )
        self.assertEqual(0, claim.returncode, claim.stderr)
        claim_id = json.loads(claim.stdout)["claim_id"]
        self.run_git(self.repo, "add", "docs/art/turn.json")
        self.run_git(self.repo, "commit", "-m", "claim")
        self.run_git(self.repo, "push", "origin", "master")

        entry = self.repo / "entry.md"
        entry.write_text("hop 2\n")
        refused = self.run_handoff(
            "--append", str(entry), "--from", "codex", "--to", "review",
            "--verdict", "REQUEST", "--claim-id", claim_id,
            "--message-id", "message-7", "--sequence", "7",
        )
        self.assertEqual(3, refused.returncode, refused.stdout)
        self.assertIn("--smoke-hop", refused.stderr)

        # INFO stays legal: either side must be able to report that a smoke run
        # has gone wrong without first having to end it.
        told = self.run_handoff(
            "--append", str(entry), "--from", "codex", "--to", "review",
            "--verdict", "INFO",
        )
        self.assertEqual(0, told.returncode, told.stderr)

    def test_mutation_is_refused_away_from_master(self) -> None:
        self.run_git(self.repo, "switch", "-c", "work")
        result = self.run_handoff("--claim", "codex")
        self.assertEqual(3, result.returncode)
        self.assertIn("token lives only on 'master'", result.stderr)


if __name__ == "__main__":
    unittest.main()
