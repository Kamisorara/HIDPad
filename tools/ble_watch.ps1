# BLE advertisement watcher: look for HIDPad / HID service 0x1812
$ErrorActionPreference = 'Stop'
$hitsFile = Join-Path $env:TEMP 'ble_hits.txt'
Remove-Item $hitsFile -ErrorAction SilentlyContinue | Out-Null

# load WinRT projection
[void][Windows.Devices.Bluetooth.Advertising.BluetoothLEAdvertisementWatcher, Windows.Devices.Bluetooth.Advertising, ContentType = WindowsRuntime]
[void][Windows.Devices.Bluetooth.Advertising.BluetoothLEScanningMode, Windows.Devices.Bluetooth.Advertising, ContentType = WindowsRuntime]

$watcher = New-Object Windows.Devices.Bluetooth.Advertising.BluetoothLEAdvertisementWatcher
$watcher.ScanningMode = [Windows.Devices.Bluetooth.Advertising.BluetoothLEScanningMode]::Active

Register-ObjectEvent -InputObject $watcher -EventName Received -Action {
    $args0 = $Event.SourceEventArgs
    $adv = $args0.Advertisement
    $name = $adv.LocalName
    $uuids = (@($adv.ServiceUuids | ForEach-Object { $_.ToString() }) -join ',')
    $addr = $args0.BluetoothAddress
    $rssi = $args0.RawSignalStrengthInDBm
    "HIT|$addr|[$name]|$uuids|${rssi}dBm" | Out-File $hitsFile -Append -Encoding ascii
} | Out-Null

"watcher starting (30s)..."
$watcher.Start()
Start-Sleep -Seconds 30
$watcher.Stop()
"watcher stopped."

$hits = Get-Content $hitsFile -ErrorAction SilentlyContinue
if (-not $hits) { "NO ADVERTISEMENTS SEEN AT ALL (radio may be off or no LE traffic)" }
else {
    "total: $($hits.Count) advertisement packets"
    ""
    "== HIDPad / HID-service related =="
    $rel = $hits | Select-String -Pattern 'HIDPad|00001812|1812-'
    if ($rel) { $rel | Select-Object -First 10 | ForEach-Object { $_.Line } }
    else { "none matching HIDPad/1812" }
    ""
    "== sample of other traffic (first 8) =="
    $hits | Select-Object -First 8 | ForEach-Object { $_ }
}
