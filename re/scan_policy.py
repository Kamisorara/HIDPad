#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Targeted strings scan for policy/blacklist context in bluetoothd."""
import re
import sys

path = sys.argv[1]
data = open(path, "rb").read()
strings = re.findall(rb"[\x20-\x7e]{5,}", data)
text = [s.decode("ascii") for s in strings]

keywords = [
    "AppManager", "appManager",
    "restricted", "Restricted",
    "exclusion", "Exclusion",
    "policy", "Policy",
    "ServiceBlock", "BlockService", "blockService",
    "GATTService", "GattService", "gattService",
    "uuid not allowed", "UUID not allowed", "UUIDNotAllowed", "uuidNotAllowed",
    "not allowed", "NotAllowed",
    "CBMsgIdAddService",
    "HumanInterfaceDeviceService",
    "Seamless",
    "RestrictedState",
    "permitted", "Permitted",
    "unauthorized", "Unauthorized",
    "BLEPeripheral", "blePeripheral",
    "peripheralManager", "PeripheralManager",
]
seen = set()
for kw in keywords:
    matches = [s for s in text if kw in s and s not in seen]
    if matches:
        print(f"=== {kw!r} ({len(matches)}) ===")
        for m in matches[:14]:
            line = m[:170]
            print("   ", line)
            seen.add(m)
        print()
