#!/bin/sh
echo "== current BTServer defaults =="
defaults read com.apple.BTServer 2>&1 | head -30
echo
echo "== enable allowRestrictedServices =="
defaults write com.apple.BTServer allowRestrictedServices -bool YES
defaults read com.apple.BTServer 2>&1 | grep -i allow
echo
echo "== restart bluetoothd =="
killall bluetoothd
sleep 6
ps -A | grep bluetoothd | grep -v grep && echo BLUETOothD_BACK || echo BLUETOOTH_D_DOWN
echo
echo "== rerun probe =="
killall -9 hidtoold 2>/dev/null
rm -f /tmp/hidpad_status.log
(/tmp/hidtoold probe </dev/null >/tmp/hidtoold_out.log 2>&1 &)
sleep 8
cat /tmp/hidpad_status.log 2>/dev/null
echo "== done =="
