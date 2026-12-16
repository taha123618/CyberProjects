import csv
import tempfile
import unittest
from pathlib import Path

from build_timeline import build_timeline


class BuildTimelineTests(unittest.TestCase):
    def test_sorts_events_and_writes_csv_header(self):
        source = Path(__file__).parents[1] / "samples" / "incident-events.jsonl"
        with tempfile.TemporaryDirectory() as temp_dir:
            output = Path(temp_dir) / "timeline.csv"
            count = build_timeline(source, output)
            with output.open(encoding="utf-8", newline="") as handle:
                rows = list(csv.DictReader(handle))
        self.assertEqual(count, 3)
        self.assertEqual(len(rows), 3)
        self.assertEqual(rows[0]["timestamp_utc"], "2026-01-15T10:00:00Z")

    def test_rejects_malformed_event(self):
        with tempfile.TemporaryDirectory() as temp_dir:
            source = Path(temp_dir) / "events.jsonl"
            output = Path(temp_dir) / "timeline.csv"
            source.write_text('{"timestamp":"only"}\n', encoding="utf-8")
            with self.assertRaisesRegex(ValueError, "invalid event"):
                build_timeline(source, output)


if __name__ == "__main__":
    unittest.main()
