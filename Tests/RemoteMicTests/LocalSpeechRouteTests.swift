import AppKit
import AVFoundation
import Foundation
import Testing
@testable import RemoteMic

@Suite(.serialized) struct LocalSpeechRouteTests {
    @Test func separateEachHoldAndLimitMemory() {
        var audio = LocalSpeechBuffer(maxSamples: 4)
        audio.append([20])
        #expect(audio.samples.isEmpty)
        audio.start()
        let firstID = audio.id
        audio.append([1,2,3])
        audio.append([4,5])
        #expect(audio.overflow)
        #expect(audio.take() == [1,2,3])
        audio.start()
        #expect(audio.id != firstID)
        #expect(!audio.overflow)
        audio.append([9])
        #expect(audio.take() == [9])
        #expect(audio.samples.isEmpty)
    }

    @Test func doubaoMode() {
        let settings = DoubaoProbe(globalEnabled: false, holdKeyCode: 54, microphoneID: "MiRemoteV2ch_UID", holdEnabled: true)
        #expect(settings.detectedMode == .rightCommand)
        #expect(settings.warnings(uid: "MiRemoteV2ch_UID", mode: .rightCommand).count == 1)
        #expect(settings.warnings(uid: "wrong", mode: .function).count == 3)
        #expect(DoubaoProbe.decodePayload(Data([0xff, 0x80])) == nil)
    }

    @Test(.enabled(if: ProcessInfo.processInfo.environment["SAYALL_TEST_WAV"] != nil))
    @MainActor func realEditorAndContinue() async throws {
        _ = NSApplication.shared
        let page = try OnboardingOffscreenFixture(step: .voiceTest, remoteAvailability: .hasRemote,
                controlMethod: .physicalRemote, controlSource: .xiaomiRemote, xiaomiModel: .rc001)
        defer { page.close() }
        let model = page.model
        let peripheral = UUID()
        let profile = page.settings.registerBluetoothRemote(identifier: peripheral)
        page.settings.updateRemoteProfileModel(profile, model: .rc001)
        page.settings.selectRemoteProfile(profile)
        page.settings.selectedAudioDeviceUID = DoubaoAudioDevicePolicy.deviceUID
        page.settleLayout()
        func firstEditor(_ view: NSView) -> NSTextView? {
            if let editor = view as? NSTextView, editor.isEditable { return editor }
            for child in view.subviews {
                if let field = firstEditor(child) { return field }
            }
            return nil
        }
        let editor = try #require(firstEditor(page.window.contentView!))
        #expect(model.localMandarinEnabled)
        page.probe.invoke("continue")
        #expect(page.settings.onboardingStep == .voiceTest)
        model.startLocalXiaomiSession(identifier: peripheral, profileID: profile, operationID: nil)
        page.settleLayout()
        model.finishLocalXiaomiSession()
        page.settleLayout()
        #expect(model.localTestResult == nil)
        page.probe.invoke("continue")
        #expect(page.settings.onboardingStep == .voiceTest)
        let file = try AVAudioFile(forReading:URL(fileURLWithPath:ProcessInfo.processInfo.environment["SAYALL_TEST_WAV"]!), commonFormat:.pcmFormatInt16, interleaved:false)
        let buffer = AVAudioPCMBuffer(pcmFormat:file.processingFormat,frameCapacity: AVAudioFrameCount(file.length))!
        try file.read(into:buffer)
        let samples = Array(UnsafeBufferPointer(start:buffer.int16ChannelData![0],count:Int(buffer.frameLength)))
        model.startLocalXiaomiSession(identifier: peripheral, profileID: profile, operationID: nil)
        page.settleLayout()
        for i in stride(from:0, to:samples.count, by:240) {
            model.appendLocalVoice(Array(samples[i..<min(i+240,samples.count)]))
        }
        page.settleLayout()
        model.finishLocalXiaomiSession()
        for _ in 0..<100 {
            try await Task.sleep(nanoseconds:100_000_000)
            if !model.localRecognizing { break }
        }
        page.settleLayout()
        #expect(model.voiceAudioDeliveryDiagnosticSnapshot().result == .deliveredToRecognizer)
        #expect(editor.string.contains("小米遥控器"))
        #expect(model.localTestResult?.text == editor.string)
        if let dir = ProcessInfo.processInfo.environment["SAYALL_TEST_SCREEN"], let frame = page.window.contentView?.superview,
           let image = frame.bitmapImageRepForCachingDisplay(in:frame.bounds) {
            frame.cacheDisplay(in:frame.bounds, to:image)
            try image.representation(using:.png,properties:[:])?.write(to:URL(fileURLWithPath:dir))
        }
        page.probe.invoke("continue")
        page.settleLayout()
        #expect(page.settings.onboardingStep == .controls)
    }
}
