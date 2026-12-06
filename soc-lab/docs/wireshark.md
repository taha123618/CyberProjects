# Wireshark display filters
These surface candidates for review; a match is not proof of compromise.

| Goal | Filter |
|---|---|
| HTTP POSTs | `http.request.method == "POST"` |
| Scripted clients | `http.user_agent contains "curl" or http.user_agent contains "python"` |
| Long DNS names | `dns.qry.name.len > 50` |
| SYN without ACK | `tcp.flags.syn == 1 and tcp.flags.ack == 0` |
| Cleartext credentials | `ftp.request.command == "PASS" or http.authorization or telnet` |
| SMB2 create / ioctl | `smb2.cmd == 5 or smb2.cmd == 11` |
| One IP | `ip.addr == 198.51.100.42` |
