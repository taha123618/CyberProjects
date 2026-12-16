# Endpoint enrollment and integrations

Complete the [Docker deployment](./docker-setup.md) first. Enroll only endpoints you own or are authorized to administer, preferably isolated lab VMs.

## Wazuh agents

### Linux

1. In the Wazuh dashboard (`https://localhost`), open **Deploy new agent** and select the endpoint's Linux distribution and architecture.
2. Run the generated install and registration commands on the Linux VM. Use the Wazuh manager IP reachable from the VM (do not use `localhost` for a remote VM; if `wazuh/docker-compose.override.yml` restricts ports `1514`/`1515` to `127.0.0.1`, expose them on your lab interface or tunnel via SSH as appropriate for your isolated network).
3. Merge the contents of [`linux-agent-snippet.xml`](../endpoints/linux-agent-snippet.xml) inside the agent's existing `<ossec_config>` block in `/var/ossec/etc/ossec.conf` (do not append a second root `<ossec_config>` element). This enables real-time FIM on `/etc/cron.d`.
4. Restart the agent (`sudo systemctl restart wazuh-agent`) and verify it reports **Active** in Wazuh.

The commented `<localfile>` block in `linux-agent-snippet.xml` (`/var/log/suricata/eve.json`) is only needed when Suricata runs directly on the endpoint (for example, to trigger endpoint-local active response). The central Docker Suricata log directory (`SOC-Labs/soc-stack-lab/suricata/logs`) is already mounted into `wazuh.manager` at `/var/log/suricata` by [`wazuh/docker-compose.override.yml`](../wazuh/docker-compose.override.yml).

### Windows and Sysmon (`eventchannel`)

1. Install and register the Wazuh Windows agent via **Deploy new agent** in the Wazuh dashboard.
2. Open PowerShell as **Administrator** and run [`install-sysmon.ps1`](../endpoints/install-sysmon.ps1):
   - Requires elevation, uses ACL-restricted `%ProgramData%\SysmonLab` (with reparse-point checks), and downloads `https://download.sysinternals.com/files/Sysmon.zip`.
   - Verifies Microsoft Authenticode signature, `Sysinternals Sysmon` product metadata, and version `>= 15.0` (and supports optional `-ExpectedSysmonZipSha256`, `-ExpectedConfigSha256`, and `-RequirePinnedHashes` parameters).
   - Downloads the SwiftOnSecurity configuration from `https://raw.githubusercontent.com/SwiftOnSecurity/sysmon-config/master/sysmonconfig-export.xml` as `%ProgramData%\SysmonLab\sysmonconfig.xml`.
   - Installs Sysmon with `.\Sysmon64.exe -accepteula -i sysmonconfig.xml`.
   - Backs up `C:\Program Files (x86)\ossec-agent\ossec.conf` to `ossec.conf.bak`, surgically inserts `<localfile>` with `<location>Microsoft-Windows-Sysmon/Operational</location>` and `<log_format>eventchannel</log_format>` (preserving comments and avoiding duplicates), and restarts `WazuhSvc`.
3. Confirm the Windows agent is **Active** in Wazuh and Sysmon events arrive before testing Windows detections.

Note on Sysmon Event ID 10 (ProcessAccess): the default SwiftOnSecurity configuration logs little or no ProcessAccess telemetry. To trigger custom LSASS rule `100601`, add an explicit `TargetImage` include rule for `lsass.exe` in `%ProgramData%\SysmonLab\sysmonconfig.xml` and reload Sysmon (`Sysmon64.exe -c sysmonconfig.xml`).

## Velociraptor clients

The Velociraptor server container (`soc-velociraptor`) listens on `127.0.0.1:8889` for the admin GUI and `${DOCKER_HOST_IP}:8000` for client communications (`VELOCIRAPTOR_HOSTNAME=${DOCKER_HOST_IP}` in [`velociraptor/docker-compose.yml`](../velociraptor/docker-compose.yml)).

1. Open the Velociraptor GUI at `https://localhost:8889` and log in as `admin` using `VELOCIRAPTOR_PASSWORD` from `.env`.
2. Generate the client configuration (`client.config.yaml`) and confirm its `Client.server_urls` points to `https://<DOCKER_HOST_IP>:8000/` (replacing `<DOCKER_HOST_IP>` with your Docker host LAN IP from `.env`). Never distribute `server.config.yaml` or admin credentials to endpoints.
3. Deploy the client package onto authorized endpoints:
   - **Linux**: Download the Velociraptor Linux binary or `.deb`/`.rpm` package from the server's client-deployment page (or official release matching `0.77.3`) alongside `client.config.yaml`, then install as a service (for example `sudo ./velociraptor --config client.config.yaml service install` or `dpkg -i` / `rpm -i` for generated packages).
   - **Windows**: Download the generated Windows MSI or `velociraptor.exe` + `client.config.yaml` from the Velociraptor GUI and install from an elevated prompt (`msiexec /i velociraptor-*.msi /quiet` or `velociraptor.exe --config client.config.yaml service install`).
4. Confirm each endpoint appears online in the Velociraptor GUI before running artifact collections.

Do not expose port `8889` to untrusted networks.

## Wazuh integrations, rules, and active response

After Wazuh, MISP, and TheHive are running and `MISP_API_KEY` and `THEHIVE_API_KEY` are set in `SOC-Labs/soc-stack-lab/.env`, install the repository's Wazuh configuration from `SOC-Labs/soc-stack-lab/`:

```sh
cd SOC-Labs/soc-stack-lab
bash scripts/configure-wazuh.sh
```

`configure-wazuh.sh` copies [`custom-misp.py`](../wazuh/integrations/custom-misp.py), [`custom-thehive.py`](../wazuh/integrations/custom-thehive.py), and [`local_rules.xml`](../wazuh/rules/local_rules.xml) into the running `wazuh.manager` container, writes `MISP_API_KEY` and `THEHIVE_API_KEY` into mode-`640` (`root:wazuh`) secret files at `/var/ossec/etc/secrets/misp_api_key` and `/var/ossec/etc/secrets/thehive_api_key`, appends [`integrations.xml.tpl`](../wazuh/config/integrations.xml.tpl) (using `<api_key>read-from-secret-file</api_key>` so no raw API keys are stored in XML) to `vendor/wazuh-docker/single-node/config/wazuh_cluster/wazuh_manager.conf`, validates rules with `/var/ossec/bin/wazuh-analysisd -t`, and restarts `wazuh.manager` before waiting for `wazuh-apid` readiness.

### Data flows configured by `integrations.xml.tpl`

1. **Suricata -> Wazuh (`eve.json`)**: Wazuh reads `/var/log/suricata/eve.json` (`<log_format>json</log_format>`), which maps to `SOC-Labs/soc-stack-lab/suricata/logs/eve.json`.
2. **Wazuh -> MISP (`custom-misp.py`)**: Triggered on alert groups `suricata,syscheck,sysmon_event3,`. Reads the API key from `/var/ossec/etc/secrets/misp_api_key`, extracts file hashes (`syscheck.sha256_after`, `sha1_after`, `md5_after`) and non-private/non-loopback IPs (`win.eventdata.destinationIp`, `srcip`, `src_ip`, `dest_ip`, `dstip` — documentation ranges such as `198.51.100.0/24` are kept for lab testing), queries `POST https://misp-nginx:8443/attributes/restSearch` (`published: true`, `to_ids: true`, matching `misp-nginx` unprivileged internal HTTPS port `8443`) verified against `/etc/ssl/certs/misp.crt`, and sends hits back to `/var/ossec/queue/sockets/queue`. For `ip-*` attributes, it populates `srcip` so active response can act on the IP.
3. **Wazuh -> TheHive (`custom-thehive.py`)**: Triggered on alerts at `<level>10</level>` and above. Reads the Bearer token from `/var/ossec/etc/secrets/thehive_api_key`, posts alerts to `http://soc-thehive:9000/api/v1/alert` (or an HTTPS reverse proxy when `THEHIVE_CA_BUNDLE` / `THEHIVE_REQUIRE_TLS=1` are configured), mapping level `>= 12` to severity `4` and levels `10-11` to severity `3`, with IP (`srcip`, `src_ip`, `dest_ip`, `dstip`, `win.eventdata.destinationIp`) and hash (`sha256_after`, `sha1_after`, `md5_after`) observables and rule tags.

### Custom Wazuh rules (`wazuh/rules/local_rules.xml`)

| Rule ID | Level | Parent / Trigger | Description | MITRE ATT&CK |
|---|---|---|---|---|
| `100500` | 12 | `decoded_as: json`, `integration == "misp"` | Base MISP match (`$(misp.value)` in event `$(misp.event_id)`) | — |
| `100501` | 14 | `if_sid: 100500`, `misp.type` is `sha256\|sha1\|md5` | Known malicious hash | `T1204` |
| `100502` | 12 | `if_sid: 100500`, `misp.type` starts with `ip-` | Known malicious IP | `T1071` |
| `100600` | 12 | `if_sid: 61603`, `powershell.exe`/`pwsh.exe` encoded or `iex`/`downloadstring` | Suspicious or encoded PowerShell execution | `T1059.001` |
| `100601` | 14 | `if_sid: 61612`, `targetImage` `\lsass.exe`, `grantedAccess` `0x1010\|1410\|1438\|143a\|1fffff` | Possible LSASS credential dumping | `T1003.001` |

### Optional active response (`active-response.xml`)

To append [`wazuh/config/active-response.xml`](../wazuh/config/active-response.xml), run:

```sh
SOC_LAB_ACTIVE_RESPONSE=I_UNDERSTAND_THE_RISK bash scripts/configure-wazuh.sh --active-response
```

`active-response.xml` enables:

- `<command>firewall-drop</command>`
- `<location>local</location>`
- `<rules_id>100502</rules_id>`
- `<timeout>600</timeout>`

Active response targets `100502` (IP matches, where `custom-misp.py` supplies `srcip`), not `100500` or `100501`. Because `<location>local</location>` runs on whichever agent reported the event, alerts ingested via the central `wazuh.manager` Suricata feed execute `firewall-drop` inside the manager container rather than on the originating endpoint. Validate in an isolated lab before enabling.

## Safe lab verification

See [`purple-team.md`](./purple-team.md) for the end-to-end test using [`simulate_attack.sh`](../scripts/simulate_attack.sh). The script requires `--yes` and `SOC_LAB_AUTHORIZED=I_OWN_THIS_LAB`, and writes only a harmless comment marker under `/etc/cron.d/soc_lab_test`.

Live detections depend on runtime conditions (running `sshd`, sensor visibility over test traffic, published MISP indicators with `to_ids` enabled, and custom Sysmon Event 10 rules for `100601`). Static checks in `scripts/validate.sh` do not test live containers.
