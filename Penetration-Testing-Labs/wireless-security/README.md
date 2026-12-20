# Wireless Security Lab

## Objective

Study Wi-Fi fundamentals, 802.11 enumeration, WPA2/WPA3 security, captive portals, and controlled assessment practices using a private access point.

## Architecture

This lab has no Docker component: 802.11 assessment needs a real radio and monitor mode, so the environment is a physically contained one.

```mermaid
flowchart LR
  subgraph rf["RF-isolated space (no uplink, no external routing)"]
    AP["Lab access point / SoftAP\nhostapd + dnsmasq\nisolated SSID, private range"]
    CL["Synthetic clients\ndisposable test devices"]
    MON["Analyst adapter (monitor mode)\niw inventory + capture"]
  end
  subgraph host["Analyst workstation"]
    AUTH["LAB_WIFI_AUTHORIZED=I_OWN_THIS_LAB\nsetup-softap.sh / audit-wireless.sh"]
    LOG["SSID and encryption inventory\nsynthetic handshake captures"]
  end
  CL -->|"associate to lab SSID only"| AP
  MON -->|"passive observation"| AP
  AUTH -->|"starts AP, lists interfaces"| AP
  MON -->|"writes"| LOG
```

Both scripts hard-stop unless `LAB_WIFI_AUTHORIZED=I_OWN_THIS_LAB` is set and the required adapter, `hostapd`, and `dnsmasq` are present, which makes accidental testing of a production interface unlikely. The AP must never bridge to the home/corporate LAN — disable its uplink so a compromised synthetic client reaches nothing.

## Prerequisites

- Dedicated lab access point or host with controlled SoftAP
- Wireless adapter supporting monitor mode for the lab OS
- Isolated SSID, private address space, and synthetic clients
- 2–4 GB RAM for the analyst VM

## Configuration

- [scripts/audit-wireless.sh](scripts/audit-wireless.sh) — lists local wireless interfaces via `iw dev` (requires `LAB_WIFI_AUTHORIZED=I_OWN_THIS_LAB`).
- [scripts/setup-softap.sh](scripts/setup-softap.sh) — pre-flight check for `hostapd`/`dnsmasq` isolated SoftAP setups (requires `LAB_WIFI_AUTHORIZED=I_OWN_THIS_LAB`).
- [scripts/analyze-capture.py](scripts/analyze-capture.py) + [samples/wifi-audit-telemetry.json](samples/wifi-audit-telemetry.json) — zero-hardware offline 802.11 posture auditor detecting rogue BSSIDs, OPEN/WEP networks, TKIP ciphers, WPS, and missing PMF (802.11w).

## Execution / Workflow

### Option A — Zero-Hardware Offline 802.11 Posture Audit (macOS / Linux)

```sh
cd Penetration-Testing-Labs/wireless-security
python3 scripts/analyze-capture.py samples/wifi-audit-telemetry.json
python3 -m unittest discover -s scripts -p 'test_*.py' -v
```

### Option B — Controlled Host / Dedicated Adapter Audit (Linux)

```sh
cd Penetration-Testing-Labs/wireless-security
LAB_WIFI_AUTHORIZED=I_OWN_THIS_LAB bash scripts/audit-wireless.sh
LAB_WIFI_AUTHORIZED=I_OWN_THIS_LAB bash scripts/setup-softap.sh
```

## Exercises

1. Inventory SSIDs and encryption modes.
2. Validate legacy protocol use and default credential exposure.
3. Capture a synthetic WPA2 test-client handshake.
4. Audit only the dedicated test account and password.
5. Compare WPA2-PSK and WPA3-SAE configuration.
6. Verify guest isolation and rogue-AP defense.

## Expected Results

A wireless inventory, encryption and segmentation findings, and a remediation matrix.

## Safety

Do not test nearby or unknown networks. Disable external routing from the test AP and use a Faraday enclosure or RF-controlled environment where required.

## Troubleshooting

- **`iw: command is not installed`**: install the wireless tools package (`iw` on Debian/Ubuntu, `wireless-tools` on some distributions). The audit script checks for `iw` before doing anything.
- **`hostapd` or `dnsmasq` missing**: the SoftAP script requires both. Install them and confirm the adapter is not in use by a desktop network manager before starting the AP.
- **Adapter does not support monitor mode or AP mode**: this is a hardware limitation, not a script bug. Use an adapter with documented monitor/injection and AP support; virtualised adapters often expose only managed mode.
- **SoftAP fails to start with the interface busy**: stop NetworkManager or the desktop Wi-Fi client for that adapter, or use a dedicated USB adapter reserved for the lab.
- **No clients can associate**: verify the SSID is isolated, the DHCP range does not overlap another lab range, and no uplink interface is bridged to the AP.
- **Testing on a Linux host without a radio**: use a mac80211_hwsim virtual radio pair for a fully software-contained environment; never substitute a production or neighbouring interface.

## Cleanup

Remove the test SSID, reset keys, disconnect synthetic clients, and delete handshake captures.

## Controlled Host/Adapter Audit

```sh
LAB_WIFI_AUTHORIZED=I_OWN_THIS_LAB bash scripts/audit-wireless.sh
LAB_WIFI_AUTHORIZED=I_OWN_THIS_LAB bash scripts/setup-softap.sh
```

The scripts require explicit ownership authorization and stop if the target interface or adapter is not installed. Never substitute a production, hotel, campus, or neighboring access point.

## References & Further Learning

- [Aircrack-ng Documentation](https://www.aircrack-ng.org/documentation.html)
- [Wi-Fi Alliance Security](https://www.wi-fi.org/discover-wi-fi/security)
- [NIST SP 800-153: WLAN Security](https://csrc.nist.gov/pubs/sp/800/153/final)
