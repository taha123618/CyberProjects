# Enterprise SOC Detection, Tuning & mTLS SOAR Exercises

Complete [README.md](../README.md) setup, enroll your endpoints with `WAZUH_REGISTRATION_PASSWORD`, and run `bash scripts/configure-lab.sh` before starting.

## Rule Coverage & False-Positive Suppression (`100400`–`100439`)

| Platform / Scope | Artifact | Rule IDs | MITRE ATT&CK |
|---|---|---|---|
| Linux `auditd` & FIM | [enterprise_rules.xml](../wazuh/rules/enterprise_rules.xml) + [99-enterprise-soc.rules](../endpoints/linux/99-enterprise-soc.rules) | `100400`–`100404` (`100409` tunes `/tmp/.X11-unix/X\d+` generic FIM only, preserving `100403`) | `T1059.004`, `T1003.008`, `T1548.003`, `T1204` |
| Network / Suricata / Nginx | [enterprise_rules.xml](../wazuh/rules/enterprise_rules.xml) + [ioc-ips](../wazuh/lists/ioc-ips) | `100410`–`100412` | `T1071`, `T1110`, `T1190` |
| Windows Sysmon & PowerShell | [enterprise_rules.xml](../wazuh/rules/enterprise_rules.xml) + [install-sysmon-enterprise.ps1](../endpoints/windows/install-sysmon-enterprise.ps1) | `100420`–`100426` (`100429` tuning) | `T1003.001`, `T1059.001`, `T1218`, `T1547.001`, `T1053.005`, `T1071` |
| macOS Unified Log & FIM | [enterprise_rules.xml](../wazuh/rules/enterprise_rules.xml) + [configure-macos-enterprise.sh](../endpoints/macos/configure-macos-enterprise.sh) | `100430`–`100434` (`100434` correlates `100432`; `100439` tuning) | `T1059.002`, `T1543.001`, `T1110`, `T1548.003` |

## Automated Container Track (`wazuh-ent-redteam` -> `wazuh-ent-target`)

```sh
WAZUH_ENT_AUTHORIZED=I_OWN_THIS_LAB bash scripts/run-exercises.sh --yes
bash scripts/run-exercises.sh --cleanup
```

Inspect mTLS-delivered Level `10+` alerts in `wazuh-ent-soar`:

```sh
docker exec wazuh-ent-soar cat /data/webhooks.jsonl
```

## Optional Native Windows & macOS Tracks

- **Windows (Elevated PowerShell after running [install-sysmon-enterprise.ps1](../endpoints/windows/install-sysmon-enterprise.ps1))**:

  ```powershell
  $env:WAZUH_ENT_AUTHORIZED = "I_OWN_THIS_LAB"
  .\endpoints\windows\run-enterprise-exercises.ps1
  .\endpoints\windows\run-enterprise-exercises.ps1 -Cleanup
  ```

- **macOS (Docker host after enrolling to `127.0.0.1` and running [configure-macos-enterprise.sh](../endpoints/macos/configure-macos-enterprise.sh))**:

  ```sh
  WAZUH_ENT_AUTHORIZED=I_OWN_THIS_LAB bash endpoints/macos/run-macos-exercises.sh --yes
  bash endpoints/macos/run-macos-exercises.sh --cleanup
  ```
