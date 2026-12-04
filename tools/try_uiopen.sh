#!/bin/sh
echo "== try uiopen -b =="
uiopen -b com.kamisorara.hidpad && echo UIOPEN_B_OK
sleep 4
ps -A | grep HIDPad | grep -v grep && echo ALIVE_AFTER_B || echo DEAD_AFTER_B
cat /tmp/hidpad_status.log 2>/dev/null && echo '(status above)' || echo no_status_file
echo
echo "== full uicache rebuild =="
uicache -f && echo UICACHE_F_OK
echo
echo "== retry uiopen -b =="
uiopen -b com.kamisorara.hidpad && echo UIOPEN_B2_OK
sleep 4
ps -A | grep HIDPad | grep -v grep && echo ALIVE_AFTER_B2 || echo DEAD_AFTER_B2
cat /tmp/hidpad_status.log 2>/dev/null && echo '(status above)' || echo no_status_file
echo done
