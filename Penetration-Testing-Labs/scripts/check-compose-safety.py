#!/usr/bin/env python3
"""Check the isolation invariants of penetration-testing lab Compose files.

A lab is considered safe when it satisfies these rules:

* every published host port is bound to 127.0.0.1 or ::1 (never 0.0.0.0);
* every network that is not ``internal: true`` is a plain bridge with IP
  masquerading disabled -- the "edge plane" exists only so Docker can publish
  loopback ports, and grants no route out of the analyst host;
* a service that publishes ports is attached to at least one edge network;
* a service that does not publish ports is *not* attached to an edge network
  (clients must stay on the internal assessment plane).

The check is shared by the repository validator and the lab manager so their
safety rules cannot drift apart. Parse with PyYAML when available, otherwise
ask Docker Compose to render the effective configuration as JSON.
"""

from __future__ import annotations

import json
import shutil
import subprocess
import sys
from pathlib import Path
from typing import Any


def load_compose(path: Path) -> tuple[dict[str, Any], str]:
    """Return the parsed Compose project and the backend used to parse it."""
    try:
        import yaml
    except ImportError:
        yaml = None  # type: ignore[assignment]

    if yaml is not None:
        data = yaml.safe_load(path.read_text(encoding="utf-8"))
        return _as_mapping(data, path), "PyYAML parse"

    if shutil.which("docker"):
        proc = subprocess.run(
            ["docker", "compose", "-f", str(path), "config", "--format", "json"],
            capture_output=True,
            text=True,
        )
        if proc.returncode != 0:
            raise SystemExit(
                f"FAIL docker compose config failed for {path}: {proc.stderr.strip()}"
            )
        return _as_mapping(json.loads(proc.stdout), path), "docker compose config parse"

    raise SystemExit("FAIL neither PyYAML nor docker available for Compose safety parse")


def _as_mapping(data: Any, path: Path) -> dict[str, Any]:
    if not isinstance(data, dict):
        raise SystemExit(f"FAIL {path}: Compose file is not a mapping")
    return data


def service_networks(service: dict[str, Any]) -> list[str]:
    """Normalise short and long ``networks`` syntax to a list of names."""
    networks = service.get("networks") or []
    if isinstance(networks, dict):
        return list(networks)
    return [str(name) for name in networks]


def port_is_loopback(port: Any) -> bool:
    if isinstance(port, str):
        return port.split(":", 1)[0] in {"127.0.0.1", "::1"}
    if isinstance(port, dict):
        return bool(port.get("published")) and port.get("host_ip") in {"127.0.0.1", "::1"}
    return False


def check(path: Path, data: dict[str, Any]) -> None:
    """Raise SystemExit on the first isolation violation."""
    networks = data.get("networks") or {}
    edge_nets: set[str] = set()

    for name, config in networks.items():
        if not isinstance(config, dict):
            raise SystemExit(f"FAIL non-mapping network {name} in {path}")
        if config.get("internal") is True:
            continue
        # The only permitted non-internal network is the edge plane: a bridge
        # with IP masquerade disabled, used solely to publish loopback ports.
        opts = config.get("driver_opts") or {}
        masquerade = opts.get("com.docker.network.bridge.enable_ip_masquerade")
        if config.get("driver") not in (None, "bridge") or str(masquerade).lower() != "false":
            raise SystemExit(
                f"FAIL non-internal network {name} in {path} is not a "
                "masquerade-disabled bridge"
            )
        edge_nets.add(name)

    for service_name, service in (data.get("services") or {}).items():
        if not isinstance(service, dict):
            continue
        if service.get("network_mode"):
            continue  # host / container network modes are handled by their own labs
        nets = set(service_networks(service))
        ports = service.get("ports") or []
        if ports and not (nets & edge_nets):
            raise SystemExit(
                f"FAIL {service_name} in {path} publishes ports but is not on an "
                "edge network (loopback port would be unreachable)"
            )
        if not ports and (nets & edge_nets):
            raise SystemExit(
                f"FAIL {service_name} in {path} is on an edge network without "
                "publishing ports (clients must stay on the internal plane)"
            )
        for port in ports:
            if not port_is_loopback(port):
                raise SystemExit(f"FAIL non-loopback port for {service_name} in {path}: {port}")


def main() -> None:
    args = [Path(arg) for arg in sys.argv[1:]]
    if not args:
        raise SystemExit("Usage: check-compose-safety.py <compose.yml> [compose.yml ...]")

    backends: set[str] = set()
    for path in args:
        if not path.is_file():
            raise SystemExit(f"FAIL missing Compose file: {path}")
        data, backend = load_compose(path)
        check(path, data)
        backends.add(backend)

    detail = " + ".join(sorted(backends))
    print(f"PASS loopback bindings and internal networks ({detail}): {len(args)} lab(s)")


if __name__ == "__main__":
    main()
