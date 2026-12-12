<div align="center">
  <img src="LocalBuild/FreeTalk.png" width="132" height="132" alt="Free Talk">
  <h1>Free Talk · 永久免费</h1>
  <p><strong>把小米蓝牙遥控器变成 Mac 上的无线麦克风和快捷键面板。</strong></p>
  <p>按住说话，松开出字。用方向键切换常用应用，抬手就能控制音量和显示桌面。</p>
  <p><a href="https://github.com/leesonmn/Free-Talk/releases/latest"><strong>下载 Mac 版</strong></a>　·　<a href="#快速上手">快速上手</a>　·　<a href="TROUBLESHOOTING.md">排查问题</a>　·　<a href="https://github.com/leesonmn/Free-Talk/issues">反馈</a></p>
</div>

> **Free Talk 永久免费，开源，无订阅、无会员费。** 使用本项目提供的功能无需购买激活码。遥控器需自备，豆包等第三方服务的收费和数据处理规则由各自提供方决定。

## 一支遥控器，三种用法

### 按住说，松开写

把光标放在聊天框、文稿或代码编辑器里，按住遥控器右上角的语音键，说完松开。Free Talk 提供两种识别方式。

| 方式 | 适合谁 | 需要什么 |
| --- | --- | --- |
| **本机普通话** | 想在 Mac 上离线听写 | 已安装的简体中文普通话听写模型。遥控器的声音直接交给 macOS 识别 |
| **外部输入法** | 已经习惯豆包输入法 | 豆包的“按住说话”快捷键，以及两边都选中的同一台虚拟音频设备 |

本机模式会检查光标是否还在原来的输入框。无法确认时会显示识别结果，供你手动复制。Free Talk 不会自动按下回车发送消息。

### 不用离开椅子，也能切换应用

在“按键”页选择遥控器上的实体键，就能设置单击、双击或长按。你可以把常用 App 放在拇指最容易按到的地方，也可以绑定键盘快捷键和系统操作。

**一眼认出每个键打开的应用。** 单击、双击和长按会分别显示你选中的 Mac 应用图标和名称。换绑后图标随即更新。

<table>
  <tr>
    <td align="center"><img src="Resources/RC001-remote-photo.png" width="170" alt="RC001 按键示意"><br>RC001</td>
    <td>
      <strong>可选的贴纸键位示例</strong><br><br>
      左上角打开抖音，右上角按住听写。<br>
      方向环左侧打开 LibTV，右侧打开 Grok Bot。<br>
      下方左列依次为显示桌面、微信和 ChatGPT。<br>
      右下角 TV 键打开 Antigravity。<br><br>
      从菜单栏选择“小米遥控器贴纸键位…”可应用此预设。预设会先检查六个应用是否齐全。也可以单独设置任意键。
    </td>
    <td align="center"><img src="Resources/RC003-remote-photo.png" width="170" alt="RC003 按键示意"><br>RC003</td>
  </tr>
</table>

### 需要时再打开“回眸”

开启“记录回眸”后，可按日期和应用查找本机保存的语音转写结果。原始录音另有独立开关。记录和录音默认关闭。

“本地 Agent 访问”可为 Codex 等工具创建独立、可撤销的只读 MCP 授权。只在你授权后，客户端才能读取回眸。第三方客户端可能会把读取到的文字发送给它的服务提供商。

## 快速上手

1. 准备一台 **Apple 芯片、macOS 26 或更高版本**的 Mac，以及小米蓝牙遥控器 2 或 2 Pro（RC001 / RC003）。本次实机验证使用 RC001。
2. 从 [Releases](https://github.com/leesonmn/Free-Talk/releases/latest) 下载应用压缩包，解压后把 **Free Talk.app** 拖到“应用程序”。这是本地签名构建，尚未经过 Apple 公证。也可以从下方源码自行构建。
3. 打开 Free Talk，按照引导配对遥控器，并按需允许蓝牙、输入监控和辅助功能。请退出其他占用同一只遥控器的程序。
4. 在“连接与语音”里选择识别方式。在测试框中按住麦克风键，完整说一句话，再松开。看到文字后，试着按几颗常用按键。

### 我想用豆包输入法

1. 安装并切换到豆包输入法，将语音输入设为“按住说话”，例如按住右 Command。
2. 在 Free Talk 里选 **连接与语音 → 外部输入法**。核对按键，确认和豆包的快捷键相同。
3. 将 Free Talk 的语音输出和豆包的麦克风都设为 **MiRemoteV 2ch**。此版本不附带驱动，已有兼容驱动的 Mac 可以继续使用。驱动来源和说明见[上游项目](https://github.com/HD838A/remote-mic-app)。
4. 先在豆包输入法已选中的情况下试说。若希望在其他输入法下直接唤起豆包，可在豆包设置里开启“全局唤起语音”。

**只切换 Mac 菜单栏里的输入法不会改变 Free Talk 的识别方式。** 选中“本机普通话”时，语音由 Mac 直接处理。

## 从源码构建

使用 Apple 芯片 Mac 和 Xcode 命令行工具。本版本验证环境为 Xcode 27.2。首次构建会下载并校验固定版本的 Sparkle 框架，无需安装原版应用或提供账号。

~~~sh
git clone https://github.com/leesonmn/Free-Talk.git
cd Free-Talk
bash compile.sh build
zsh bundle-local.sh
open ".build/Free Talk.app"
~~~

运行定向测试请执行 `bash LocalBuild/check.sh`。语音测试使用系统 Tingting 声音生成测试音频，需本机普通话模型。更多信息见[技术说明](TECHNICAL.md)。

## 项目来源与许可

Free Talk 是基于 [SayAll 2.0.21](https://github.com/HD838A/remote-mic-app/tree/v2.0.21) 公开源码的独立分支。感谢原项目和相关开源贡献者。此分支加入了本机普通话听写、豆包设置检测、可选遥控器贴纸键位和独立图标。上游私有会员组件、组合动作、多套键位自动切换、手机和手表联动等功能未包含在本次发布中。

软件代码按 [GPL-3.0-only](LICENSE.md) 发布。详见[版权声明](COPYRIGHT.md)及[第三方说明](THIRD_PARTY_NOTICES.md)。
