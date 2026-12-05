#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Print ASCII strings surrounding occurrences of a keyword (context by index)."""
import re
import sys

path, keyword = sys.argv[1], sys.argv[2]
radius = int(sys.argv[3]) if len(sys.argv) > 3 else 8
data = open(path, "rb").read()
strings = re.findall(rb"[\x20-\x7e]{4,}", data)
text = [s.decode("ascii") for s in strings]

idxs = [i for i, s in enumerate(text) if keyword in s]
print(f"{len(idxs)} occurrences of {keyword!r}")
for i in idxs:
    print(f"--- context @ index {i} ---")
    lo = max(0, i - radius)
    hi = min(len(text), i + radius + 1)
    for j in range(lo, hi):
        marker = ">>" if j == i else "  "
        print(f" {marker} [{j}] {text[j][:150]}")
    print()
