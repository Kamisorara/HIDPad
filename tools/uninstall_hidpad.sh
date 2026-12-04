#!/bin/sh
# uninstall HIDPad completely
echo "== kill processes =="
killall -9 hidtoold 2>/dev/null && echo hidtoold_killed || echo no_hidtoold
killall -9 HIDPad 2>/dev/null && echo hidpad_killed || echo no_hidpad

echo "== remove app =="
rm -rf /Applications/HIDPad.app && echo app_removed

echo "== remove tmp artifacts =="
rm -f /tmp/hidtoold /tmp/hidpad_status.log /tmp/hidtoold_out.log /tmp/hidpad_out.log /tmp/hidpad_daemon.pid /var/mobile/Documents/HIDPad.ipa /tmp/bt_check.sh /tmp/check_crash.sh /tmp/try_uiopen.sh /tmp/retry_uiopen.sh
echo tmp_cleaned

echo "== remove data containers =="
for m in /var/mobile/Containers/Data/Application/*/.com.apple.mobile_container_manager.metadata.plist; do
  if strings "$m" 2>/dev/null | grep -q com.kamisorara.hidpad; then
    rm -rf "$(dirname "$m")" && echo "container_removed: $(dirname "$m")"
  fi
done

echo "== remove preferences =="
rm -f /var/mobile/Library/Preferences/com.kamisorara.hidpad*
echo prefs_cleaned
