# HIDPad

把越狱 iPhone 变成一台**标准蓝牙键盘 / 鼠标 / 触控板**：其他设备（Windows / macOS / Linux / Android / iPad…）在系统蓝牙里直接配对 `HIDPad`，无需在对端安装任何软件。

- 技术路线：CoreBluetooth `CBPeripheralManager` 手工构建 **HID over GATT (HOGP)** 服务树，纯公开 API
- 目标系统：iOS 13+（theos 构建，arm64，rootful 越狱侧载）
- 参考 GATT 实现要点见 [HIDEngine.m](HIDEngine.m) 头部注释

## 已知关键坑（都来自公开已验证实现）

1. `CBPeripheralManager` 拒绝短形式服务 UUID `1812`（`uuidNotAllowed`），**完整 128 位形式可以发布**
2. 广播包里反而要用短形式（31 字节 legacy 广播装不下 128 位 UUID + 名字）
3. `0x2908` Report Reference 描述符文档说不支持，实际可用；没有它主机不会订阅 Report 特征
4. Report 特征必须带 `*EncryptionRequired` 属性/权限，否则主机连上后不触发绑定、HID 初始化停滞
5. 新订阅要立刻回一条基线报告，部分主机不等首包就卡住
6. 改过 Report Map 后要在对端"删除设备"重新配对（主机缓存 GATT）

## 构建

GitHub Actions 自动构建（ubuntu + theos 官方安装脚本），push 到 `main` 即触发，产物在 Actions Artifacts 的 `HIDPad-ipa`。

## 安装到越狱设备（rootful / checkra1n）

```sh
# PC 上（需能 SSH 到设备）
python push_file.py HIDPad.ipa /var/mobile/Documents/HIDPad.ipa
python devssh.py "sh /tmp/install_ipa_generic.sh /var/mobile/Documents/HIDPad.ipa" 600
```

`install_ipa_generic.sh` 为设备端通用安装脚本（解包 /Applications、修权限、ldid 假签、uicache、respring）。首次启动会弹蓝牙权限，请允许。

## 使用

1. 手机打开 HIDPad，点「启动」，状态显示"广播：进行中"
2. 对端设备蓝牙设置里搜索并配对 `HIDPad`
3. 配对成功后：
   - 触控板区：单指滑动移动光标，轻点左键，双指点按右键，双指上下滚动
   - 按钮：方向键、空格、回车、hello、主屏/返回（AC Home/Back）、音量/播放（媒体键）、左/右键

## 参考 / 致谢

本项目实现参考了以下公开项目（思路与实测结论）：

- [jqssun/darwin-bt-remote](https://github.com/jqssun/darwin-bt-remote)（AGPL-3.0）—— HOGP 服务树构建顺序、订阅/通知状态机、boot 报告处理
- [sryo/clak](https://github.com/sryo/clak) —— 128 位 UUID 绕过、0x2908 描述符、加密触发绑定等结论（见其 docs/corebluetooth-hid-notes.md）
- [dlsnf/btpad](https://github.com/dlsnf/btpad) —— 组合报告描述符布局（鼠标+AC+消费+键盘）与触控手势分类
- [conath 的 gist](https://gist.github.com/conath/c606d95d58bbcb50e9715864eeeecf07) —— 早期完整实现与社区实测记录（Windows/Android 配对验证）

许可证：[AGPL-3.0](LICENSE)。
