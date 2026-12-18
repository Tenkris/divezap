import Foundation

@MainActor protocol Microphone {
    func start() throws
    func finish() throws -> [Float]
    func cancel()
}

enum RecognitionError: Error { case missingFiles, busy, invalidTokenizer }

enum VoiceEvent: Equatable {
    case listening, recognizing, heard(String)
    case quiet, timedOut, micUnavailable, modelUnavailable, decoderBusy
}

@MainActor
final class VoiceSession {
    private let mic: any Microphone
    private let limit: Duration
    private let transcribe: @MainActor ([Float]) async throws -> String
    private let update: (VoiceEvent) -> Void
    private var timeout: Task<Void, Never>?
    private var recognition: Task<Void, Never>?
    var isBusy: Bool { timeout != nil || recognition != nil }

    init(mic: any Microphone, limit: Duration = .seconds(10),
         transcribe: @escaping @MainActor ([Float]) async throws -> String,
         update: @escaping (VoiceEvent) -> Void) {
        self.mic = mic
        self.limit = limit
        self.transcribe = transcribe
        self.update = update
    }

    func press() {
        guard !isBusy else { return }
        do { try mic.start() } catch {
            mic.cancel()
            update(.micUnavailable)
            return
        }
        timeout = Task { [weak self, limit] in
            do { try await Task.sleep(for: limit) } catch { return }
            guard !Task.isCancelled else { return }
            self?.stop()
            self?.update(.timedOut)
        }
        update(.listening)
    }

    func release() {
        guard let timeout else { return }
        timeout.cancel()
        self.timeout = nil
        let samples: [Float]
        do { samples = try mic.finish() } catch {
            mic.cancel()
            update(.micUnavailable)
            return
        }
        // Reject accidental taps and near-silence before Whisper can hallucinate.
        guard samples.count >= 3200, samples.reduce(0, { $0 + $1 * $1 }) > Float(samples.count) * 0.000004 else {
            update(.quiet)
            return
        }
        recognition = Task { [weak self, transcribe] in
            guard !Task.isCancelled else { return }
            let result: VoiceEvent
            do {
                let text = try await transcribe(samples)
                result = text.isEmpty ? .quiet : .heard(text)
            } catch RecognitionError.busy {
                result = .decoderBusy
            } catch {
                result = .modelUnavailable
            }
            // Core ML may finish an in-flight prediction after Stop or a new press.
            guard !Task.isCancelled else { return }
            self?.recognition = nil
            self?.update(result)
        }
        update(.recognizing)
    }

    func stop() {
        timeout?.cancel()
        timeout = nil
        mic.cancel()
        recognition?.cancel()
        recognition = nil
    }
}
