# Purple-team walkthrough

This walkthrough validates the full detection-to-response pipeline using [`SOC-Labs/soc-stack-lab/scripts/simulate_attack.sh`](../scripts/simulate_attack.sh) on an authorized Linux lab VM.

## Prerequisites

1. Stack deployed and Wazuh configured (`cd SOC-Labs/soc-stack-lab && bash scripts/configure-wazuh.sh`).
2. Linux lab VM enrolled in Wazuh with [`linux-agent-snippet.xml`](../endpoints/linux-agent-snippet.xml) applied and enrolled in Velociraptor.
3. The VM's traffic passes `CAPTURE_IFACE` on the Docker host (host itself, bridged with port mirroring, or routed through the host).

## 1. Seed MISP

1. Open MISP at `https://localhost:8443`.
2. Create a new event, add an attribute with category **Network activity**, type **`ip-dst`**, value **`198.51.100.42`**, and enable the **IDS** (`to_ids`) flag.
3. **Publish** the event (`custom-misp.py` queries only `"published": true, "to_ids": true` attributes).

## 2. Run `simulate_attack.sh`

Copy `SOC-Labs/soc-stack-lab/scripts/simulate_attack.sh` to the Linux lab VM and execute:

```sh
SOC_LAB_AUTHORIZED=I_OWN_THIS_LAB bash simulate_attack.sh --yes
```

The script runs four benign checks:

1. `[1/4]` FIM: creates `/etc/cron.d/soc_lab_test` containing only a comment (`# SOC lab test marker`).
2. `[2/4]` Suricata test signature: `curl -s -m 5 -A "soc-lab-nids-test" http://testmynids.org/uid/index.html`.
3. `[3/4]` MISP test IP: `curl -s -m 3 http://198.51.100.42/` (RFC 5737 documentation IP).
4. `[4/4]` Brute force: 10 failed `ssh` attempts to `invalid_user@localhost`.

## 3. SOC analyst walkthrough

### Stage 1: Detect (Wazuh & Suricata)

| Test step | Where to check | Expected detection |
|---|---|---|
| `[1/4]` FIM | Wazuh Dashboard (`https://localhost`) | `syscheck` alert for `/etc/cron.d/soc_lab_test` added (requires `linux-agent-snippet.xml`) |
| `[2/4]` IDS | Wazuh & `SOC-Labs/soc-stack-lab/suricata/logs/eve.json` | Suricata alert `sid:1000002` (`LAB NIDS exercise HTTP test signature` from `suricata/local.rules`, or ET `testmynids.org` rule if enabled) |
| `[3/4]` IDS | Wazuh & `suricata/logs/eve.json` | Custom Suricata rule `sid:1000001` (`LAB purple-team test IP contacted` from `suricata/local.rules`) |
| `[4/4]` Brute force | Wazuh Dashboard | `sshd` invalid user / authentication failure alerts (requires `sshd` running on the VM) |

### Stage 2: Enrich (Wazuh -> MISP)

- When Suricata logs the connection to `198.51.100.42` in `eve.json`, Wazuh runs [`custom-misp.py`](../wazuh/integrations/custom-misp.py) (triggered on group `suricata,syscheck,sysmon_event3,`).
- MISP returns the published `ip-dst` attribute, `custom-misp.py` injects the match into `/var/ossec/queue/sockets/queue`, and [`local_rules.xml`](../wazuh/rules/local_rules.xml) fires rule **`100500`** followed by **`100502`** (level 12, `Known malicious IP 198.51.100.42`, MITRE `T1071`).

### Stage 3: Triage (TheHive & Kibana)

- [`integrations.xml.tpl`](../wazuh/config/integrations.xml.tpl) forwards alerts at level `10+` to TheHive (`custom-thehive.py`). Low-level Suricata alerts do not create TheHive alerts on their own, but level 12 rule `100502` (and level 10+ FIM/SSH alerts) creates a TheHive alert at `http://localhost:9000` with severity `4` (`level >= 12`) and observable `198.51.100.42`.
- Open TheHive (`http://localhost:9000`), review the alert, and import it into a new case.
- Optionally pivot to Kibana (`http://localhost:5601`) using the [Kibana dashboard guide](./kibana-dashboard.md) to inspect the alert severity timeline and MISP/active-response hits.

### Stage 4: Live Forensics & PCAP (Velociraptor & Wireshark)

1. Open Velociraptor (`https://localhost:8889`), select the Linux lab VM, and collect **`Linux.Sys.Pslist`** and **`Linux.Sys.Crontab`**. Attach the collected evidence to the TheHive case.
2. Open the host PCAP ring buffer `SOC-Labs/soc-stack-lab/pcaps/capture.pcap*` in Wireshark and isolate the test IP with `ip.addr == 198.51.100.42` (see [Wireshark display filters](./wireshark.md)).
3. Record findings using the [incident report template](./incident-report-template.md).

## Optional: Active response verification

From `SOC-Labs/soc-stack-lab/`, enable [`active-response.xml`](../wazuh/config/active-response.xml):

```sh
SOC_LAB_ACTIVE_RESPONSE=I_UNDERSTAND_THE_RISK bash scripts/configure-wazuh.sh --active-response
```

This runs `firewall-drop` for `600` seconds on rule `100502` with `<location>local</location>` (on the agent that reported the event):

- Events from the central Docker Suricata container belong to the Wazuh manager (`000`), so the block is applied inside the manager container and does not protect endpoints.
- To test blocking on the endpoint itself, run Suricata on the endpoint and uncomment the `/var/log/suricata/eve.json` `<localfile>` block in [`linux-agent-snippet.xml`](../endpoints/linux-agent-snippet.xml).
- Verify active response execution with `sudo iptables -L -n` and `/var/ossec/logs/active-responses.log`.

## 4. Cleanup

On the Linux lab VM:

```sh
sudo rm -f /etc/cron.d/soc_lab_test
```

Close the test case in TheHive (and wait 600 s or remove the temporary `iptables` drop rule if active response was tested).
