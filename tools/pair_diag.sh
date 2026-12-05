#!/bin/sh
echo "== daemon alive? =="
ps -A | grep hidtoold | grep -v grep && echo ALIVE || echo DEAD
echo
echo "== status log tail =="
tail -8 /tmp/hidpad_status.log 2>/dev/null
echo
echo "== stderr tail =="
tail -5 /tmp/hidtoold_out.log 2>/dev/null
echo
echo "== newest crash files =="
ls -t /var/mobile/Library/Logs/CrashReporter/ 2>/dev/null | head -4
