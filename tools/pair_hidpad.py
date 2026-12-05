import asyncio
import sys
from bleak import BleakScanner, BleakClient


async def main():
    name = sys.argv[1] if len(sys.argv) > 1 else "HIDPad"
    print(f"scanning for {name} ...")
    dev = await BleakScanner.find_device_by_name(name, timeout=25)
    if dev is None:
        print("NOT_FOUND")
        return
    print(f"found: {dev.address} ({dev.name})")
    client = BleakClient(dev)
    try:
        try:
            await client.pair()
            print("PAIR_OK")
        except Exception as e:
            print(f"PAIR_FAILED: {e}")
        await client.connect()
        print("connected (GATT)")
        for s in client.services.services.values():
            print(f"  service {s.uuid}  [{s.description}]")
            for c in s.characteristics:
                print(f"    char {c.uuid}  props={','.join(c.properties)}  [{c.description}]")
        await client.disconnect()
    except Exception as e:
        print(f"connect failed: {e}")


asyncio.run(main())
