import AVFoundation

// Feed synthetic input directly into the tap's accumulator. Never request the microphone.
@main @MainActor
struct VoiceCaptureTests {
    static func main() throws {
        let mono = AVAudioFormat(standardFormatWithSampleRate: 16_000, channels: 1)!
        let stereo = AVAudioFormat(standardFormatWithSampleRate: 48_000, channels: 2)!
        let cd = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)!

        let capture = VoiceCapture()
        capture.cancel()
        capture.cancel()
        expectFailure { _ = try capture.finish() }

        let empty = try VoiceBuffer(format: mono)
        let short = try empty.finish()
        precondition(short.isEmpty)

        let input = try VoiceBuffer(format: mono)
        let chunk = constant(mono, 800, 0.5)
        input.append(chunk)
        chunk.floatChannelData![0][0] = -1 // AVAudioEngine can reuse its buffer after the tap.
        input.append(constant(mono, 800, -0.5))
        let samples = try input.finish()
        precondition(samples == Array(repeating: 0.5, count: 800) + Array(repeating: -0.5, count: 800))

        let mixed = try VoiceBuffer(format: stereo)
        let rightOnly = constant(stereo, 4_800, 0)
        rightOnly.floatChannelData![1].update(repeating: 0.5, count: 4_800)
        for _ in 0..<10 { mixed.append(rightOnly) }
        let voice = try mixed.finish()
        precondition(voice.count == 16_000 && voice[8000] > 0.1 && voice[8000] < 0.5)

        let fractional = try VoiceBuffer(format: cd)
        fractional.append(constant(cd, 44_100, 0.25))
        let resampled = try fractional.finish()
        precondition(resampled.count == 16_000 && abs(resampled[8000] - 0.25) < 0.001)

        let headset = AVAudioFormat(standardFormatWithSampleRate: 8_000, channels: 1)!
        let complete = try VoiceBuffer(format: headset)
        complete.append(constant(headset, 80_000, 0.5))
        let tenSeconds = try complete.finish()
        precondition(tenSeconds.count == 160_000 && abs(tenSeconds[8000] - 0.5) < 0.001)
        expectFailure { _ = try complete.finish() }

        let long = try VoiceBuffer(format: mono)
        long.append(constant(mono, 160_000, 0.5))
        long.append(constant(mono, 1, -0.5))
        expectFailure { _ = try long.finish() }

        let changed = try VoiceBuffer(format: mono)
        changed.append(constant(mono, 100, 0.5))
        changed.append(constant(stereo, 100, 0.5))
        expectFailure { _ = try changed.finish() }

        let invalid = AVAudioFormat(commonFormat: .pcmFormatInt16, sampleRate: 16_000,
                                    channels: 1, interleaved: false)!
        expectFailure { _ = try VoiceBuffer(format: invalid) }

        let corrupted = try VoiceBuffer(format: mono)
        corrupted.append(constant(mono, 800, .nan))
        expectFailure { _ = try corrupted.finish() }
        print("Voice capture: empty, mono, stereo, 44.1/48 kHz, duration limit, invalid formats and teardown passed")
    }

    private static func constant(_ format: AVAudioFormat, _ count: AVAudioFrameCount, _ value: Float) -> AVAudioPCMBuffer {
        let chunk = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: count)!
        chunk.frameLength = count
        for channel in 0..<Int(format.channelCount) {
            chunk.floatChannelData![channel].update(repeating: value, count: Int(count))
        }
        return chunk
    }

    private static func expectFailure(_ action: () throws -> Void) {
        do { try action(); fatalError("Expected capture error") } catch {}
    }
}
