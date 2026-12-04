import asyncio
import sys
from bleak import BleakScanner

DURATION = int(sys.argv[1]) if len(sys.argv) > 1 else 30

found = {}

def cb(device, adv):
    key = str(device.address)
    found[key] = {
        "name": device.name,
        "local_name": adv.local_name,
        "uuids": [str(u) for u in (adv.service_uuids or [])],
        "rssi": adv.rssi,
    }

async def main():
    scanner = BleakScanner(detection_callback=cb)
    await scanner.start()
    await asyncio.sleep(DURATION)
    await scanner.stop()

    print(f"total devices seen: {len(found)}")
    hid_matches = []
    for addr, info in found.items():
        blob = f"{addr}  name={info['name']}  local_name={info['local_name']}  uuids={info['uuids']}  rssi={info['rssi']}"
        if "HIDPad" in blob or any("1812" in u.lower() for u in info["uuids"]):
            hid_matches.append(blob)
    print("== HIDPad / HID-service (0x1812) matches ==")
    if hid_matches:
        print("\n".join(hid_matches[:10]))
    else:
        print("NONE FOUND")
    print("== first 6 of all traffic (sample) ==")
    for addr, info in list(found.items())[:6]:
        print(f"{addr}  name={info['name']}  local_name={info['local_name']}  uuids={info['uuids']}  rssi={info['rssi']}")

asyncio.run(main())
