# Wireshark display filters

The `soc-pcap` container ([`suricata/docker-compose.yml`](../suricata/docker-compose.yml)) writes a rolling 10 x 100 MB PCAP ring buffer to:

```text
SOC-Labs/soc-stack-lab/pcaps/capture.pcap*
```

Open those capture files in Wireshark and apply the display filters below during triage. These filters surface candidates for review; a match alone is not proof of compromise.

| Investigation goal | Wireshark display filter |
|---|---|
| HTTP C2 & web shells (POSTs / command params) | `http.request.method == "POST" or http.request.uri contains "cmd="` |
| Suspicious / scripted user-agents | `http.user_agent contains "curl" or http.user_agent contains "python" or http.user_agent contains "powershell"` |
| DNS tunneling (long queries / TXT records) | `dns.qry.name.len > 50 or dns.qry.type == 16` |
| Failed TCP SYN scans & resets | `(tcp.flags.syn == 1 and tcp.flags.ack == 0) or tcp.flags.reset == 1` |
| Cleartext credentials | `ftp.request.command == "PASS" or http.authorization or telnet` |
| SMB lateral movement (create / ioctl) | `smb2.cmd == 5 or smb2.cmd == 11` |
| Isolate purple-team test C2 IP | `ip.addr == 198.51.100.42` |
