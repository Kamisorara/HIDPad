#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Scan Mach-O binary for ASCII strings matching keywords (lightweight RE recon)."""
import re
import sys

path = sys.argv[1]
data = open(path, "rb").read()
print(f"file: {path} ({len(data)} bytes)")

# crude ASCII string extraction (>=5 printable chars)
strings = re.findall(rb"[\x20-\x7e]{5,}", data)
text = [s.decode("ascii") for s in strings]

keywords = [
    "uuidNotAllowed", "not allowed for this operation", "NotAllowed",
    "1812", "00001812", "180F", "0000180F", "180A", "0000180A",
    "1801", "00001801", "1805", "00001805", "181E", "0000181E",
    "1800", "00001800",
    "blocklist", "blockList", "block_list", "blacklist",
    "allowedService", "AllowedService", "allowedUUID", "serviceUUIDPolicy",
    "GATT", "gatt", "AddService", "addService",
    "HumanInterface", "HID",
]
hits = {}
for kw in keywords:
    matches = [s for s in text if kw in s]
    if matches:
        hits[kw] = matches

for kw, matches in hits.items():
    print(f"\n=== keyword: {kw!r} ({len(matches)} matches) ===")
    for m in matches[:12]:
        print("   ", m[:160])
