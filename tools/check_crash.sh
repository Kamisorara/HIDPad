#!/bin/sh
echo "== newest crash files =="
ls -t /var/mobile/Library/Logs/CrashReporter/ | head -6
echo
echo "== newest HIDPad crash content (if any) =="
f=$(ls -t /var/mobile/Library/Logs/CrashReporter/HIDPad-*.ips 2>/dev/null | head -1)
if [ -n "$f" ]; then
  echo "file: $f"
  head -c 1500 "$f"
else
  echo "no HIDPad crash log"
fi
echo
echo "== launch services: can we find hidpad scheme? =="
ls -la /Applications/HIDPad.app/Info.plist
grep -A3 CFBundleURLSchemes /Applications/HIDPad.app/Info.plist | head -6
