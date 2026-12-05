# Windows WinRT BLE pairing for HIDPad v2 — with pairing-request handler
# Run under Windows PowerShell 5.1
$ErrorActionPreference = 'Stop'
$pinFile = "D:\Data\个人文件\ios_jailbreak\hidpad\pin.txt"

Add-Type -AssemblyName System.Runtime.WindowsRuntime
$asTaskGeneric = ([System.WindowsRuntimeSystemExtensions].GetMethods() |
    Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0]
function Await($WinRtTask, $ResultType) {
    $asTask = $asTaskGeneric.MakeGenericMethod($ResultType)
    $netTask = $asTask.Invoke($null, @($WinRtTask))
    $netTask.Wait(-1) | Out-Null
    $netTask.Result
}

[void][Windows.Devices.Bluetooth.BluetoothLEDevice, Windows.Devices.Bluetooth, ContentType = WindowsRuntime]
[void][Windows.Devices.Enumeration.DevicePairingProtectionLevel, Windows.Devices.Enumeration, ContentType = WindowsRuntime]
[void][Windows.Devices.Enumeration.DevicePairingResultStatus, Windows.Devices.Enumeration, ContentType = WindowsRuntime]
[void][Windows.Devices.Enumeration.DevicePairingRequestedHandler, Windows.Devices.Enumeration, ContentType = WindowsRuntime]
[void][Windows.Devices.Enumeration.DevicePairingResult, Windows.Devices.Enumeration, ContentType = WindowsRuntime]

$addr64 = [UInt64]"0x64FD834DFE46"
$ble = Await ([Windows.Devices.Bluetooth.BluetoothLEDevice]::FromBluetoothAddressAsync($addr64)) ([Windows.Devices.Bluetooth.BluetoothLEDevice])
if ($null -eq $ble) { "device not known to Windows"; exit 1 }
$di = $ble.DeviceInformation
"name: $($ble.Name)  CanPair: $($di.Pairing.CanPair)  IsPaired: $($di.Pairing.IsPaired)"

if ($di.Pairing.IsPaired) {
    "already paired -> unpair first"
    $unp = Await ($di.Pairing.UnpairAsync()) ([Windows.Devices.Enumeration.DeviceUnpairingResult])
    "unpair: $($unp.Status)"
}

$handler = [Windows.Devices.Enumeration.DevicePairingRequestedHandler] {
    param($sender, $args)
    "pairing requested: kind=$($args.PairingKind) pin=$($args.Pin)"
    switch ($args.PairingKind.ToString()) {
        'ConfirmOnly' { $args.Accept(); "accepted ConfirmOnly" }
        'ProvidePin' {
            $pin = $null
            if (Test-Path $pinFile) { $pin = (Get-Content $pinFile -Raw).Trim() }
            if ($pin) { "accepting with pin $pin"; $args.Accept($pin) }
            else { "NO pin file - cannot accept ProvidePin"; }
        }
        default { "accepting kind=$_"; $args.Accept() }
    }
}

"pairing with handler ..."
$result = Await ($di.Pairing.PairAsync([Windows.Devices.Enumeration.DevicePairingProtectionLevel]::None, $handler)) ([Windows.Devices.Enumeration.DevicePairingResult])
"PairingResult: $($result.Status)"
