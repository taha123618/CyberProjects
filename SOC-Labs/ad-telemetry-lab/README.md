# Active Directory Telemetry Lab (Sysmon, WEF & OpenSearch Pipeline)

> **Authorized Local Use Only:** All telemetry collectors bind strictly to `127.0.0.1`. Deploy the included Sysmon and Windows Event Forwarding (WEF) XML policies only on isolated lab VMs you own.

## Purpose and Learning Objectives

Active Directory detection engineering depends on high-signal Windows Security, ADCS, and Sysmon telemetry. This lab provides production-inspired Sysmon and WEF XML baselines alongside a containerized Fluent Bit + OpenSearch + OpenSearch Dashboards telemetry pipeline and a deterministic AD attack-telemetry replay tool.

- Instrument lab Windows Domain Controllers and workstations with Sysmon (`config/sysmon-ad-config.xml`) and source-initiated WEF (`config/wef-ad-subscription.xml`).
- Ingest structured Windows Security (`4624`, `4625`, `4688`, `4768`, `4769`, `4776`, `4886`, `4887`) and Sysmon (`1`, `3`, `10`, `11`, `13`) events into OpenSearch via Fluent Bit.
- Detect Kerberoasting (`T1558.003`), AS-REP Roasting (`T1558.004`), ADCS ESC1 SAN impersonation (`T1649`), LSASS credential access (`T1003.001`), and WinRM lateral movement (`T1021.006`).

## Architecture

```mermaid
flowchart LR
  WIN["Windows Lab DC / WS (Sysmon + WEF) or Replay Script"] -->|"HTTP JSON (127.0.0.1:15985)"| FB["Fluent Bit Collector"]
  FB -->|"ad_internal (internal: true)"| OS["OpenSearch 2.18 (:19202)"]
  OS -->|"ad_internal"| DASH["OpenSearch Dashboards (:15602)"]
```

## Prerequisites and Hardware Sizing

- **Minimum (Docker telemetry & synthetic replay):** 2 CPU cores, 3 GB RAM, 6 GB disk, Docker Compose v2.
- **Recommended (paired with Windows AD VM range):** 6+ CPU cores, 16 GB RAM.

## Port Map and Credentials

| Service | Host Binding | Container Port | Notes |
| --- | --- | --- | --- |
| OpenSearch Dashboards | `127.0.0.1:15602` | `5601/tcp` | Loopback-only lab analytics UI |
| OpenSearch REST API | `127.0.0.1:19202` | `9200/tcp` | Index `ad-telemetry-events` |
| Fluent Bit HTTP Collector | `127.0.0.1:15985` | `8888/tcp` | Receives JSON events from WEF/Winlogbeat or replay scripts |

| Component | Authentication | Notes |
| --- | --- | --- |
| Local Loopback Stack | Security plugin disabled strictly on `127.0.0.1` local lab | Enable TLS + RBAC before any non-loopback deployment |

## Quick Start

```sh
cd SOC-Labs/ad-telemetry-lab
make setup
make up
make test
```

Open `http://127.0.0.1:15602`, create index pattern `ad-telemetry-events`, and inspect the ingested Kerberoasting, AS-REP Roasting, ADCS ESC1, LSASS, and WinRM events.

## Guided Exercises (Beginner to Advanced)

1. **Beginner — Offline & Live Telemetry Replay:** Run `python3 scripts/replay_ad_telemetry.py` offline, then run `make test` to push all 5 synthetic AD attack scenarios through Fluent Bit into OpenSearch.
2. **Intermediate — Sysmon & WEF Policy Review:** Inspect `config/sysmon-ad-config.xml` and `config/wef-ad-subscription.xml` to trace how `EventID=4769` (RC4 `0x17`), `EventID=4886` (ADCS requests), and `Sysmon EventID=10` (LSASS) are collected without overwhelming disk budgets.
3. **Advanced — Purple-Team Integration:** Pair this lab with `Penetration-Testing-Labs/ad-attack-path-lab` and forward its simulated ADCS/Kerberoasting telemetry into `http://127.0.0.1:15985` to validate your OpenSearch dashboards and Sigma detections.

## MITRE ATT&CK Mapping

| Technique | Windows / Sysmon Event ID | Detection Signal |
| --- | --- | --- |
| `T1558.003` — Kerberoasting | Security `4769` | Service SPN TGS request with RC4 (`0x17`) encryption |
| `T1558.004` — AS-REP Roasting | Security `4768` | TGT request with `PreAuthType=0` |
| `T1649` — Steal or Forge Auth Certificates | Security `4886` / `4887` | Enrollment requesting privileged SAN (`upn=administrator`) |
| `T1003.001` — LSASS Memory | Sysmon `10` | Non-system binary opening handle to `lsass.exe` |
| `T1021.006` — Windows Remote Management | Sysmon `3` | PowerShell outbound connection to TCP `5985` |

## Detection and Remediation Notes

- Enforce AES-only Kerberos encryption (`msDS-SupportedEncryptionTypes`), migrate service accounts to gMSAs, disable `CT_FLAG_ENROLLEE_SUPPLIES_SUBJECT` on ADCS templates, and enable Credential Guard / PPL (`RunAsPPL`) to block LSASS dumping.

## Troubleshooting

- **OpenSearch fails on Linux:** Ensure `vm.max_map_count >= 262144`.
- **Check logs:** `make logs`.

## Teardown

```sh
make down
make reset
```

## References & Further Learning

- [OpenSearch Dashboards](https://opensearch.org/docs/latest/dashboards/)
- [Fluent Bit Documentation](https://docs.fluentbit.io/)
- [Windows Advanced Security Audit Policy](https://learn.microsoft.com/en-us/windows/security/threat-protection/auditing/advanced-security-audit-policy-settings)
