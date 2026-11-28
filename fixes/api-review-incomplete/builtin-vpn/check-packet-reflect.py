#!/usr/bin/env python3
"""Python port of PacketReflect.reflect (NOT the Swift) plus checksum proofs on real-shaped packets, and a read of the
patch for the switch, the fallback and the project entries. Run: python3 check-packet-reflect.py builtin-vpn.patch"""
import struct, sys
patch = open(sys.argv[1]).read()
T = bytes([10,7,0,1])
def reflect(p):
    if len(p) < 20 or p[0] >> 4 != 4 or (p[0] & 15) * 4 < 20: return None
    total = p[2] << 8 | p[3]
    if total < 20 or total > len(p) or p[16:20] != T: return None
    b = bytearray(p); b[12:16], b[16:20] = p[16:20], p[12:16]; return bytes(b)
def csum(data):
    if len(data) % 2: data += b'\0'
    s = sum(struct.unpack('!%dH' % (len(data)//2), data))
    while s >> 16: s = (s & 0xffff) + (s >> 16)
    return (~s) & 0xffff
def ip_tcp(src, dst, sport, dport, payload=b'hello'):
    tcp = struct.pack('!HHIIBBHHH', sport, dport, 1, 0, 5 << 4, 0x02, 65535, 0, 0) + payload
    pseudo = src + dst + struct.pack('!BBH', 0, 6, len(tcp))
    tcp = tcp[:16] + struct.pack('!H', csum(pseudo + tcp)) + tcp[18:]
    hdr = struct.pack('!BBHHHBBH4s4s', 0x45, 0, 20 + len(tcp), 1, 0, 64, 6, 0, src, dst)
    hdr = hdr[:10] + struct.pack('!H', csum(hdr)) + hdr[12:]
    return hdr + tcp
dev = bytes([10,7,1,1])
pkt = ip_tcp(dev, T, 50123, 62078)
out = reflect(pkt)
assert out is not None and out[12:16] == T and out[16:20] == dev, "addresses swapped"
assert csum(out[:20]) == 0, "IP header checksum still valid"
tcp = out[20:]; pseudo = out[12:16] + out[16:20] + struct.pack('!BBH', 0, 6, len(tcp))
assert csum(pseudo + tcp) == 0, "TCP checksum still valid"
assert out[20:24] == pkt[20:24], "ports untouched"
assert reflect(ip_tcp(dev, bytes([8,8,8,8]), 1, 2)) is None, "other destinations dropped"
assert reflect(b'\x60' + bytes(39)) is None, "IPv6 dropped"
assert reflect(pkt[:30]) is None, "truncated dropped"
for need in ['MADEIRA_BUILTIN_VPN', 'fallback: false', 'connectViaShortcut', 'com.apple.networkextension.packet-tunnel',
             'packet-tunnel-provider', '$(MADEIRA_BUNDLE_IDENTIFIER).Tunnel', 'C1000003 /* MadeiraTunnel.appex in Embed Foundation Extensions */,']:
    assert need in patch, need
print("builtin-vpn check: PASS (Python port + checksum proof; Swift NOT compiled)")
