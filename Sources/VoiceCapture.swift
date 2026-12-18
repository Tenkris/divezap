import AVFoundation
import os

private enum CaptureError: Error { case unavailable, invalidAudio }

@MainActor
final class VoiceCapture {
    private var session: (engine: AVAudioEngine, buffer: VoiceBuffer)?

    func start() throws {
        guard session == nil, AVCaptureDevice.authorizationStatus(for: .audio) == .authorized,
              AVCaptureDevice.default(for: .audio) != nil else { throw CaptureError.unavailable }
        let engine = AVAudioEngine()
        let input = engine.inputNode
        let hardware = input.inputFormat(forBus: 0)
        let format = input.outputFormat(forBus: 0)
        guard hardware.sampleRate == format.sampleRate, hardware.channelCount == format.channelCount
        else { throw CaptureError.unavailable }

        let buffer = try VoiceBuffer(format: format)
        input.installTap(onBus: 0, bufferSize: 1024, format: nil) { @Sendable chunk, _ in
            buffer.append(chunk)
        }
        session = (engine, buffer)
        do {
            try engine.start()
        } catch {
            cancel()
            throw error
        }
    }

    func finish() throws -> [Float] {
        guard let session, session.engine.isRunning else {
            cancel()
            throw CaptureError.unavailable
        }
        cancel()
        return try session.buffer.finish()
    }

    func cancel() {
        guard let session else { return }
        self.session = nil
        session.engine.inputNode.removeTap(onBus: 0)
        session.engine.stop()
    }

    isolated deinit { cancel() }
}

/// Each press owns its own bounded storage. Copy native frames in the tap,
/// then downmix and resample the whole utterance once after the engine stops.
final class VoiceBuffer: Sendable {
    // AVAudioPCMBuffer is mutable. Only the tap writes while locked, and
    // the converter takes exclusive ownership by clearing the slot.
    private let storage: OSAllocatedUnfairLock<AVAudioPCMBuffer?>
    private let format: AVAudioFormat

    init(format: AVAudioFormat) throws {
        guard format.isStandard, (8_000...192_000).contains(format.sampleRate),
              (1...8).contains(format.channelCount),
              let pcm = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(10 * format.sampleRate))
        else { throw CaptureError.invalidAudio }
        self.format = format
        storage = OSAllocatedUnfairLock(uncheckedState: pcm)
    }

    func append(_ chunk: AVAudioPCMBuffer) {
        storage.withLockUnchecked { storage in
            guard let pcm = storage, chunk.format == format,
                  chunk.frameLength <= pcm.frameCapacity - pcm.frameLength,
                  let source = chunk.floatChannelData, let target = pcm.floatChannelData else {
                // A truncated command could have a different meaning. Reject the entire clip.
                storage = nil
                return
            }
            for channel in 0..<Int(format.channelCount) {
                target[channel].advanced(by: Int(pcm.frameLength))
                    .update(from: source[channel], count: Int(chunk.frameLength))
            }
            pcm.frameLength += chunk.frameLength
        }
    }

    func finish() throws -> [Float] {
        guard let frames = storage.withLock({ $0?.frameLength }) else { throw CaptureError.invalidAudio }
        guard frames > 0 else { return [] }
        guard let mono = AVAudioFormat(standardFormatWithSampleRate: 16_000, channels: 1),
              let converter = AVAudioConverter(from: format, to: mono),
              let output = AVAudioPCMBuffer(pcmFormat: mono, frameCapacity: 160_000)
        else { throw CaptureError.invalidAudio }
        converter.downmix = true
        let result = converter.convert(to: output, error: nil) { [self] _, status in
            storage.withLockUnchecked { storage in
                status.pointee = storage == nil ? .endOfStream : .haveData
                defer { storage = nil }
                return storage
            }
        }
        guard result != .error, output.frameLength > 0, let samples = output.floatChannelData?[0]
        else { throw CaptureError.invalidAudio }
        return try withExtendedLifetime(output) {
            let audio = UnsafeBufferPointer(start: samples, count: Int(output.frameLength))
            guard audio.allSatisfy(\.isFinite) else { throw CaptureError.invalidAudio }
            return Array(audio)
        }
    }
}
