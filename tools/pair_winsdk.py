import asyncio
import sys

from winsdk.windows.devices.bluetooth import BluetoothLEDevice
from winsdk.windows.devices.enumeration import DevicePairingKinds

ADDR = 0x64FD834DFE46
PIN_FILE = r"D:\Data\个人文件\ios_jailbreak\hidpad\pin.txt"


def read_pin():
    try:
        with open(PIN_FILE, encoding="utf-8") as f:
            return f.read().strip()
    except Exception:
        return None


async def main():
    print(f"creating BluetoothLEDevice for {ADDR:#x} ...")
    ble = await BluetoothLEDevice.from_bluetooth_address_async(ADDR)
    if ble is None:
        print("NOT_KNOWN: device not registered with Windows yet")
        return
    di = ble.device_information
    print(f"name={di.name} can_pair={di.pairing.can_pair} is_paired={di.pairing.is_paired}")
    if di.pairing.is_paired:
        print("already paired")
        return

    pin = read_pin()
    kinds = DevicePairingKinds.CONFIRM_ONLY
    print(f"pairing kinds: {kinds}")

    def handler(sender, args):
        kind = str(args.pairing_kind)
        print(f"[handler] requested kind={kind} reported_pin={args.pin}")
        if "PROVIDE_PIN" in kind:
            if pin:
                print(f"[handler] accepting with PIN {pin}")
                args.accept(pin)
            else:
                print("[handler] no PIN available - refusing")
        else:
            print("[handler] accepting")
            args.accept()
        if args.pin:
            import ctypes
            import threading
            threading.Thread(
                target=lambda: ctypes.windll.user32.MessageBoxW(
                    0, f"配对码：{args.pin}\n\n请在手机上确认这个数字相同并点「配对」",
                    "HIDPad 配对", 0x40000),
                daemon=True,
            ).start()

    custom = di.pairing.custom
    token = custom.add_pairing_requested(handler)
    try:
        result = await custom.pair_async(kinds)
    finally:
        custom.remove_pairing_requested(token)
    print(f"PAIRING_RESULT: {result.status}")
    print(f"paired now: {di.pairing.is_paired}")


asyncio.run(main())
