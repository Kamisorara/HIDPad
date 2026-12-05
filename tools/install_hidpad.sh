#!/bin/sh
# install HIDPad.ipa (manual path, no respring)
killall -9 hidtoold 2>/dev/null && echo daemon_stopped || echo no_daemon
rm -rf /tmp/ipa_extract
unzip -q -o /var/mobile/Documents/HIDPad.ipa -d /tmp/ipa_extract || exit 1
rm -rf /Applications/HIDPad.app
cp -R "/tmp/ipa_extract/Payload/HIDPad.app" /Applications/ || exit 1
chown -R root:wheel /Applications/HIDPad.app
chmod -R a+rx /Applications/HIDPad.app
for f in /Applications/HIDPad.app/*; do
  case "$f" in
    *.png|*.car|*.plist|*.lproj|*.bundle) continue ;;
  esac
  [ -f "$f" ] && ldid -S "$f" 2>/dev/null
done
uicache -p /Applications/HIDPad.app && echo UICACHE_OK
rm -rf /tmp/ipa_extract
echo INSTALL_DONE
ls -l /Applications/HIDPad.app
