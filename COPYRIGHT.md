# Copyright

**Free Talk** · 2026-12-13

Free Talk contributors 基于 SayAll 2.0.21 公开源代码（提交 `95541de07a6bc04f91956cf0657bb4d11408fd16`）修改并独立发布，沿用 GPL-3.0-only。修改包括 macOS 本机听写与文字插入、外部输入法诊断、遥控器贴纸键位、独立构建和界面。Free Talk 图标为本项目独立生成，遥控器示意图由 LocalBuild/DrawRemotes.swift 生成。本项目不含下文列出的上游专有应用图标。

## 上游版权声明

**SayAll**

Copyright (C) 2026 SayAll contributors

本程序是一个 macOS 适配版本，其实现参考了 GPL-3.0-only 项目 [xxb26553663-star/remote-bridge-hub](https://github.com/xxb26553663-star/remote-bridge-hub)，参考提交为 `8a93f321ac71a602300c6cd77f7256fa4b63068e`。

本项目的改动包括：

- 带 Dock 与菜单栏入口的原生 SwiftUI/AppKit macOS 应用；
- CoreBluetooth 连接与状态管理；
- CoreAudio 输出设备选择；
- IOHID 权限、按键读取与 macOS 动作注入；
- macOS 构建、测试、安装和发布流程；
- 从固定 BlackHole 源码构建的 `MiRemoteV2ch.driver` 豆包兼容方案。

本适配作品的软件代码按 `GPL-3.0-only` 发布。完整许可见 [LICENSE.md](LICENSE.md)，第三方来源和归属见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。

## App Logo

以下 App Logo 是独立的专有品牌资产，不属于 `GPL-3.0-only` 授权范围：

- `Resources/AppIcon.png`；
- `Resources/AppIcon.icns`；
- `Resources/AppIcons/faceted-duck.png`；
- 由上述文件生成或演绎的版本。
允许在未经修改的无线麦官方源码和官方发行版本中原样分发。用于其他应用、Fork、修改版本、产品或品牌标识时，必须事先取得版权所有者的书面授权。完整条款见 [LOGO-LICENSE.md](LOGO-LICENSE.md)。

本声明不覆盖菜单栏状态图标、程序代码或未在上述列表中明确列出的其他项目资源。
