# Intermediate Detection Exercises

Complete [README.md](../README.md) setup, enroll both `wazuh-interm-web` and `wazuh-interm-sensor`, and run `bash scripts/configure-lab.sh` before starting.

## Custom Rules & CDB List Installed by `configure-lab.sh`

| Artifact | Purpose | Rules / IDs | MITRE ATT&CK |
|---|---|---|---|
| [intermediate_rules.xml](../wazuh/rules/intermediate_rules.xml) | Nginx path traversal, SQLi, scanner UA, web-shell URI probes | `100200`–`100203` | `T1190`, `T1595.002`, `T1505.003` |
| [intermediate_rules.xml](../wazuh/rules/intermediate_rules.xml) | Real-time `/var/www/html` script drop & `/etc/cron.d` persistence | `100210`–`100211` | `T1505.003`, `T1053.003` |
| [malicious-ips](../wazuh/lists/malicious-ips) + [manager-cdb.xml](../wazuh/config/manager-cdb.xml) | CDB lookup (`198.51.100.42`, `203.0.113.77`) on Suricata & SSH alerts | `100220`–`100221` | `T1071`, `T1110` |
| [intermediate_rules.xml](../wazuh/rules/intermediate_rules.xml) + [install-sysmon.ps1](../endpoints/windows/install-sysmon.ps1) | Windows Sysmon encoded PowerShell (`61603`), `Run`/`RunOnce` persistence (`61615`), Sysmon CDB IP match (`61605`) | `100230`–`100232` | `T1059.001`, `T1547.001`, `T1071` |
| [intermediate_rules.xml](../wazuh/rules/intermediate_rules.xml) + [configure-macos-agent.sh](../endpoints/macos/configure-macos-agent.sh) | macOS LaunchAgent/LaunchDaemon `.plist` FIM, `/etc/sudoers` FIM, local auth failure (`100243`) & burst (`100242`, `if_matched_sid`) | `100240`–`100243` | `T1543.001`, `T1548.003`, `T1110` |

## Run All Exercises

From `SOC-Labs/Wazuh-labs/intermediate-lab/` (authorized lab environment only):

```sh
WAZUH_INTERM_AUTHORIZED=I_OWN_THIS_LAB bash scripts/run-exercises.sh --yes
```

### What Each Exercise Validates

1. **Exercise 1 — Web App Probing (`wazuh-interm-sensor` -> `wazuh-interm-web`)**:
   - Sends path traversal (`/../../etc/passwd`), SQLi (`UNION SELECT`), `sqlmap/1.7` scanner User-Agent, and `/shell.php?cmd=id` requests to `nginx`.
   - Verify rules `100200`–`100203` for agent `wazuh-interm-web` in Wazuh Threat Hunting.
2. **Exercise 2 — Webroot & Persistence FIM**:
   - Drops a benign PHP comment file `/var/www/html/interm-webshell-test.php` on `wazuh-interm-web` and `/etc/cron.d/wazuh_interm_test` on `wazuh-interm-sensor`.
   - Verify real-time FIM rules `100210` (Level 12) and `100211` (Level 10).
3. **Exercise 3 — CDB Threat Intel & Multi-Stage Correlation**:
   - Triggers Suricata rules `sid:1001001` (`198.51.100.42`), `sid:1001002` (`203.0.113.77`), and `sid:1001003`, plus 10 failed SSH logins on `wazuh-interm-sensor`.
   - Verify CDB enrichment rule `100220` (Level 12) and SSH brute-force rule `5712` (Level 10).

## Cleanup

Remove the temporary FIM markers after inspecting alerts:

```sh
bash scripts/run-exercises.sh --cleanup
```

## Optional Cross-Platform Tracks (Windows & macOS)

- **Windows (Elevated PowerShell after enrolling and running [install-sysmon.ps1](../endpoints/windows/install-sysmon.ps1))**:

  ```powershell
  $env:WAZUH_INTERM_AUTHORIZED = "I_OWN_THIS_LAB"
  .\endpoints\windows\run-windows-exercises.ps1
  .\endpoints\windows\run-windows-exercises.ps1 -Cleanup
  ```

  Verifies encoded PowerShell (`100230`), `HKCU\...\Run\WazuhIntermLabTest` (`100231`), and Sysmon NetworkConnect CDB match to `198.51.100.42` (`100232`).
- **macOS (Docker host after enrolling to `127.0.0.1` and running [configure-macos-agent.sh](../endpoints/macos/configure-macos-agent.sh))**:

  ```sh
  WAZUH_INTERM_AUTHORIZED=I_OWN_THIS_LAB bash endpoints/macos/run-macos-exercises.sh --yes
  bash endpoints/macos/run-macos-exercises.sh --cleanup
  ```

  Verifies `~/Library/LaunchAgents/com.wazuh.interm.labtest.plist` (`RunAtLoad=false`) FIM (`100240`), local auth failure correlation (`100243` -> `100242`), and harmless `198.51.100.42` curl probe.
