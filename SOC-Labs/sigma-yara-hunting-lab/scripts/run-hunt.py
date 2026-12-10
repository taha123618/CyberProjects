#!/usr/bin/env python3
"""Offline Sigma-to-KQL/Wazuh converter and synthetic telemetry hunt runner."""
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent


def load_simple_sigma(path: pathlib.Path) -> dict:
    """Minimal YAML reader fallback when PyYAML is not installed."""
    try:
        import yaml  # type: ignore
        return yaml.safe_load(path.read_text(encoding="utf-8"))
    except ImportError:
        text = path.read_text(encoding="utf-8")
        title = re.search(r'^title:\s*(.+)$', text, re.M)
        level = re.search(r'^level:\s*(.+)$', text, re.M)
        patterns = re.findall(r"^\s*-\s*'([^']+)'", text, re.M)
        return {
            "title": title.group(1).strip() if title else path.name,
            "level": level.group(1).strip() if level else "medium",
            "_fallback_patterns": patterns,
        }


def match_event(rule: dict, ev: dict) -> bool:
    if "_fallback_patterns" in rule:
        blob = json.dumps(ev)
        return any(p in blob for p in rule["_fallback_patterns"])
    det = rule.get("detection", {})
    results = {}
    for key, spec in det.items():
        if key == "condition" or not isinstance(spec, dict):
            continue
        ok = True
        for field_expr, values in spec.items():
            parts = field_expr.split("|")
            field = parts[0]
            mod = parts[1] if len(parts) > 1 else "equals"
            val = str(ev.get(field, ""))
            vals = values if isinstance(values, list) else [values]
            if mod == "endswith":
                if not any(val.lower().endswith(str(v).lower()) for v in vals):
                    ok = False
            elif mod == "contains":
                if not any(str(v).lower() in val.lower() for v in vals):
                    ok = False
            else:
                if not any(val.lower() == str(v).lower() for v in vals):
                    ok = False
        results[key] = ok
    cond = str(det.get("condition", "")).strip()
    if " and " in cond:
        return all(results.get(k.strip(), False) for k in cond.split(" and "))
    return results.get(cond, False)


def main() -> int:
    rules_dir = ROOT / "rules" / "sigma"
    events_path = ROOT / "samples" / "sample-events.jsonl"
    events = [json.loads(line) for line in events_path.read_text(encoding="utf-8").splitlines() if line.strip()]
    hits = []
    for rpath in sorted(rules_dir.glob("*.yml")):
        rule = load_simple_sigma(rpath)
        for idx, ev in enumerate(events, 1):
            if match_event(rule, ev):
                hits.append((rule["title"], rule.get("level", "unknown"), idx, ev.get("CommandLine", "")))
    print(f"Evaluated {len(events)} events against {len(list(rules_dir.glob('*.yml')))} Sigma rules -> {len(hits)} hits")
    for title, level, idx, cmd in hits:
        print(f"  [HIT] ({level}) {title} | event #{idx}: {cmd}")
    return 0 if hits else 1


if __name__ == "__main__":
    raise SystemExit(main())
