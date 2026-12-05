import asyncio
import ctypes
import threading

from winsdk.windows.devices.bluetooth import BluetoothLEDevice
from winsdk.windows.devices.bluetooth.advertisement import (
    BluetoothLEAdvertisementWatcher,
    BluetoothLEScanningMode,
)
from winsdk.windows.devices.enumeration import DevicePairingKinds, DevicePairingProtectionLevel

STATUS_NAMES = {
    0: "PAIRED", 1: "NOT_READY_TO_PAIR", 2: "NOT_PAIRED", 3: "ALREADY_PAIRED",
    4: "CONNECTION_REJECTED", 5: "TOO_MANY_CONNECTIONS", 6: "HARDWARE_FAILURE",
    7: "AUTHENTICATION_TIMEOUT", 8: "AUTHENTICATION_NOT_ALLOWED", 9: "AUTHENTICATION_FAILURE",
    10: "NO_SUPPORTED_PROFILES", 11: "PROTECTION_LEVEL_COULD_NOT_BE_MET", 12: "ACCESS_DENIED",
    13: "INVALID_CEREMONY_DATA", 14: "PAIRING_CANCELED", 15: "OPERATION_ALREADY_IN_PROGRESS",
    16: "REQUIRED_HANDLER_NOT_REGISTERED", 17: "REJECTED_BY_HANDLER",
    18: "REMOTE_DEVICE_HAS_ASSOCIATION", 19: "FAILED",
}

found = {}


def watcher_received(watcher, args):
    adv = args.advertisement
    if adv.local_name == "HIDPad":
        found[args.bluetooth_address] = adv.local_name


async def main():
    watcher = BluetoothLEAdvertisementWatcher()
    watcher.scanning_mode = BluetoothLEScanningMode.ACTIVE
    watcher.add_received(watcher_received)
    watcher.start()
    print("scanning for fresh HIDPad advertisement ...")
    for _ in range(30):
        await asyncio.sleep(1)
        if found:
            break
    watcher.stop()

    if not found:
        print("NO HIDPad advertisement seen")
        return
    addr = list(found.keys())[0]
    print(f"fresh address: {addr:#012x}")

    ble = await BluetoothLEDevice.from_bluetooth_address_async(addr)
    if ble is None:
        print("FromBluetoothAddressAsync returned null")
        return
    di = ble.device_information
    print(f"name={di.name}  can_pair={di.pairing.can_pair}  is_paired={di.pairing.is_paired}")
    if di.pairing.is_paired:
        print("already paired!")
        return

    kinds = DevicePairingKinds.CONFIRM_ONLY

    def handler(sender, args):
        kind = str(args.pairing_kind)
        print(f"[handler] kind={kind} pin={args.pin}")
        if args.pin:
            threading.Thread(
                target=lambda: ctypes.windll.user32.MessageBoxW(
                    0, f"配对码：{args.pin}\n手机上显示相同数字时点「配对」", "HIDPad 配对", 0x40000),
                daemon=True,
            ).start()
        print("[handler] accepting")
        args.accept()

    token = di.pairing.custom.add_pairing_requested(handler)
    try:
        result = await di.pairing.custom.pair_async(kinds)
        status = result.status
        name = STATUS_NAMES.get(int(status), str(status))
        print(f"PAIRING_RESULT: {int(status)} = {name}")
        print(f"paired now: {di.pairing.is_paired}")
    finally:
        di.pairing.custom.remove_pairing_requested(token)


asyncio.run(main())
