# iOS 13.6.1 CoreBluetooth GATT 服务黑名单实测

> 实测时间：2026-12-05 18:45 (Asia/Shanghai)
> 设备：iPhone 11 (iPhone12,1) / iOS 13.6.1 (17G80) / checkra1n rootful
> 测试进程：`hidtoold` root 守护进程（无 UIApplication、无蓝牙授权、ldid 假签）
> 方法：`/tmp/hidtoold probe`（源码 `hidtool.m` 的 `HIDPAD_PROBE` 模式），顺序 `addService:` 并记录 `didAddService:error:` 结果

## 结果

| UUID（形式） | 标准服务 | 结果 |
|---|---|---|
| FFA1（短） | 自定义 | ✅ ACCEPTED |
| FFA2（长） | 自定义 | ✅ ACCEPTED |
| 180D（短） | Heart Rate | ✅ ACCEPTED |
| 180F（短） | Battery | ❌ REJECTED code=8 uuidNotAllowed |
| 180A（短） | Device Information | ❌ REJECTED code=8 |
| **1812（短）** | **Human Interface Device** | ❌ **REJECTED code=8** |
| 1801（短） | Generic Attribute | ❌ REJECTED code=8 |
| 1805（短） | Current Time | ❌ REJECTED code=8 |
| **1812（长）** | **Human Interface Device** | ❌ **REJECTED code=8** |

## 结论

1. **iOS 13.6.1 存在 GATT 服务发布黑名单**，内容与 [sryo/clak 笔记](https://github.com/sryo/clak/blob/main/docs/corebluetooth-hid-notes.md)在 macOS 27.2 上记录的名单（1800/1801/1805/180A/180F/1812/181E）高度一致——本实验验证了其中 1801/1805/180A/180F/1812 全部拒绝、180D 放行、自定义 UUID 放行。
2. **长形式（完整 128 位）同样被拒**。iOS 13 的校验显然先把短形式解析成规范 128 位再比对黑名单。这推翻了两个流行说法：
   - conath gist 的 "As of iOS 14, the services are blocked"——iOS 13.6.1 就已封禁；
   - "短形式可以绕过"——不存在的绕过，至少对 iOS 13.6.1 如此。
3. **与进程权限无关**：同一进程发布自定义服务（长短形式）和 Heart Rate 服务全部放行，唯独黑名单内的服务被拒。因此"给 app 蓝牙授权就能发布 HID"的假说不成立。
4. **发布阶段校验发生在 bluetoothd 侧**（拒绝通过异步 `didAddService:error:` 返回，而非客户端同步异常），CoreBluetooth 客户端 hook 无法绕过。

## 对 HIDPad 项目的影响

纯公开 API（CoreBluetooth）路线在 iOS 13 上**无法**伪装成 HID 设备。剩余可行路径：

| 路径 | 工作量 | 说明 |
|---|---|---|
| hook bluetoothd（Substitute 注入，摘除黑名单校验） | 大（需逆向 bluetoothd 定位校验函数） | 越狱设备专属，成功后纯软件方案完全成立 |
| 升级 iOS 15/16 + palera1n 重越狱 + 用 [darwin-bt-remote](https://github.com/jqssun/darwin-bt-remote)（iOS 15+ 可装） | 中（设备形态变化，数据需备份） | 现成开源 App 直接用 |
| ESP32 等硬件桥（手机 UI → 桥 → HID） | 中（需购硬件） | 免越狱生态成熟 |

## 复现

```sh
# PC
python push_file.py hidpad/artifact/hidtoold /tmp/hidtoold
python devssh.py "ldid -S /tmp/hidtoold; chmod +x /tmp/hidtoold; /tmp/hidtoold probe &"
python devssh.py "cat /tmp/hidpad_status.log"
```
