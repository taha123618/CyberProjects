# Kibana dashboard

`soc-filebeat` ships Suricata (`/suricata/eve.json`) and Wazuh (`/wazuh-logs/alerts/alerts.json`) NDJSON logs into `soc-elasticsearch` ([`elastic/filebeat.yml`](../elastic/filebeat.yml)) using daily indices `soc-%{[fields.source]}-%{+yyyy.MM.dd}` (`soc-wazuh-*` and `soc-suricata-*`).

## 1. Create Data Views

1. Open Kibana at `http://localhost:5601` and log in as `elastic` using `ELASTIC_PASSWORD` from `SOC-Labs/soc-stack-lab/.env`.
2. Go to **Stack Management -> Data Views** and create two Data Views, both with timestamp field **`@timestamp`**:
   - **`soc-wazuh-*`** (Wazuh alerts and MISP enrichment events)
   - **`soc-suricata-*`** (Suricata network IDS events)

## 2. 4-panel Lens dashboard blueprint

Create a new Dashboard in Kibana (**Analytics -> Dashboard -> Create visualization**) using **`soc-wazuh-*`** (and optionally `soc-suricata-*` for network source pivots):

| Panel | Lens visualization type | Configuration / Fields |
|---|---|---|
| **Alert Severity Timeline** | Stacked bar | Horizontal axis: `@timestamp` (date histogram); Vertical axis: `Count`; Breakdown by: `wazuh.rule.level` |
| **MITRE ATT&CK Tactics Breakdown** | Treemap (or Donut) | Group by: `wazuh.rule.mitre.tactic.keyword` (metric: `Count`) |
| **Top Targeted Hosts & Source IPs** | Table | Rows: `wazuh.agent.name.keyword`, `wazuh.data.srcip.keyword` (metric: `Count`, sorted descending; add `suricata.src_ip.keyword` in a `soc-suricata-*` lens if desired) |
| **Active Response & MISP Hits** | Metric | Metric: `Count`; KQL filter: `wazuh.rule.id: ("100500" or "100501" or "100502" or "651")` |

Note: `filebeat.yml` nests raw events under `wazuh.*` and `suricata.*` rather than mapping them to Elastic Common Schema (ECS). Elastic Security's prebuilt ECS detection rules expect ECS-mapped fields, so these indices are intended for custom Kibana Lens dashboards and threat hunting.
