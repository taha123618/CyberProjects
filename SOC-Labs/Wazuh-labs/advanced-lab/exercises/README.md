# Advanced Detection, SOAR Webhook & Active Response Exercises

Complete [README.md](../README.md) setup, enroll `wazuh-adv-target`, and run `bash scripts/configure-lab.sh` (optionally with `--active-response`) before running these exercises.

## Detection & Response Components Installed by `configure-lab.sh`

| Artifact | Purpose | Rules / Trigger | MITRE ATT&CK |
|---|---|---|---|
| [advanced_rules.xml](../wazuh/rules/advanced_rules.xml) + [ioc-hashes](../wazuh/lists/ioc-hashes) | Volatile `/tmp`/`/dev/shm` drop, Windows `Temp` drop (`100302`), & CDB SHA-256 hash IOC match (`100301`) | `100300` (L10), `100301` (L14), `100302` (L11) | `T1059.004`, `T1204`, `T1059.001` |
| [advanced_rules.xml](../wazuh/rules/advanced_rules.xml) + [ioc-ips](../wazuh/lists/ioc-ips) | Suricata CDB threat-intel IP match (`198.51.100.42`, `203.0.113.99`) | `100310` (L12) | `T1071` |
| [advanced_rules.xml](../wazuh/rules/advanced_rules.xml) | High-confidence SSH brute-force burst (`frequency="5"` in `60s`) & web RCE probe | `100311` (L12), `100320` (L13) | `T1110`, `T1190` |
| [advanced_rules.xml](../wazuh/rules/advanced_rules.xml) + [install-sysmon.ps1](../endpoints/windows/install-sysmon.ps1) | Windows Sysmon LSASS access (`61612`), LOLBins (`61603`), CDB IP (`61605`), `schtasks` (`61603`) | `100330` (L14), `100331`–`100333` (L12) | `T1003.001`, `T1218`, `T1071`, `T1053.005` |
| [advanced_rules.xml](../wazuh/rules/advanced_rules.xml) + [configure-macos-agent.sh](../endpoints/macos/configure-macos-agent.sh) | macOS `/Users/Shared` drops, LaunchAgent/Daemon FIM, auth failure (`100343`) & burst (`100342`, `if_matched_sid`) | `100340` (L11), `100341`–`100342` (L12), `100343` (L5) | `T1059.002`, `T1543.001`, `T1110` |
| [custom-webhook.py](../wazuh/integrations/custom-webhook.py) + [manager-advanced.xml.tpl](../wazuh/config/manager-advanced.xml.tpl) | Forwards Level `10+` alerts over `adv-soar-internal` using mode-`640` `/var/ossec/etc/secrets/soar_token` (`<api_key>read-from-secret-file</api_key>`) | `<level>10</level>` | — |
| [active-response.xml](../wazuh/config/active-response.xml) | Optional `firewall-drop` (`timeout 300`, `location: local`) | `rules_id: 100311` | — |

## Run All Exercises

From `SOC-Labs/Wazuh-labs/advanced-lab/` (authorized lab environment only):

```sh
WAZUH_ADV_AUTHORIZED=I_OWN_THIS_LAB bash scripts/run-exercises.sh --yes
```

### What Each Exercise Validates

1. **Exercise 1 — Volatile Script Drop & SHA-256 CDB IOC Match**:
   - Drops a benign test script `/tmp/adv_ioc_payload.sh` on `wazuh-adv-target` whose SHA-256 matches `ioc-hashes`.
   - Verify rules `100300` and `100301` (Level 14) in Wazuh Threat Hunting.
2. **Exercise 2 — Web Command-Injection Probe & Suricata IOC IP**:
   - Sends `http://wazuh-adv-target/?cmd=/bin/sh` from `wazuh-adv-redteam` (`rule 100320`, Level 13) and triggers Suricata rules `sid:1002001`–`1002003` -> CDB rule `100310` (Level 12).
3. **Exercise 3 — Multi-Container SSH Burst, SOAR Webhook & Active Response**:
   - Sends 10 failed SSH attempts from `wazuh-adv-redteam` -> `wazuh-adv-target`, triggering rule `100311` (Level 12).
   - Inspect SOAR webhook payloads inside `wazuh-adv-soar`:

     ```sh
     docker exec wazuh-adv-soar cat /data/webhooks.jsonl
     ```

   - If `--active-response` was enabled, verify dynamic containment on `wazuh-adv-target`:

     ```sh
     docker exec wazuh-adv-target iptables -L -n
     docker exec wazuh-adv-target tail -n 20 /var/ossec/logs/active-responses.log
     ```

## Cleanup

Remove the temporary IOC test file after reviewing alerts:

```sh
bash scripts/run-exercises.sh --cleanup
```

## Optional Cross-Platform Tracks (Windows & macOS -> SOAR Webhook)

Because every Windows and macOS detection rule (`100301`–`100302`, `100330`–`100333`, `100340`–`100342`) is Level `11–14`, alerts from enrolled Windows or macOS endpoints automatically trigger [custom-webhook.py](../wazuh/integrations/custom-webhook.py) and land in `wazuh-adv-soar` (`/data/webhooks.jsonl`):

- **Windows (Elevated PowerShell after running [install-sysmon.ps1](../endpoints/windows/install-sysmon.ps1))**:

  ```powershell
  $env:WAZUH_ADV_AUTHORIZED = "I_OWN_THIS_LAB"
  .\endpoints\windows\run-windows-exercises.ps1
  .\endpoints\windows\run-windows-exercises.ps1 -Cleanup
  ```

  Verifies `Temp` drop (`100302`), benign CDB SHA-256 hash match (`100301`), `certutil` LOLBin (`100331`), Sysmon NetworkConnect to `198.51.100.42` (`100332`), and `schtasks.exe` persistence (`100333`). Note: rule `100330` (LSASS access, Level 14) is intentionally omitted from automated scripts and kept for manual sysinternals/authorized purple-team testing.
- **macOS (Docker host after enrolling to `127.0.0.1` and running [configure-macos-agent.sh](../endpoints/macos/configure-macos-agent.sh))**:

  ```sh
  WAZUH_ADV_AUTHORIZED=I_OWN_THIS_LAB bash endpoints/macos/run-macos-exercises.sh --yes
  bash endpoints/macos/run-macos-exercises.sh --cleanup
  ```

  Verifies `/tmp/adv_ioc_payload.sh` (`100300`, `100301` L14), `/Users/Shared/adv_lab_drop.sh` (`100340`), `~/Library/LaunchAgents/com.wazuh.adv.labtest.plist` (`100341`), and auth failure burst (`100343` -> `100342`).
