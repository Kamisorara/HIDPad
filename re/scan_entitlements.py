#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Search binary strings for entitlement / access-level related tokens."""
import re
import sys

path = "bluetoothd"
data = open(path, "rb").read()
strings = re.findall(rb"[\x20-\x7e]{5,}", data)
text = [s.decode("ascii") for s in strings]

kws = [
    "com.apple.bluetooth",
    "access-level", "accessLevel", "AccessLevel", "access_level",
    "entitle", "platform-application",
    "XPCAccessLevel", "com.apple.xpc",
    "restrictedService", "RestrictedService",
    "1812", "18 12",
]
for kw in kws:
    m = [s for s in text if kw.lower() in s.lower()]
    if m:
        print(f"=== {kw!r} ({len(m)}) ===")
        for x in m[:25]:
            print("   ", x[:160])
        print()
