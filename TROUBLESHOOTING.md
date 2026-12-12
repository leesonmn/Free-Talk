# Free Talk 2.0.21-free.2 · 语音键不出字

先在“试一下”选择“本机普通话”。点击输入框，按住语音键说“今天天气很好”，松开后等文字出现。按出现问题的步骤排查。

- **按键没有反应**　退出正在使用同一遥控器的 SayAll。在 Free Talk 里确认设备已连接，并检查 Free Talk 的蓝牙、输入监控和辅助功能权限。
- **按键有反应，收不到声音**　松开按键，点“重新连接”。等应用显示已连接再按住说一句完整的话。
- **有声音，听写失败**　在“系统设置 → 键盘 → 听写”中添加“普通话（中国大陆）”，等模型准备好再试。
- **引导能出字，其他应用不行**　在“文本编辑”里新建文稿，点击空白处再试。识别期间保持焦点和光标不动。密码框不支持自动写入。
- **只有豆包不出字**　选择“外部输入法”。两端都用按住右 Command，豆包开启全局唤起语音。Free Talk 输出和豆包麦克风都选 MiRemoteV 2ch，点“重新检测”。驱动需另行获取，请看[上游说明](https://github.com/HD838A/remote-mic-app)。

## No text after speaking

Start with the default on-device Mandarin option. Click the test field, hold the voice button, speak a full Mandarin sentence and release.

- **No button event** — Quit other apps using the remote. Confirm the connection in Free Talk and check Bluetooth, Input Monitoring and Accessibility permissions.
- **No audio** — Release the button and choose Reconnect. Wait for the connection before trying again.
- **Audio but no transcript** — Add Mandarin (China mainland) under System Settings → Keyboard → Dictation and wait for the model.
- **Only setup works** — Test in a new TextEdit document. Keep the original field and cursor in place. Password fields are excluded.
- **Only Doubao fails** — In external mode, match right Command and MiRemoteV 2ch on both sides. Enable global voice activation in Doubao. See the [upstream driver information](https://github.com/HD838A/remote-mic-app).

[反馈问题 / Report an issue](https://github.com/leesonmn/Free-Talk/issues) · 请提供 macOS 版本、遥控器型号和失败步骤。Include your macOS version, remote model and failed step. Omit private text and device IDs.
