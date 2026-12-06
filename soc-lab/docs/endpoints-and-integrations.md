# Endpoint enrollment and integrations

Complete the [Docker deployment](./docker-setup.md) first. Use only endpoints
you own or are authorized to administer, preferably isolated lab VMs.

## Wazuh agents

### Linux

1. In the Wazuh dashboard, open **Deploy new agent** and choose the Linux
   distribution and architecture.
2. Follow the generated commands to install and register the agent with this
   lab's Wazuh manager. Use the manager address reachable from the VM; do not
   use `localhost` for a remote VM.
3. Add the contents of [`linux-agent-snippet.xml`](../endpoints/linux-agent-snippet.xml)
   inside the agent's existing `<ossec_config>` element. Do not append a
   second XML root element. The snippet enables real-time monitoring of
   `/etc/cron.d`.
4. Restart the Wazuh agent service using the command for the endpoint's
   distribution, then confirm the agent is **Active** in Wazuh.

The optional Suricata `localfile` section in that snippet applies only if
Suricata runs on the endpoint and the endpoint should report those events
directly. The central Docker Suricata feed is already mounted into the Wazuh
manager by the Compose override.

### Windows and Sysmon

1. Install and register the Wazuh Windows agent first, following the Wazuh
   dashboard's **Deploy new agent** instructions.
2. Run PowerShell as Administrator and execute
   [`install-sysmon.ps1`](../endpoints/install-sysmon.ps1).
3. The script installs Sysmon, adds the Sysmon Operational event channel to
   the existing Wazuh agent XML configuration if it is not already present,
   backs up the original configuration, and restarts the agent.
4. Confirm the Wazuh agent is active and Sysmon events arrive before relying
   on the local detection rules.

The custom Wazuh rules in `wazuh/rules/local_rules.xml` include suspicious
PowerShell and LSASS access detections. The Sysmon configuration may not enable
Process Access (event 10) by default; the LSASS rule requires that telemetry.
Review and configure Sysmon collection deliberately before expecting that
rule to fire.

## Velociraptor clients

1. Open the Velociraptor GUI at `https://localhost:8889` from the Docker host.
2. Use the server's client deployment/package workflow to generate or download
   a client package and configuration for the target operating system.
3. Ensure the client configuration's server URL uses the Docker host address
   in `.env` (`DOCKER_HOST_IP`) and is reachable from the endpoint. Do not
   distribute the server configuration or administrator credentials.
4. Install the generated client package on the authorized Linux or Windows
   endpoint using the service-install instructions supplied by that
   Velociraptor version.
5. Confirm the client appears online in the Velociraptor GUI before attempting
   collection.

The application exposes the client frontend on port 8000 and the GUI on
localhost port 8889. Restrict access to the GUI and do not expose it directly
to the public internet.

## Wazuh integrations and rules

The custom Wazuh integration scripts, MISP rules, and Sysmon rules are already
in the repository. Activate them after the Wazuh, MISP, and TheHive services
are running:

1. Create a MISP Auth key and a TheHive API key for an analyst account.
2. Put them in `.env` as `MISP_API_KEY` and `THEHIVE_API_KEY`.
3. From the repository root, run:

   ```sh
   bash scripts/configure-wazuh.sh
   ```

This installs the scripts and rules in the running Wazuh manager and updates
the manager configuration for Suricata ingestion, MISP enrichment, and
TheHive alert forwarding. MISP matches are emitted as Wazuh events and
classified by rules `100500`-`100502`; IP matches at rule `100502` can trigger
the optional active response.

To also enable the 600-second `firewall-drop` response, run:

```sh
SOC_LAB_ACTIVE_RESPONSE=I_UNDERSTAND_THE_RISK bash scripts/configure-wazuh.sh --active-response
```

By default, the response runs on the agent associated with the matching event.
An event reported only by the central sensor can result in a block on the
manager container, not the originating network endpoint. Validate the
response location and test in an isolated lab before enabling it.

## Safe lab verification

For the scoped detection walkthrough, see
[`purple-team.md`](./purple-team.md). Copy the repository's
[`simulate_attack.sh`](../scripts/simulate_attack.sh) to an authorized Linux
lab endpoint that has a Wazuh agent. The script requires the explicit
`--yes` argument and creates only a comment marker under `/etc/cron.d`; it
does not install a scheduled payload. Remove the marker after the test as
described in the walkthrough.

Some expected detections depend on conditions such as the SSH service being
available, traffic traversing the sensor interface, and the MISP test
indicator being published. A static script/configuration check is not proof
that these runtime integrations work.
