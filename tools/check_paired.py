import asyncio

from winsdk.windows.devices.bluetooth import BluetoothLEDevice


async def main():
    ble = await BluetoothLEDevice.from_bluetooth_address_async(0x64FD834DFE46)
    if ble is None:
        print("NOT_KNOWN")
        return
    di = ble.device_information
    print(f"name={di.name}  is_paired={di.pairing.is_paired}  can_pair={di.pairing.can_pair}  "
          f"connection={ble.connection_status}")


asyncio.run(main())
