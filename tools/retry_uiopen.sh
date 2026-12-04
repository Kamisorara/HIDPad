#!/bin/sh
echo "== kill zombie =="
killall -9 HIDPad 2>/dev/null && echo killed || echo no_proc
sleep 1
rm -f /tmp/hidpad_status.log
echo "== uiopen url =="
uiopen 'hidpad://' && echo UIOPEN_OK
sleep 5
echo "== process? =="
ps -A | grep HIDPad | grep -v grep && echo ALIVE || echo DEAD
echo "== status file =="
cat /tmp/hidpad_status.log 2>/dev/null || echo no_status_file
echo "== retry once more =="
uiopen 'hidpad://' 2>&1
sleep 5
ps -A | grep HIDPad | grep -v grep && echo ALIVE2 || echo DEAD2
cat /tmp/hidpad_status.log 2>/dev/null || echo no_status_file2
echo done
