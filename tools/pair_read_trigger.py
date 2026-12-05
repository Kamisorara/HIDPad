import asyncio
import sys

from bleak import BleakScanner, BleakClient

REPORT_MAP = "00002a4b-0000-1000-8000-00805f9b34fb"
HID_INFO = "00002a4a-0000-1000-8000-00805f9b34fb"


async def main():
    print("scanning for HIDPad ...")
    dev = await BleakScanner.find_device_by_name("HIDPad", timeout=20)
    if dev is None:
        print("NOT_FOUND")
        return
    print(f"found: {dev.address}")

    client = BleakClient(dev)
    await client.connect()
    print("connected (unencrypted)")
    try:
        try:
            data = await client.read_gatt_char(REPORT_MAP)
            print(f"report map read OK unencrypted ({len(data)} bytes) — no pairing needed?!")
        except Exception as e:
            print(f"report map read failed as expected: {e}")

        print("calling pair() — iOS should now drive the ceremony via security request ...")
        try:
            await client.pair()
            print("PAIR_OK")
        except Exception as e:
            print(f"pair(): {type(e).__name__}: {e}")

        try:
            data = await client.read_gatt_char(REPORT_MAP)
            print(f"report map read OK after pairing ({len(data)} bytes)")
            data = await client.read_gatt_char(HID_INFO)
            print(f"hid info: {data.hex()}")
        except Exception as e:
            print(f"read after pair failed: {e}")
    finally:
        await client.disconnect()


asyncio.run(main())
