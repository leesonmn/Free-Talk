import AppKit
import ApplicationServices
import Foundation
import SwiftUI

extension DoubaoProbe {
    var detectedMode: VoiceKeyMode? {
        guard holdEnabled == true, let code = holdKeyCode else { return nil }
        return VoiceKeyMode.allCases.first { Int($0.keyCode) == code }
    }

    func warnings(uid: String, mode: VoiceKeyMode) -> [String] {
        var messages: [String] = []
        if globalEnabled == false { messages.append("全局唤起语音已关闭") }
        if holdEnabled == false { messages.append("未启用按住说话") }
        if let code = holdKeyCode, code >= 0, code != Int(mode.keyCode) {
            messages.append("按住说话的快捷键不一致")
        }
        if let microphoneID, microphoneID != uid { messages.append("麦克风与输出设备不一致") }
        return messages
    }
}

/// Capture the identity and selection of the destination, never its contents.
struct LocalTextTarget {
    let pid: pid_t
    let element: AXUIElement
    let range: CFRange?
    private static func attribute(_ element: AXUIElement, _ key: String) -> CFTypeRef? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, key as CFString, &value) == .success else { return nil }
        return value
    }

    static func capture() -> LocalTextTarget? {
        guard !SecureInputMonitor.isEnabled(), AXIsProcessTrusted(),
              let app = NSWorkspace.shared.frontmostApplication,
              app.processIdentifier != getpid() else { return nil }
        let axApp = AXUIElementCreateApplication(app.processIdentifier)
        AXUIElementSetMessagingTimeout(axApp, 0.10)
        guard let raw = attribute(axApp, kAXFocusedUIElementAttribute),
              CFGetTypeID(raw) == AXUIElementGetTypeID() else { return nil }
        let target = raw as! AXUIElement
        AXUIElementSetMessagingTimeout(target, 0.10)
        guard let role = attribute(target, kAXRoleAttribute) as? String,
              ["AXTextArea","AXTextField","AXComboBox"].contains(role),
              attribute(target, kAXSubroleAttribute) as? String != "AXSecureTextField",
              attribute(target, "AXProtectedContent") as? Bool != true,
              attribute(target, kAXEnabledAttribute) as? Bool != false,
              attribute(target, "AXEditable") as? Bool != false else { return nil }
        var selection: CFRange?
        if let value = attribute(target, kAXSelectedTextRangeAttribute), CFGetTypeID(value) == AXValueGetTypeID() {
            var r = CFRange()
            if AXValueGetValue(value as! AXValue, .cfRange, &r) { selection = r }
        }
        return LocalTextTarget(pid: app.processIdentifier, element: target, range: selection)
    }

    func insert(_ text: String) -> Bool {
        guard !text.isEmpty, let current = Self.capture(), current.pid == pid, CFEqual(element,current.element),
              current.range?.location == range?.location, current.range?.length == range?.length else { return false }
        // Never replace the field's entire value and never send Return.
        var canWrite = DarwinBoolean(false)
        if AXUIElementIsAttributeSettable(element, kAXSelectedTextAttribute as CFString, &canWrite) == .success,
           canWrite.boolValue {
            return AXUIElementSetAttributeValue(element, kAXSelectedTextAttribute as CFString, text as CFString) == .success
        }
        guard let source = CGEventSource(stateID: .privateState),
              CGEventSource.flagsState(.combinedSessionState).intersection([.maskCommand,.maskControl,.maskAlternate]).isEmpty
        else { return false }
        var parts = [[UniChar]]()
        for character in text {
            let units = Array(String(character).utf16)
            guard units.count <= 20 else { return false }
            if parts.isEmpty || parts[parts.count-1].count + units.count > 20 { parts.append([]) }
            parts[parts.count-1].append(contentsOf: units)
        }
        for part in parts {
            guard !SecureInputMonitor.isEnabled(), NSWorkspace.shared.frontmostApplication?.processIdentifier == pid,
                  let down = CGEvent(keyboardEventSource: source, virtualKey: 0, keyDown: true),
                  let up = CGEvent(keyboardEventSource: source, virtualKey: 0, keyDown: false) else { return false }
            for event in [down, up] {
                event.flags = []
                part.withUnsafeBufferPointer { event.keyboardSetUnicodeString(stringLength: part.count, unicodeString: $0.baseAddress!) }
                event.postToPid(pid)
            }
        }
        return true
    }
}

struct LocalSpeechResult: Equatable {
    var id: UUID
    var text: String
}

/// One buffer per physical hold. Results are accepted only for the matching hold.
struct LocalSpeechBuffer {
    private(set) var id = UUID()
    private(set) var active = false
    private(set) var overflow = false
    private(set) var samples: [Int16] = []
    let maxSamples: Int
    init(maxSamples: Int = 16_000 * 600) { self.maxSamples = maxSamples }

    mutating func start() {
        cancel()
        active = true
    }
    mutating func append(_ pcm: [Int16]) {
        guard active, !overflow else { return }
        guard pcm.count <= maxSamples - samples.count else { overflow = true; return }
        samples.append(contentsOf: pcm)
    }
    mutating func take() -> [Int16] {
        active = false
        defer { samples = [] }
        return samples
    }
    mutating func cancel() {
        id = UUID()
        samples = []
        active = false
        overflow = false
    }
}

struct LocalSpeechCard: View {
    @ObservedObject var model: BridgeAppModel
    @EnvironmentObject private var localization: LocalizationStore
    var showLastStatus = false
    @State private var snapshot: DoubaoProbe?
    var body: some View {
        let enabled = model.localMandarinEnabled
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Label("小米语音键", systemImage: "waveform")
                    .font(.system(size: 13, weight: .semibold))
                Spacer()
                Picker("识别方式", selection: Binding(
                    get: { model.localMandarinEnabled },
                    set: { model.setLocalMandarin($0) }
                )) {
                    Text("本机普通话").tag(true)
                    Text("外部输入法").tag(false)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 216)
                .disabled(model.isStreaming || model.localRecognizing)
            }
            if enabled {
                Text("按住语音键说话，松开后由 Mac 离线识别。无需切换输入法，也无需开启豆包全局唤起。")
                    .foregroundStyle(.secondary)
            } else if model.settings.onboardingVoiceTool == .doubao, let snapshot {
                doubaoDetails(snapshot)
            } else {
                Text("使用下方配置的语音工具，将声音送到选中的虚拟麦克风。").foregroundStyle(.secondary)
            }
            if showLastStatus, enabled, !model.localStatus.isEmpty {
                Text(model.localStatus).foregroundStyle(.secondary)
                if model.localNeedsReconnect {
                    Button("重新连接") { model.retryLocalVoiceLink() }.disabled(model.isStreaming)
                }
            }
        }
        .font(.system(size: 12))
        .fixedSize(horizontal: false, vertical: true)
        .padding(12)
        .background(Color.accentColor.opacity(0.075), in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.accentColor.opacity(0.22)))
        .onAppear { if !enabled { snapshot = DoubaoProbe.read() } }
        .onChange(of: enabled) { value in if !value { snapshot = DoubaoProbe.read() } }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            if !enabled && !model.isStreaming { snapshot = DoubaoProbe.read() }
        }
    }

    @ViewBuilder private func doubaoDetails(_ snapshot: DoubaoProbe) -> some View {
        let issues: [String] = snapshot.warnings(uid: model.settings.selectedAudioDeviceUID, mode: model.settings.voiceKeyMode)
        let message = "豆包保存的设置显示" + issues.joined(separator: "、") + "。"
                if issues.isEmpty {
                    Text("已读取豆包的保存设置。请试说一句，确认能出字。").foregroundStyle(.secondary)
                } else {
                    Label(message, systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                }
                HStack {
                    if let mode = snapshot.detectedMode {
                        Text("按住说话键  " + localization.text(mode.localizationKey))
                        if mode != model.settings.voiceKeyMode {
                            Button("匹配按键") { model.setVoiceKeyMode(mode) }.disabled(model.isStreaming)
                        }
                    }
                    Spacer()
                    Button("重新检测") { self.snapshot = DoubaoProbe.read() }
                }
    }
}
