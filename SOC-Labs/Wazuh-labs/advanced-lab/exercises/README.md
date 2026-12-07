# Advanced Detection, SOAR Webhook & Active Response Exercises

Complete [README.md](../README.md) setup, enroll `wazuh-adv-target`, and run `bash scripts/configure-lab.sh` (optionally with `--active-response`) before running these exercises.

## Detection & Response Components Installed by `configure-lab.sh`

| Artifact | Purpose | Rules / Trigger | MITRE ATT&CK |
|---|---|---|---|
| [advanced_rules.xml](../wazuh/rules/advanced_rules.xml) + [ioc-hashes](../wazuh/lists/ioc-hashes) | Volatile `/tmp`/`/dev/shm` drop & CDB SHA-256 hash IOC match | `100300` (L10), `100301` (L14) | `T1059.004`, `T1204` |
| [advanced_rules.xml](../wazuh/rules/advanced_rules.xml) + [ioc-ips](../wazuh/lists/ioc-ips) | Suricata CDB threat-intel IP match (`198.51.100.42`, `203.0.113.99`) | `100310` (L12) | `T1071` |
| [advanced_rules.xml](../wazuh/rules/advanced_rules.xml) | High-confidence SSH brute-force burst (`frequency="5"` in `60s`) & web RCE probe | `100311` (L12), `100320` (L13) | `T1110`, `T1190` |
| [custom-webhook.py](../wazuh/integrations/custom-webhook.py) + [manager-advanced.xml.tpl](../wazuh/config/manager-advanced.xml.tpl) | Forwards Level `10+` alerts via Bearer-authenticated JSON POST to `wazuh-adv-soar` | `<level>10</level>` | — |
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
   - Sends `http://wazuh-adv-target/?cmd=/bin/sh` from `wazuh-adv-soar` (`rule 100320`, Level 13) and triggers Suricata rules `sid:1002001`–`1002003` -> CDB rule `100310` (Level 12).
3. **Exercise 3 — Multi-Container SSH Burst, SOAR Webhook & Active Response**:
   - Sends 10 failed SSH attempts from `wazuh-adv-soar` -> `wazuh-adv-target`, triggering rule `100311` (Level 12).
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
