#!/bin/sh
echo "== icon cache flush =="
uicache 2>/dev/null && echo UICACHE_DONE
ls /Applications | grep -i hidpad || echo NO_HIDPAD_LEFT
echo
echo "== battery =="
ioreg -r -c AppleSmartBattery 2>/dev/null | grep -E 'CurrentCapacity|MaxCapacity|DesignCapacity|NominalChargeCapacity|AbsoluteCapacity|CycleCount|ExternalConnected|IsCharging' | head -12
echo
echo "== battery percent (computed) =="
cur=$(ioreg -r -c AppleSmartBattery 2>/dev/null | grep '"CurrentCapacity"' | head -1 | sed 's/[^0-9]//g')
max=$(ioreg -r -c AppleSmartBattery 2>/dev/null | grep '"MaxCapacity"' | head -1 | sed 's/[^0-9]//g')
if [ -n "$cur" ] && [ -n "$max" ] && [ "$max" -gt 0 ]; then
  echo "CurrentCapacity: $cur mAh"
  echo "MaxCapacity:     $max mAh"
  expr "$cur" \* 100 / "$max" | xargs echo "percent:"
else
  echo "could not read capacity"
fi
echo
echo "== uptime =="
uptime
