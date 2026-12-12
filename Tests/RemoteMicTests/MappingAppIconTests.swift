import AppKit
import Testing
@testable import RemoteMic

extension LocalStickerLayoutTests {
    @Test @MainActor func iconsFollowBindingsAcrossTriggersAndRelaunch() throws {
        let name = "FreeTalk.IconTests." + UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let settings = AppSettings(defaults: defaults)
        let remote = settings.registerBluetoothRemote(identifier: UUID())
        settings.updateRemoteProfileModel(remote, model: .rc001)
        settings.selectRemoteProfile(remote)
        let finder = "com.apple.finder"
        let edit = "com.apple.TextEdit"
        let finderURL = try #require(NSWorkspace.shared.urlForApplication(withBundleIdentifier: finder))
        let editURL = try #require(NSWorkspace.shared.urlForApplication(withBundleIdentifier: edit))
        let first = settings.addCustomApplicationProfile(.init(displayName:"Finder",bundleIdentifier:finder,applicationPath:finderURL.path))
        // Wrong saved path, as after an import. Resolve by bundle identifier.
        let second = settings.addCustomApplicationProfile(.init(displayName:"TextEdit",bundleIdentifier:edit,applicationPath:finderURL.path))
        func app(_ id: UUID) -> ConfiguredButtonAction {
            .init(action:.openCustomApplication,shortcut:nil,applicationProfileID:id)
        }
        let cache = MappingIconCache()
        func target(_ model:AppSettings, _ gesture:ButtonTrigger) -> MappingApplication? {
            let resolved=model.configuredAction(for:.menu,trigger:gesture)
            return MappingApplication(resolved) { model.customApplicationProfile(id:$0) }
        }
        for trigger in ButtonTrigger.allCases {
            settings.setBaseBinding(app(first),for:.menu,trigger:trigger,profileID:remote)
            let f = try #require(target(settings,trigger))
            #expect(f.url?.path == finderURL.path)
            let before = try #require(cache.image(for:f))
            settings.setBaseBinding(app(second),for:.menu,trigger:trigger,profileID:remote)
            let t = try #require(target(settings,trigger))
            #expect(t.url?.path == editURL.path)
            let after = try #require(cache.image(for:t))
            #expect(before !== after)
            #expect(cache.image(for:t) === after)
            #expect(target(AppSettings(defaults:defaults),trigger) == t)
            settings.setBaseBinding(.disabled,for:.menu,trigger:trigger,profileID:remote)
            #expect(cache.image(for:target(settings,trigger)) == nil)
        }
        #expect(MappingApplication(app(UUID()),profile:{_ in nil}) == nil)
        let preset = MappingApplication(.init(action:.openSafari,shortcut:nil),profile:{_ in nil})
        #expect(preset?.identifier == "com.apple.Safari")
        #expect(cache.image(for:preset) != nil)
    }
}
