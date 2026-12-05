import asyncio
from winsdk.windows.devices.bluetooth import BluetoothLEDevice

ADDR = 0x64FD834DFE46


async def main():
    ble = await BluetoothLEDevice.from_bluetooth_address_async(ADDR)
    di = ble.device_information
    p = di.pairing
    print("pairing:", [a for a in dir(p) if not a.startswith('_')])
    c = p.custom
    print("custom:", [a for a in dir(c) if not a.startswith('_')])


asyncio.run(main())
