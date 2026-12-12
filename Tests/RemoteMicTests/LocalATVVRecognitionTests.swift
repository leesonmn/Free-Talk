import AVFoundation
import Foundation
import Testing
@testable import RemoteMic

@Suite("Xiaomi RC001 local Mandarin recognition")
struct LocalATVVRecognitionTests {
    @Test func highNibbleGoesFirst() {
        var encoder = RC001TestEncoder()
        let encoded = encoder.encodePair(11, -19)
        #expect(encoded == 0x7F)
    }

    // Set this path only for the synthetic Mandarin fixture. No microphone is opened.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["SAYALL_TEST_WAV"]?.isEmpty == false))
    func transcribesRC001Frames() async throws {
        let path = try #require(ProcessInfo.processInfo.environment["SAYALL_TEST_WAV"])
        let file = try AVAudioFile(
            forReading: URL(fileURLWithPath: path), commonFormat: .pcmFormatInt16, interleaved: false
        )
        let capabilities = try #require(ATVVCapabilities.parse(Data([0x0B, 1, 0, 2, 3, 0, 120])))
        try #require(file.processingFormat.channelCount == 1)
        try #require(file.processingFormat.sampleRate == capabilities.sampleRate)
        try #require(ATVVProtocol.supportsAudio(sampleRate: capabilities.sampleRate))
        let frameSamples = capabilities.frameSize * 2
        try #require(frameSamples == 240)
        let length = try #require(AVAudioFrameCount(exactly: file.length))
        try #require(length > 0)
        let buffer = try #require(AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: length))
        try file.read(into: buffer)
        let channel = try #require(buffer.int16ChannelData?[0])
        var input = Array(UnsafeBufferPointer(start: channel, count: Int(buffer.frameLength)))
        let padding = (frameSamples - input.count % frameSamples) % frameSamples
        input.append(contentsOf: repeatElement(0, count: padding))

        var encoder = RC001TestEncoder()
        var accumulator = FrameAccumulator()
        let decoder = IMAADPCMDecoder()
        var decoded: [Int16] = []
        decoded.reserveCapacity(input.count)
        for start in stride(from: 0, to: input.count, by: frameSamples) {
            var packet = Data(capacity: capabilities.frameSize)
            for i in stride(from: start, to: start + frameSamples, by: 2) {
                packet.append(encoder.encodePair(input[i], input[i + 1]))
            }
            // Deliver each 120-byte frame in fragments to exercise the real receive buffer.
            for offset in stride(from: 0, to: packet.count, by: 20) {
                let fragment = packet.subdata(in: offset..<(offset + 20))
                for frame in accumulator.append(fragment, frameSize: capabilities.frameSize) {
                    let samples = decoder.decode(frame)
                    try #require(samples.count == frameSamples)
                    decoded += PCMPostprocessor.process(samples, gainDB: 0)
                }
            }
        }
        #expect(accumulator.pending.isEmpty)
        #expect(decoded.count == input.count)
        let transcript = try await LocalMandarin.transcribe(decoded)
        #expect(transcript.contains("小米遥控器"))
    }
}

/// Independent IMA ADPCM encoder for synthetic RC001 packets. Its prediction
/// state persists across frames, just as the remote's does between sync events.
private struct RC001TestEncoder {
    private static let steps = [
        7, 8, 9, 10, 11, 12, 13, 14, 16, 17, 19, 21, 23, 25, 28, 31,
        34, 37, 41, 45, 50, 55, 60, 66, 73, 80, 88, 97, 107, 118, 130,
        143, 157, 173, 190, 209, 230, 253, 279, 307, 337, 371, 408, 449,
        494, 544, 598, 658, 724, 796, 876, 963, 1060, 1166, 1282, 1411,
        1552, 1707, 1878, 2066, 2272, 2499, 2749, 3024, 3327, 3660, 4026,
        4428, 4871, 5358, 5894, 6484, 7132, 7845, 8630, 9493, 10442,
        11487, 12635, 13899, 15289, 16818, 18500, 20350, 22385, 24623,
        27086, 29794, 32767,
    ]
    private static let indexChanges = [-1, -1, -1, -1, 2, 4, 6, 8]
    private var index = 0
    private var predictor = 0

    mutating func encodePair(_ first: Int16, _ second: Int16) -> UInt8 {
        let high = encode(first)
        return high << 4 | encode(second)
    }

    private mutating func encode(_ sample: Int16) -> UInt8 {
        let delta = Int(sample) - predictor
        let step = Self.steps[index]
        var remainder = abs(delta)
        var estimate = step >> 3
        var magnitude = 0
        for shift in 0...2 {
            let part = step >> shift
            if remainder >= part {
                remainder -= part
                estimate += part
                magnitude |= 4 >> shift
            }
        }
        predictor = Int(Int16(clamping: predictor + (delta < 0 ? -estimate : estimate)))
        index = min(Self.steps.count - 1, max(0, index + Self.indexChanges[magnitude]))
        return UInt8(magnitude | (delta < 0 ? 8 : 0))
    }
}
