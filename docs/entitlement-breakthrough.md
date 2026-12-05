# 突破：iOS 13.6.1 HID 服务发布已解锁（entitlements）

> 2026-12-05 晚，接续 docs/ios13-gatt-blocklist.md 的实验

## 结论

iOS 13 的 `1812` 服务发布黑名单是**按客户端 entitlement 授权放行**的，不是一刀切。
给可执行文件嵌入以下 entitlements 后（ldid 假签携带），HID(1812) 长短两种形式、
180F 电池服务全部变为 **ACCEPTED**：

```xml
<key>com.apple.bluetooth.system</key><true/>
<key>com.apple.bluetooth.internal</key><true/>
<key>platform-application</key><true/>
```

签名命令：`ldid -Sent.plist /tmp/hidtoold`

## 验证链（全自动，无需人在手机旁）

1. `/tmp/hidtoold`（daemon 模式）→ CB PoweredOn → 暖场服务 + **HID 服务（长形式）发布成功** → 广播启动
2. PC（bleak）扫描看到：`name=HIDPad uuids=['00001812-...']`（RSSI -61）
3. 未配对客户端 GATT 枚举只能看到系统自带的 1800/1801/180F/180A —— **1812/FFA0 对未加密链路隐藏**（加密特征生效），必须配对后才能使用

## 其它发现

- bluetoothd 内有明确的日志字符串：`Session "%s" is not entitled to publish built-in service %s`
- `com.apple.BTServer.allowRestrictedServices` defaults 开关对本黑名单**无效**
- 黑名单 = 系统自身 GATT 服务器已占用的服务（GAP/GATT/Battery/DIS/HID/Current Time 等），与 clak 笔记推断一致
- 设备的 GAP Device Name 是 "iPhone"（系统占用），广播包里的 "HIDPad" 只是广告名

## 剩余工作

Windows 侧配对：`DevicePairingKinds.NONE`(Just Works) 与 `CONFIRM_ONLY` 两种声明均返回
`DevicePairingResultStatus.FAILED(19)`（自定义配对处理器未被触发，SMP 层被拒）。
疑似需要手机解锁后在 iOS 配对提示上确认（数字比较仪式）。
下一步：手机解锁状态下重新发起 `tools/pair_winsdk.py` 配对，手机端点"配对"或回读 PIN 码
（写入 `hidpad/pin.txt` 后重跑即可自动输入）。
