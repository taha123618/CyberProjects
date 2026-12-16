import csv
import json
import sys
from pathlib import Path


def build_timeline(source: Path, destination: Path) -> int:
    events = []
    with source.open(encoding="utf-8") as handle:
        for line_number, line in enumerate(handle, 1):
            try:
                event = json.loads(line)
                events.append(
                    (
                        event["timestamp"],
                        event["host"],
                        event["source"],
                        event["event"],
                    )
                )
            except (json.JSONDecodeError, KeyError) as error:
                raise ValueError(f"{source}:{line_number}: invalid event: {error}") from error

    events.sort(key=lambda event: event[0])
    destination.parent.mkdir(parents=True, exist_ok=True)
    with destination.open("w", newline="", encoding="utf-8") as handle:
        writer = csv.writer(handle)
        writer.writerow(("timestamp_utc", "host", "source", "event"))
        writer.writerows(events)
    return len(events)


if __name__ == "__main__":
    if len(sys.argv) != 3:
        raise SystemExit("usage: build_timeline.py <events.jsonl> <timeline.csv>")
    print(f"Wrote {build_timeline(Path(sys.argv[1]), Path(sys.argv[2]))} events")
