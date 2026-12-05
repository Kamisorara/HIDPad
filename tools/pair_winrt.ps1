# Windows WinRT BLE pairing for HIDPad (must run under Windows PowerShell 5.1)
$ErrorActionPreference = 'Stop'

# --- WinRT async -> .NET task helper ---
Add-Type -AssemblyName System.Runtime.WindowsRuntime
$asTaskGeneric = ([System.WindowsRuntimeSystemExtensions].GetMethods() |
    Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0]
function Await($WinRtTask, $ResultType) {
    $asTask = $asTaskGeneric.MakeGenericMethod($ResultType)
    $netTask = $asTask.Invoke($null, @($WinRtTask))
    $netTask.Wait(-1) | Out-Null
    $netTask.Result
}

# --- load WinRT namespaces ---
[void][Windows.Devices.Bluetooth.BluetoothLEDevice, Windows.Devices.Bluetooth, ContentType = WindowsRuntime]
[void][Windows.Devices.Bluetooth.BluetoothAddressType, Windows.Devices.Bluetooth, ContentType = WindowsRuntime]
[void][Windows.Devices.Enumeration.DevicePairingProtectionLevel, Windows.Devices.Enumeration, ContentType = WindowsRuntime]
[void][Windows.Devices.Enumeration.DeviceUnpairingResultStatus, Windows.Devices.Enumeration, ContentType = WindowsRuntime]

$addr64 = [UInt64]([convert]::ToUInt64("64FD834DFE46", 16)) -band 0xFFFFFFFFFFFF
# reverse bytes: BLE address string above is already MSB-first as bleak prints it (64:FD:83:4D:FE:46)
# BluetoothAddress is a 48-bit number where the bytes are in display order, so:
$addr64 = [UInt64]"0x64FD834DFE46"

"creating BluetoothLEDevice for address $addr64 ..."
$ble = Await ([Windows.Devices.Bluetooth.BluetoothLEDevice]::FromBluetoothAddressAsync($addr64)) ([Windows.Devices.Bluetooth.BluetoothLEDevice])
if ($null -eq $ble) { "FromBluetoothAddressAsync returned null (device not known to Windows)"; exit 1 }
"device name: $($ble.Name)  status: $($ble.ConnectionStatus)"

$di = $ble.DeviceInformation
"CanPair: $($di.Pairing.CanPair)  IsPaired: $($di.Pairing.IsPaired)"

if (-not $di.Pairing.CanPair) { "device cannot pair"; exit 1 }
if ($di.Pairing.IsPaired) { "already paired"; exit 0 }

"pairing (Just Works, no protection level) ..."
$result = Await ($di.Pairing.PairAsync([Windows.Devices.Enumeration.DevicePairingProtectionLevel]::None)) ([Windows.Devices.Enumeration.DevicePairingResult])
"PairingResult: $($result.Status)  (PermissionError? $($result.Status -eq [Windows.Devices.Enumeration.DevicePairingResultStatus]::AccessDenied))"
exit 0
