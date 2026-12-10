# Wazuh Lab Target

The target container is an Ubuntu 22.04 endpoint and Suricata sensor. It joins
Wazuh's external Compose network (`single-node_default`) and does not publish host ports. This project
is separate from [soc-stack-lab](../../../soc-stack-lab/README.md).

## Start

Start Wazuh and then the target:

```bash
bash scripts/up.sh wazuh
bash scripts/up.sh target
```

## Enroll the Wazuh agent

Open `https://127.0.0.1:<dashboard-port>` and use **Endpoints > Deploy new
agent**. Choose the Linux package matching the target architecture (amd64 or
arm64) and enter `wazuh.manager` as the server address. Run the generated
installation command inside the target shell:

```bash
docker exec -it wazuh-lab-target bash
```

Start the agent after installation:

```bash
/var/ossec/bin/wazuh-control start
```

## Configure monitoring

After enrollment, run this from the `SOC-Labs/Wazuh-labs/beginner-lab/` directory to configure `/etc`
FIM (`<directories check_all="yes" realtime="yes">/etc</directories>`), SSH authentication logs, and Suricata `eve.json` ingestion:

```bash
bash scripts/configure-target-agent.sh
```

The command performs a comment-aware surgical update of `/var/ossec/etc/ossec.conf` (preserving existing comments and Wazuh XML syntax), writes a `.conf.bak` backup on first run, validates the config with `wazuh-agentd -t`, and restarts the agent idempotently.
The target writes Suricata events to `/var/log/suricata/eve.json` (using `/etc/suricata/wazuh-lab.rules` `sid:1000002`–`1000004` alongside any installed Suricata rules) and SSH logs
to `/var/log/auth.log`. On subsequent container restarts, `wazuh-lab-bootstrap` automatically starts `/var/ossec/bin/wazuh-control` if the agent is already installed.

## Exercises

The exercise generates a FIM marker (`/etc/wazuh-lab-fim-test`), sends ten failed SSH attempts to the
target's local SSH service, and requests `http://testmynids.org/uid/index.html`. The HTTP step
needs DNS and outbound access; if it fails, check those before expecting a
Suricata event. Run only in this lab, which you own or are authorized to test:

```bash
docker exec wazuh-lab-target \
  bash -lc 'WAZUH_LAB_AUTHORIZED=I_OWN_THIS_LAB /usr/local/bin/wazuh-lab-exercises'
```

Remove the FIM marker after reviewing the resulting alert:

```bash
docker exec wazuh-lab-target rm -f /etc/wazuh-lab-fim-test
```
