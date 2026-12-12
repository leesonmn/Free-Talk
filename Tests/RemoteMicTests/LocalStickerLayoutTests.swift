import AppKit
import Foundation
import Testing
@testable import RemoteMic

@Suite(.serialized)
struct LocalStickerLayoutTests {
    private func withRemote(
        _ model: XiaomiRemoteModel, check: (AppSettings, UserDefaults, UUID) throws -> Void
    ) throws {
        let suite = "LocalStickerLayoutTests." + UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let settings = AppSettings(defaults: defaults)
        let id = settings.registerBluetoothRemote(identifier: UUID())
        settings.updateRemoteProfileModel(id, model: model)
        settings.selectRemoteProfile(id)
        settings.customMappingEnabled = false
        try check(settings, defaults, id)
    }

    @Test func neverChangesAnotherModel() throws {
        try withRemote(.rc003) { settings, defaults, _ in
            let result = LocalStickerLayout.apply(settings, defaults: defaults, force: true) { _, _ in
                Issue.record("A different model must not start application lookup")
                return nil
            }
            #expect(result == .wrongDevice)
            #expect(!settings.customMappingEnabled)
        }
    }

    @Test func missingApplicationsLeaveBindingsUntouched() throws {
        try withRemote(.rc001) { settings, defaults, id in
            settings.setBaseBinding(.init(action: .escape, shortcut: nil), for: .back,
                                    trigger: .singleClick, profileID: id)
            let before = settings.unifiedBaseBindings
            let profiles = settings.customApplicationProfiles
            let result = LocalStickerLayout.apply(settings, defaults: defaults) { _, _ in nil }
            #expect(result == .missing(["抖音", "LibTV", "Grok Bot", "微信", "ChatGPT", "Antigravity"]))
            #expect(settings.unifiedBaseBindings == before)
            #expect(settings.customApplicationProfiles == profiles)
            #expect(!settings.customMappingEnabled)
            #expect(AppSettings(defaults: defaults).action(for: .back) == .escape)
        }
    }

    // This opt-in check resolves the installed bundles, intercepting all dispatches.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["SAYALL_TEST_LAYOUT"] == "1"))
    @MainActor func rc001ResolvesInstalledAppsOnceAndKeepsUnlabelledButtons() throws {
        try withRemote(.rc001) { settings, defaults, id in
            let space = CustomKeyboardShortcut(keyCode: 49, modifierFlags: [], keyLabel: "Space")
            settings.setBaseBinding(.init(action: .customShortcut, shortcut: space), for: .ok,
                                    trigger: .singleClick, profileID: id)
            settings.setHoldMode(.repeatSingle, for: .back)
            let preserved: [RemoteButton] = [.up, .down, .ok, .volumeUp, .volumeDown]
            let original = preserved.map { settings.configuredAction(for: $0, trigger: .singleClick) }
            let modes = preserved.map { settings.interactionSnapshot(for: $0, profileID: id).mode }
            let previous = settings.unifiedBaseBindings
            let profiles = settings.customApplicationProfiles
            let incomplete = LocalStickerLayout.apply(settings, defaults: defaults) { bundle, file in
                if bundle == "com.google.antigravity" { return nil }
                return LocalStickerLayout.application(bundle, file)
            }
            #expect(incomplete == .missing(["Antigravity"]))
            #expect(settings.unifiedBaseBindings == previous)
            #expect(settings.customApplicationProfiles == profiles)
            #expect(!settings.customMappingEnabled)

            let result = LocalStickerLayout.apply(settings, defaults: defaults)
            try #require(result == .saved)
            let loaded = AppSettings(defaults: defaults)
            try #require(loaded.selectedRemoteProfileID == id)
            #expect(loaded.customMappingEnabled)
            let after = preserved.map { loaded.configuredAction(for: $0, trigger: .singleClick) }
            let afterModes = preserved.map { loaded.interactionSnapshot(for: $0, profileID: id).mode }
            #expect(after == original)
            #expect(afterModes == modes)
            let expected: [(RemoteButton, String, String)] = [
                (.power, "抖音", "com.bytedance.douyin.desktop"),
                (.left, "LibTV", "com.liblib.libtvdesktop"),
                (.right, "Grok Bot", "com.anysphere.sand"),
                (.home, "WeChat", "com.tencent.xinWeChat"),
                (.menu, "ChatGPT", "com.openai.codex"),
                (.tv, "Antigravity", "com.google.antigravity"),
            ]
            for (button, file, bundle) in expected {
                let binding = loaded.configuredAction(for: button, trigger: .singleClick)
                try #require(binding.action == .openCustomApplication)
                let profile = try #require(loaded.customApplicationProfile(id: binding.applicationProfileID))
                #expect(profile.bundleIdentifier == bundle)
                #expect(profile.focusStrategy == .none)
                #expect(loaded.interactionSnapshot(for: button, profileID: id).mode == .once)
                var opened: [URL] = []
                let sent = KeyboardInjector.send(
                    .openCustomApplication, applicationProfile: profile, frontmostApplication: { nil },
                    customApplicationOpener: { url, _, completion in
                        opened.append(url)
                        completion(42, nil)
                    },
                    customApplicationFocuser: { _, _, _ in Issue.record("Unexpected focus request") },
                    keyPoster: { _, _ in Issue.record("Unexpected key event") }
                )
                #expect(sent)
                #expect(opened.map(\.path) == ["/Applications/\(file).app"])
                #expect(NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundle) != nil)
            }
            let back = loaded.configuredAction(for: .back, trigger: .singleClick)
            try #require(back.action == .showDesktop)
            #expect(loaded.interactionSnapshot(for: .back, profileID: id).mode == .once)
            var events: [(CGKeyCode, CGEventFlags)] = []
            let sent = KeyboardInjector.send(.showDesktop, accessibilityTrusted: { true },
                                             keyPoster: { events.append(($0, $1)) })
            #expect(sent)
            try #require(events.count == 1)
            #expect(events[0].0 == 103)
            #expect(events[0].1 == .maskSecondaryFn)

            loaded.setBaseBinding(.init(action: .escape, shortcut: nil), for: .tv,
                                  trigger: .singleClick, profileID: id)
            let repeated = LocalStickerLayout.apply(loaded, defaults: defaults) { _, _ in
                Issue.record("Automatic setup must not overwrite a later edit")
                return nil
            }
            #expect(repeated == .unchanged)
            #expect(loaded.action(for: .tv) == .escape)
        }
    }
}
