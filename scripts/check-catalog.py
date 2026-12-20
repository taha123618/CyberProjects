#!/usr/bin/env python3
"""Check that the lab catalog, port registry, and README structure match the repository."""
from __future__ import annotations

import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent


def discover_soc_labs() -> set[str]:
    labs: set[str] = set()
    for validator in (ROOT / "SOC-Labs").rglob("scripts/validate.sh"):
        lab_dir = validator.parent.parent
        rel = lab_dir.relative_to(ROOT)
        if rel.parts[1] == "Wazuh-labs":
            labs.add(str(lab_dir.relative_to(ROOT / "SOC-Labs")))
        else:
            labs.add(str(lab_dir.relative_to(ROOT / "SOC-Labs")))
    return labs


def discover_pentest_labs() -> set[str]:
    base = ROOT / "Penetration-Testing-Labs"
    labs: set[str] = set()
    for readme in sorted(base.glob("*/README.md")):
        name = readme.parent.name
        if name in {"scripts", "toolkit"}:
            continue
        labs.add(name)
    return labs


def check_dashboard_catalog(soc: set[str], pentest: set[str]) -> list[str]:
    errors: list[str] = []
    data = ROOT / "dashboard" / "data" / "labs.js"
    if not data.is_file():
        return ["missing dashboard/data/labs.js"]
    text = data.read_text(encoding="utf-8")
    listed = set()
    for raw in re.findall(r'repoPath:\s*"([^"]+)"', text):
        if raw.startswith("SOC-Labs/"):
            listed.add((raw.split("SOC-Labs/", 1)[1], "soc"))
        elif raw.startswith("Penetration-Testing-Labs/"):
            listed.add((raw.split("Penetration-Testing-Labs/", 1)[1], "pentest"))

    expected = {(name, "soc") for name in soc} | {(name, "pentest") for name in pentest} | {("toolkit", "pentest")}
    missing = sorted(expected - listed)
    extra = sorted(listed - expected)
    for name, kind in missing:
        errors.append(f"dashboard/data/labs.js missing {kind} lab: {name}")
    for name, kind in extra:
        errors.append(f"dashboard/data/labs.js lists unknown {kind} lab: {name}")
    return errors


def check_ports_doc() -> list[str]:
    errors: list[str] = []
    docs = ROOT / "docs" / "ports.md"
    text = docs.read_text(encoding="utf-8")
    port_re = re.compile(r"127\.0\.0\.1:(?:\$\{[A-Za-z0-9_]+:-(\d+)\}|(\d+)):\d+")
    seen: dict[str, set[str]] = {}
    for compose in sorted(ROOT.rglob("*docker-compose*.yml")) + sorted(ROOT.rglob("compose*.yml")):
        if any(part in compose.parts for part in ("vendor", ".venv", ".git", "node_modules")):
            continue
        for m in port_re.finditer(compose.read_text(encoding="utf-8", errors="ignore")):
            port = m.group(1) or m.group(2)
            seen.setdefault(port, set()).add(str(compose.relative_to(ROOT)))
    for port, owners in sorted(seen.items()):
        if f"`{port}`" not in text:
            errors.append(f"docs/ports.md missing host port {port} from {', '.join(sorted(owners))}")
    return errors


def check_readmes(soc: set[str], pentest: set[str]) -> list[str]:
    errors: list[str] = []
    required = [
        ("architecture", r"^## .*architecture"),
        ("prerequisites", r"^## .*(prerequisite|requirement)"),
        ("troubleshooting", r"^## .*troubleshoot"),
        ("references", r"^## .*reference"),
    ]
    paths = [ROOT / "SOC-Labs" / name / "README.md" for name in soc]
    paths += [ROOT / "Penetration-Testing-Labs" / name / "README.md" for name in pentest]
    for readme in sorted(paths):
        if not readme.is_file():
            errors.append(f"missing README: {readme.relative_to(ROOT)}")
            continue
        text = readme.read_text(encoding="utf-8", errors="ignore").lower()
        for label, pattern in required:
            if not re.search(pattern, text, flags=re.MULTILINE):
                errors.append(f"{readme.relative_to(ROOT)} missing section: {label}")
    return errors


def check_mitre_dashboard() -> list[str]:
    errors: list[str] = []
    layer_path = ROOT / "docs" / "mitre-attack-layer.json"
    data_path = ROOT / "dashboard" / "data" / "labs.js"
    if not layer_path.is_file() or not data_path.is_file():
        return ["missing docs/mitre-attack-layer.json or dashboard/data/labs.js"]

    layer = json.loads(layer_path.read_text(encoding="utf-8"))
    layer_ids = {t["techniqueID"] for t in layer.get("techniques", [])}

    text = data_path.read_text(encoding="utf-8")
    block = re.search(r"var MITRE_TECHNIQUES = \[(.*?)\n\s*\];", text, flags=re.DOTALL)
    if not block:
        return ["dashboard/data/labs.js: MITRE_TECHNIQUES block not found"]
    dashboard_ids = set(re.findall(r'id:\s*"(T\d{4}(?:\.\d{3})?)"', block.group(1)))

    for tech in sorted(layer_ids - dashboard_ids):
        errors.append(f"dashboard/data/labs.js MITRE_TECHNIQUES missing {tech}")
    for tech in sorted(dashboard_ids - layer_ids):
        errors.append(f"dashboard/data/labs.js MITRE_TECHNIQUES has stale {tech}")

    for page, pattern in (("dashboard/index.html", r"across (\d+) techniques"), ("dashboard/mitre.html", r"Explore all <strong>(\d+) ATT")):
        path = ROOT / page
        if not path.is_file():
            errors.append(f"missing {page}")
            continue
        match = re.search(pattern, path.read_text(encoding="utf-8"))
        if not match or int(match.group(1)) != len(layer_ids):
            errors.append(f"{page}: technique count does not match {len(layer_ids)} in docs/mitre-attack-layer.json")
    return errors


def check_dashboard_counts() -> list[str]:
    errors: list[str] = []
    arch = ROOT / "dashboard" / "architecture.html"
    if not arch.is_file():
        return ["missing dashboard/architecture.html"]
    arch_text = arch.read_text(encoding="utf-8")

    dockerfiles = [
        p for p in (ROOT / "SOC-Labs").rglob("Dockerfile")
    ] + [
        p for p in (ROOT / "Penetration-Testing-Labs").rglob("Dockerfile")
    ]
    dockerfiles = [p for p in dockerfiles if not any(x in p.parts for x in ("vendor", ".venv"))]
    if f"Hadolint across all {len(dockerfiles)} Dockerfiles" not in arch_text:
        errors.append(f"dashboard/architecture.html: Dockerfile count does not match {len(dockerfiles)}")

    md_files = []
    try:
        import subprocess
        tracked = subprocess.check_output(
            ["git", "ls-files", "*.md"], cwd=ROOT, text=True, stderr=subprocess.DEVNULL
        ).split()
        md_files = [ROOT / p for p in tracked]
    except Exception:
        md_files = [
            p for p in ROOT.rglob("*.md")
            if not any(x in p.parts for x in ("vendor", ".venv", "node_modules", ".git"))
        ]
    md_files = [p for p in md_files if not any(x in p.parts for x in ("vendor", ".venv", "node_modules", ".git"))]
    if f"across all {len(md_files)} documentation files" not in arch_text:
        errors.append(f"dashboard/architecture.html: documentation file count does not match {len(md_files)}")

    pentest_readme = ROOT / "Penetration-Testing-Labs" / "README.md"
    pentest_docker = sum(
        1
        for p in (ROOT / "Penetration-Testing-Labs").glob("*/docker-compose.yml")
        if p.parent.name not in {"scripts", "toolkit"}
    )
    words = {12: "Twelve", 13: "Thirteen", 14: "Fourteen", 15: "Fifteen", 16: "Sixteen"}
    if pentest_readme.is_file():
        expected = f"{words.get(pentest_docker, str(pentest_docker))} labs and ranges ship Docker Compose targets"
        if expected not in pentest_readme.read_text(encoding="utf-8"):
            errors.append(f"Penetration-Testing-Labs/README.md: Docker lab count does not match {pentest_docker}")
    return errors


def check_counts(soc: set[str], pentest: set[str]) -> list[str]:
    errors: list[str] = []
    soc_n, pt_n = len(soc), len(pentest)
    checks = [
        (ROOT / "README.md", f"| SOC-Labs | {soc_n} |", "Lab Status SOC count"),
        (ROOT / "README.md", f"| Penetration-Testing-Labs | {pt_n} (+ toolkit) |", "Lab Status Pentest count"),
        (ROOT / "README.md", f"`SOC-Labs/` contains {soc_n} labs", "README SOC summary count"),
        (ROOT / "README.md", f"`Penetration-Testing-Labs/` contains {pt_n} labs", "README Pentest summary count"),
        (ROOT / "SOC-Labs" / "README.md", f"runs all {soc_n} lab validators", "SOC README validator count"),
    ]
    for path, needle, label in checks:
        if not path.is_file() or needle not in path.read_text(encoding="utf-8", errors="ignore"):
            errors.append(f"{path.relative_to(ROOT)}: stale or missing {label} (expected '{needle}')")
    return errors


def main() -> int:
    soc = discover_soc_labs()
    pentest = discover_pentest_labs()
    if not soc or not pentest:
        print("FAIL could not discover labs", file=sys.stderr)
        return 1

    errors = []
    errors += check_dashboard_catalog(soc, pentest)
    errors += check_ports_doc()
    errors += check_readmes(soc, pentest)
    errors += check_counts(soc, pentest)
    errors += check_dashboard_counts()
    errors += check_mitre_dashboard()

    if errors:
        print("FAIL catalog consistency checks:", file=sys.stderr)
        for e in errors:
            print(f"  - {e}", file=sys.stderr)
        return 1

    print(f"PASS catalog consistency: {len(soc)} SOC labs, {len(pentest)} Pentest labs, dashboard, ports and README sections in sync")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
