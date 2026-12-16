#!/usr/bin/env python3
"""Deterministic libpcap v2.4 training PCAP generator for Suricata, Zeek, Wireshark & Security Onion.

Generates valid Ethernet + IPv4 + TCP/UDP packets using RFC 5737 TEST-NET-2 addresses
(198.51.100.10 -> 198.51.100.20) containing safe lab HTTP/DNS detection patterns.
Zero external dependencies; runs completely offline.
"""
from __future__ import annotations

import argparse
import pathlib
import socket
import struct
import time


def ipv4_checksum(header: bytes) -> int:
    if len(header) % 2:
        header += b"\x00"
    total = sum(struct.unpack(f"!{len(header)//2}H", header))
    while total >> 16:
        total = (total & 0xFFFF) + (total >> 16)
    return (~total) & 0xFFFF


def build_eth_ipv4(src_ip: str, dst_ip: str, proto: int, payload: bytes) -> bytes:
    eth = bytes.fromhex("0200000000020200000000010800")
    total_len = 20 + len(payload)
    ver_ihl = 0x45
    raw_hdr = struct.pack(
        "!BBHHHBBH4s4s",
        ver_ihl,
        0,
        total_len,
        0x1234,
        0x4000,
        64,
        proto,
        0,
        socket.inet_aton(src_ip),
        socket.inet_aton(dst_ip),
    )
    csum = ipv4_checksum(raw_hdr)
    ip_hdr = raw_hdr[:10] + struct.pack("!H", csum) + raw_hdr[12:]
    return eth + ip_hdr + payload


def build_tcp_segment(src_ip: str, dst_ip: str, sport: int, dport: int, seq: int, ack: int, flags: int, data: bytes) -> bytes:
    tcp_hdr_no_csum = struct.pack("!HHIIBBHHH", sport, dport, seq, ack, 5 << 4, flags, 65535, 0, 0)
    pseudo = struct.pack("!4s4sBBH", socket.inet_aton(src_ip), socket.inet_aton(dst_ip), 0, 6, len(tcp_hdr_no_csum) + len(data))
    csum = ipv4_checksum(pseudo + tcp_hdr_no_csum + data)
    tcp_hdr = tcp_hdr_no_csum[:16] + struct.pack("!H", csum) + tcp_hdr_no_csum[18:]
    return build_eth_ipv4(src_ip, dst_ip, 6, tcp_hdr + data)


def build_udp_datagram(src_ip: str, dst_ip: str, sport: int, dport: int, data: bytes) -> bytes:
    udp_len = 8 + len(data)
    udp_hdr = struct.pack("!HHHH", sport, dport, udp_len, 0)
    return build_eth_ipv4(src_ip, dst_ip, 17, udp_hdr + data)


def build_dns_query(qname: str) -> bytes:
    header = struct.pack("!HHHHHH", 0xBEEF, 0x0100, 1, 0, 0, 0)
    body = b"".join(bytes([len(label)]) + label.encode("ascii") for label in qname.split(".")) + b"\x00"
    question = body + struct.pack("!HH", 1, 1)
    return header + question


def generate_training_pcap(out_path: pathlib.Path) -> int:
    # External RFC 5737 TEST-NET-2 source -> internal RFC 1918 $HOME_NET target
    src = "198.51.100.10"
    dst = "10.10.0.20"
    frames: list[bytes] = []

    http_payloads = [
        b"GET /../../etc/passwd HTTP/1.1\r\nHost: victim.lab.invalid\r\nUser-Agent: lab-scanner/1.0\r\n\r\n",
        b"GET /search?q=1%20UNION%20SELECT%201,2 HTTP/1.1\r\nHost: victim.lab.invalid\r\nUser-Agent: curl/8.11\r\n\r\n",
        b"POST /c2/checkin HTTP/1.1\r\nHost: victim.lab.invalid\r\nContent-Length: 11\r\n\r\nid=lab-host",
    ]
    seq = 1000
    for idx, payload in enumerate(http_payloads):
        sport = 50000 + idx
        frames.append(build_tcp_segment(src, dst, sport, 80, seq, 0, 0x02, b""))  # SYN
        frames.append(build_tcp_segment(dst, src, 80, sport, 2000 + idx, seq + 1, 0x12, b""))  # SYN-ACK
        frames.append(build_tcp_segment(src, dst, sport, 80, seq + 1, 2001 + idx, 0x10, b""))  # ACK
        frames.append(build_tcp_segment(src, dst, sport, 80, seq + 1, 2001 + idx, 0x18, payload))  # PSH-ACK
        seq += len(payload) + 10

    # Long synthetic DNS query to trigger Zeek Long_DNS_Tunnel_Query (> 55 chars)
    long_qname = "a1b2c3d4e5f6g7h8i9j0k1l2m3n4o5p6q7r8s9t0.tunnel.lab.invalid"
    frames.append(build_udp_datagram(src, dst, 53000, 53, build_dns_query(long_qname)))

    out_path.parent.mkdir(parents=True, exist_ok=True)
    # Little-endian libpcap v2.4 global header (linktype 1 = LINKTYPE_ETHERNET)
    pcap_global = struct.pack("<IHHiIII", 0xA1B2C3D4, 2, 4, 0, 0, 65535, 1)
    base_ts = int(time.time())
    chunks = [pcap_global]
    for i, frame in enumerate(frames):
        rec_hdr = struct.pack("<IIII", base_ts + i, 0, len(frame), len(frame))
        chunks.append(rec_hdr + frame)

    out_path.write_bytes(b"".join(chunks))
    return len(frames)


def main() -> int:
    parser = argparse.ArgumentParser(description="Generate a synthetic libpcap v2.4 training PCAP.")
    parser.add_argument("--output", type=pathlib.Path, default=pathlib.Path("SOC-Labs/security-onion-lab/pcaps/synthetic-training.pcap"))
    args = parser.parse_args()
    count = generate_training_pcap(args.output)
    print(f"Generated valid libpcap v2.4 capture with {count} frames at {args.output}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
