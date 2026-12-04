import asyncio
import sys
from bleak import BleakScanner

DURATION = int(sys.argv[1]) if len(sys.argv) > 1 else 30

found = {}

def cb(device, adv):
    key = str(device.address)
    found[key] = (
        device.name,
        list(adv.local_names or []),
        [str(u) for u in (adv.service_uuids or [])],
        adv.rssi,
    )

async def main():
    scanner = BleakScanner(detection_callback=cb)
    await scanner.start()
    await asyncio.sleep(DURATION)
    await scanner.stop()

    print(f"total devices seen: {len(found)}")
    hid_matches = []
    for addr, (name, names, uuids, rssi) in found.items():
        line = f"{addr}  name={name}  local_names={names}  uuids={uuids}  rssi={rssi}"
        if name == "HIDPad" or names and "HIDPad" in names or any("1812" in u.lower() for u in uuids):
            hid_matches.append(line)
    print("== HIDPad / HID-service (0x1812) matches ==")
    if hid_matches:
        print("\n".join(hid_matches[:10]))
    else:
        print("NONE FOUND")
    print("== first 6 of all traffic (sample) ==")
    for addr, (name, names, uuids, rssi) in list(found.items())[:6]:
        print(f"{addr}  name={name}  uuids={uuids}  rssi={rssi}")

asyncio.run(main())
