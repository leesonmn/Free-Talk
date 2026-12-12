# Free Talk 2.0.21-free.1 · 技术说明

Free Talk 是基于 [SayAll 2.0.21](https://github.com/HD838A/remote-mic-app/tree/v2.0.21) 的独立开源分支，代码沿用 GPL-3.0-only，永久免费。适用于 Apple 芯片 Mac 和 macOS 26 及以上版本。发布包采用本地临时签名，未经 Apple 公证。

## 按住语音键后会发生什么

1. Free Talk 通过蓝牙连接小米 RC001 或 RC003。按键事件和麦克风音频分开检测。应用把 ATVV 语音数据解码为 16 kHz 单声道 PCM。
2. 默认的“本机普通话”在松开语音键后调用 macOS 安装的普通话模型。应用使用 SpeechAnalyzer，优先选择 SpeechTranscriber，也可使用 DictationTranscriber。无需豆包或虚拟麦克风。
3. 引导页直接显示本次结果。日常输入前，应用会核对目标应用、文本框及可获取的光标位置。如果焦点改变或无法确认目标，会显示结果供手动复制。

选择“外部输入法”后，识别由第三方工具完成。以豆包为例，两端都设为按住右 Command，并将 Free Talk 输出与豆包麦克风都设为 MiRemoteV 2ch。应用不附带这个驱动，请参考[上游项目](https://github.com/HD838A/remote-mic-app)。第三方工具按其自身设置处理音频。

## Technical notes

Free Talk is a permanently free, independent GPL-3.0-only fork of SayAll 2.0.21 for Apple silicon and macOS 26 or later. The app is ad hoc signed and has not been notarized by Apple.

The app checks button events separately from microphone audio. It decodes Xiaomi RC001 or RC003 ATVV audio to 16 kHz mono PCM. By default, releasing the button starts on-device Mandarin recognition using an installed macOS speech model. The setup screen shows the result directly. After setup, Free Talk checks the original input field and selection before inserting text. If it cannot confirm the destination, it offers manual copying.

External recognition sends audio to the selected virtual device. For Doubao Input Method, use right Command on both sides and select MiRemoteV 2ch for output and microphone input. See the [upstream driver information](https://github.com/HD838A/remote-mic-app). The driver is separate.

[下载版本 / Releases](https://github.com/leesonmn/Free-Talk/releases/latest) · [反馈问题 / Issues](https://github.com/leesonmn/Free-Talk/issues)
