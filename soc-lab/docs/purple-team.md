# Purple-team walkthrough

## Seed MISP
Create an event, add attribute `ip-dst` = `198.51.100.42` with the IDS flag on, then **publish**.

## Run
On a lab Linux VM whose traffic the sensor can see:
`SOC_LAB_AUTHORIZED=I_OWN_THIS_LAB bash simulate_attack.sh --yes`

A VM's traffic is visible only if it passes the capture interface (host itself, bridged with port mirroring, or routed through the host).

## Verify

| Step | Where | Expected |
|---|---|---|
| FIM | Wazuh | file added in /etc/cron.d (needs the agent snippet) |
| IDS | Wazuh | Suricata alerts for the test signature and sid 1000001 |
| Brute force | Wazuh | sshd invalid user alerts (needs sshd running) |
| Intel | Wazuh | rule 100502 |
| Ticket | TheHive | alert from the level 12 match |

Suricata alerts are low level in Wazuh, so they do not create TheHive alerts by themselves.

## Investigate
1. Import the TheHive alert into a case.
2. In Velociraptor collect `Linux.Sys.Pslist` and `Linux.Sys.Crontab`; attach results.
3. Open `pcaps/capture.pcap*` in Wireshark: `ip.addr == 198.51.100.42`

## Active response
`SOC_LAB_ACTIVE_RESPONSE=I_UNDERSTAND_THE_RISK bash scripts/configure-wazuh.sh --active-response`
blocks MISP-matched IPs for 600 s **on the agent that reported the event**.
Events from the central sensor belong to the manager, so the block lands in the manager container and does not protect endpoints.
To test real blocking, run Suricata on the endpoint and uncomment the `localfile` block in the agent snippet.
Check with `sudo iptables -L -n` and `/var/ossec/logs/active-responses.log`.

## Cleanup
`sudo rm -f /etc/cron.d/soc_lab_test`
