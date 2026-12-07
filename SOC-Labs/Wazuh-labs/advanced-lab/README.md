# Wazuh Advanced Lab

An advanced Wazuh `v4.14.7` detection engineering, SOAR webhook integration, and automated active-response lab building on [beginner-lab](../beginner-lab/README.md) and [intermediate-lab](../intermediate-lab/README.md).

## Architecture

- **Wazuh Indexer, Manager, and Dashboard (`v4.14.7`)**: Core SIEM stack bound strictly to `127.0.0.1`.
- **`wazuh-adv-target`**: Ubuntu `22.04` endpoint running `nginx`, `sshd`, `rsyslogd`, `suricata`, `iptables`, and the Wazuh agent.
- **`wazuh-adv-soar`**: Internal Python SOAR webhook receiver (`http://wazuh-adv-soar:8080/alerts`, zero host ports published) that validates bearer tokens and records incoming Level 10+ alerts to `/data/webhooks.jsonl`.

## Requirements

- Docker Engine or Docker Desktop (`6 GB+` RAM, Docker Compose v2)
- Linux host: `setup.sh` sets `vm.max_map_count=262144` (requires `sudo`)
- Stop other Wazuh labs before running this lab so ports `443`, `1514`, `1515`, `9200`, and `55000` are free.

## Setup & Deployment

```sh
cd SOC-Labs/Wazuh-labs/advanced-lab
bash scripts/validate.sh
bash scripts/setup.sh
bash scripts/up.sh
```

1. Open `https://127.0.0.1` (`admin` / `WAZUH_ADMIN_PASSWORD` from `.env`).
2. Under **Endpoints -> Deploy new agent**, enroll `wazuh-adv-target` (selecting `DEB amd64` or `arm64`, server `wazuh.manager`), and start `/var/ossec/bin/wazuh-control start` inside `wazuh-adv-target`.
3. Install CDB IOC lists (`ioc-ips`, `ioc-hashes`), custom rules (`100300`–`100320`), `custom-webhook.py`, and target monitoring:
   ```sh
   bash scripts/configure-lab.sh
   ```
   To also enable the optional 300-second `firewall-drop` active response on rule `100311`:
   ```sh
   WAZUH_ADV_ACTIVE_RESPONSE=I_UNDERSTAND_THE_RISK bash scripts/configure-lab.sh --active-response
   ```
4. Follow [exercises/README.md](exercises/README.md) to run the advanced exercises and inspect SOAR webhook payloads and active response logs.

## Stop the Lab

```sh
bash scripts/down.sh
```

Next tier: [Enterprise SOC Stack (soc-stack-lab)](../../soc-stack-lab/README.md).
