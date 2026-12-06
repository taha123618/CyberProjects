# Kibana dashboard
1. Stack Management, Data Views: create `soc-wazuh-*` and `soc-suricata-*` with time field `@timestamp`.
2. Build in Lens from `soc-wazuh-*`:

| Panel | Type | Fields |
|---|---|---|
| Severity timeline | stacked bar | @timestamp, breakdown `wazuh.rule.level` |
| ATT&CK tactics | treemap | `wazuh.rule.mitre.tactic.keyword` |
| Top hosts and IPs | table | `wazuh.agent.name.keyword`, `wazuh.data.srcip.keyword` |
| Intel hits and blocks | metric | filter `wazuh.rule.id: ("100501" or "100502" or "651")` |

Elastic Security's prebuilt detections expect ECS-mapped data, so these custom indices are for dashboards and hunting.
