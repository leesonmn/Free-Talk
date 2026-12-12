import AVFoundation
import Foundation
import Speech

/// 直接在本机识别遥控器解码后的 16 kHz 单声道 PCM。无录音权限请求、网络请求或临时音频文件。
enum LocalMandarin {
    enum Failure: LocalizedError {
        case unsupported, noAudio, tooShort, silence, noModel, format, unclear, unavailable

        var errorDescription: String? {
            switch self {
            case .unsupported: return "本机离线听写需要 macOS 26 或更新版本。"
            case .noAudio: return "没有收到遥控器音频。请检查蓝牙连接，按住语音键再试。"
            case .tooShort: return "语音太短。请按住语音键说完一句话再松开。"
            case .silence: return "收到的音频没有声音。请靠近遥控器麦克风再试。"
            case .noModel: return "本机缺少普通话离线模型。请在系统设置的键盘听写中添加普通话（中国大陆）。"
            case .format: return "无法处理遥控器音频。需要 16 kHz 单声道 PCM。"
            case .unclear: return "收到了声音，但没听清。请靠近遥控器再说一次。"
            case .unavailable: return "本机普通话识别暂时不可用，请稍后重试。"
            }
        }
    }

    static func transcribe(_ samples: [Int16]) async throws -> String {
        guard #available(macOS 26, *) else { throw Failure.unsupported }
        try Task.checkCancellation()
        guard !samples.isEmpty else { throw Failure.noAudio }
        guard samples.count >= 1_600 else { throw Failure.tooShort }
        guard samples.contains(where: { $0.magnitude > 8 }) else { throw Failure.silence }

        // installedLocales reflects the models available on this Mac, including those
        // supplied by the system but not reserved by this particular app.
        var lastError: Failure = .noModel
        if SpeechTranscriber.isAvailable,
           let locale = await SpeechTranscriber.installedLocales.first(where: isMainlandMandarin) {
            let module = SpeechTranscriber(locale: locale, preset: .transcription)
            do {
                return try await recognize(samples, using: module) { $0.text }
            } catch {
                try Task.checkCancellation()
                lastError = error as? Failure ?? .unavailable
            }
        }
        if let locale = await DictationTranscriber.installedLocales.first(where: isMainlandMandarin) {
            let module = DictationTranscriber(locale: locale, preset: .longDictation)
            do {
                return try await recognize(samples, using: module) { $0.text }
            } catch {
                try Task.checkCancellation()
                lastError = error as? Failure ?? .unavailable
            }
        }
        throw lastError
    }

    private static func isMainlandMandarin(_ locale: Locale) -> Bool {
        locale.language.languageCode?.identifier == "zh" && locale.region?.identifier == "CN"
    }

    @available(macOS 26, *)
    private static func recognize<M: SpeechModule>(
        _ samples: [Int16], using module: M,
        text: @escaping @Sendable (M.Result) -> AttributedString
    ) async throws -> String {
        guard let format = await module.availableCompatibleAudioFormats.first(where: {
            $0.commonFormat == .pcmFormatInt16 && $0.channelCount == 1 && $0.sampleRate == 16_000
        }), let frameCount = AVAudioFrameCount(exactly: samples.count),
            let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
            let channel = buffer.int16ChannelData?[0] else { throw Failure.format }
        buffer.frameLength = frameCount
        samples.withUnsafeBufferPointer { data in
            if let source = data.baseAddress { channel.update(from: source, count: data.count) }
        }

        let analyzer = SpeechAnalyzer(modules: [module], options: .init(priority: .userInitiated, modelRetention: .lingering))
        let input = AsyncStream<AnalyzerInput> { stream in
            stream.yield(AnalyzerInput(buffer: buffer))
            stream.finish()
        }
        return try await withTaskCancellationHandler {
            try Task.checkCancellation()
            let reader = Task {
                var transcript = ""
                for try await result in module.results where result.isFinal {
                    transcript += String(text(result).characters)
                }
                return transcript
            }
            do {
                try await analyzer.start(inputSequence: input)
                try await analyzer.finalizeAndFinishThroughEndOfInput()
                let result = try await reader.value
                try Task.checkCancellation()
                let cleaned = result.trimmingCharacters(in: .whitespacesAndNewlines)
                    .replacingOccurrences(of: #"[ \t]+(?=[，。！？、：；])"#, with: "", options: .regularExpression)
                guard !cleaned.isEmpty else { throw Failure.unclear }
                return cleaned
            } catch {
                reader.cancel()
                await analyzer.cancelAndFinishNow()
                throw error
            }
        } onCancel: {
            Task { await analyzer.cancelAndFinishNow() }
        }
    }
}
