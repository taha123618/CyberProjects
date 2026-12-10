# Wireless Security Lab

## Objective
Study Wi-Fi fundamentals, 802.11 enumeration, WPA2/WPA3 security, captive portals, and controlled assessment practices using a private access point.

## Prerequisites
- Dedicated lab access point or host with controlled SoftAP
- Wireless adapter supporting monitor mode for the lab OS
- Isolated SSID, private address space, and synthetic clients
- 2–4 GB RAM for the analyst VM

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

## Cleanup
Remove the test SSID, reset keys, disconnect synthetic clients, and delete handshake captures.

## Controlled Host/Adapter Audit

```sh
LAB_WIFI_AUTHORIZED=I_OWN_THIS_LAB bash scripts/audit-wireless.sh
LAB_WIFI_AUTHORIZED=I_OWN_THIS_LAB bash scripts/setup-softap.sh
```

The scripts require explicit ownership authorization and stop if the target interface or adapter is not installed. Never substitute a production, hotel, campus, or neighboring access point.
