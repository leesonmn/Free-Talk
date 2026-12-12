import AppKit
import Foundation

/// The physical legends on this RC001. Resolve bundle identities on the current Mac
/// before writing anything. No recordings, field targets or shortcuts are imported.
enum LocalStickerLayout {
    static let apps: [(button: RemoteButton, name: String, bundle: String, file: String)] = [
        (.power, "抖音", "com.bytedance.douyin.desktop", "抖音"),
        (.left, "LibTV", "com.liblib.libtvdesktop", "LibTV"),
        (.right, "Grok Bot", "com.anysphere.sand", "Grok Bot"),
        (.home, "微信", "com.tencent.xinWeChat", "WeChat"),
        (.menu, "ChatGPT", "com.openai.codex", "ChatGPT"),
        (.tv, "Antigravity", "com.google.antigravity", "Antigravity")
    ]
    static let summary = "左上键打开抖音。方向环左侧打开 LibTV，右侧打开 Grok Bot。下方左列从上到下为显示桌面、微信和 ChatGPT，右下角为 Antigravity。语音、上下、确认和音量键保持原设置。"

    static func application(_ bundle: String, _ file: String) -> URL? {
        let url = URL(fileURLWithPath: "/Applications/\(file).app")
        if Bundle(url: url)?.bundleIdentifier == bundle { return url }
        return NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundle)
    }

    enum Result: Equatable {
        case saved, unchanged, wrongDevice, missing([String]), failed
    }

    static func apply(_ settings: AppSettings, defaults: UserDefaults = .standard, force: Bool = false,
                      locate: (String, String) -> URL? = application) -> Result {
        guard let device = settings.selectedRemoteProfile, device.model == .rc001 else { return .wrongDevice }
        let flag = "local.rc001.stickers.v1.\(device.id.uuidString)"
        guard force || !defaults.bool(forKey: flag) else { return .unchanged }
        guard settings.localMappingsWritable else { return .failed }
        var resolved: [(RemoteButton, CustomApplicationProfile)] = []
        var missing: [String] = []
        for item in apps {
            guard let url = locate(item.bundle, item.file),
                  Bundle(url: url)?.bundleIdentifier == item.bundle else {
                missing.append(item.name)
                continue
            }
            let existing = settings.customApplicationProfiles.first {
                $0.bundleIdentifier == item.bundle && $0.focusStrategy == .none && $0.applicationPath == url.path
            }
            let profile = existing ?? CustomApplicationProfile(
                displayName: item.name, bundleIdentifier: item.bundle, applicationPath: url.path
            )
            resolved.append((item.button, profile))
        }
        guard missing.isEmpty else { return .missing(missing) }
        var bindings: [(RemoteButton, ConfiguredButtonAction)] = [(.back, .init(action: .showDesktop, shortcut: nil))]
        for (button, profile) in resolved {
            if settings.customApplicationProfile(id: profile.id) == nil {
                settings.addCustomApplicationProfile(profile)
            }
            bindings.append((button, .init(action: .openCustomApplication, shortcut: nil, applicationProfileID: profile.id)))
        }
        for (button, binding) in bindings {
            guard settings.writeBaseBinding(binding, for: button, trigger: .singleClick, profileID: device.id)
            else { return .failed }
            settings.setHoldMode(.once, for: button)
        }
        settings.customMappingEnabled = true
        guard bindings.allSatisfy({ settings.configuredAction(for: $0.0, trigger: .singleClick) == $0.1 }),
              let data = defaults.data(forKey: "customApplicationProfiles"),
              let stored = try? JSONDecoder().decode([CustomApplicationProfile].self, from: data),
              resolved.allSatisfy({ stored.contains($0.1) }) else { return .failed }
        defaults.set(true, forKey: flag)
        return .saved
    }
}
