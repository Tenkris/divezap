import Foundation

@MainActor private final class FakeMic: Microphone {
    var samples = [Float](repeating: 0.02, count: 6400)
    var starts = 0
    var recording = false
    var fail = false
    func start() throws {
        if fail { throw CancellationError() }
        starts += 1
        recording = true
    }
    func finish() throws -> [Float] { recording = false; return samples }
    func cancel() { recording = false }
}

@main @MainActor
struct VoiceSessionTests {
    static func main() async throws {
        let mic = FakeMic()
        var events = [VoiceEvent]()
        var pending: CheckedContinuation<String, Never>?
        let session = VoiceSession(mic: mic, limit: .milliseconds(50), transcribe: { _ in
            await withCheckedContinuation { pending = $0 }
        }, update: { events.append($0) })
        func waitFor(_ condition: () -> Bool) async {
            for _ in 0..<200 {
                if condition() { return }
                try? await Task.sleep(for: .milliseconds(5))
            }
            fatalError("Voice session did not progress")
        }
        session.press()
        session.press()
        precondition(mic.starts == 1 && events == [.listening])
        session.release()
        session.release()
        precondition(!mic.recording && events.last == .recognizing)
        await waitFor { pending != nil }
        session.stop()
        pending?.resume(returning: "เปิด Safari")
        pending = nil
        await Task.yield()
        precondition(!session.isBusy && events.last == .recognizing)

        session.press()
        session.stop()
        session.release()
        precondition(!mic.recording && !session.isBusy && events.last == .listening)
        session.press()
        try await Task.sleep(for: .milliseconds(100))
        session.release()
        precondition(!mic.recording && !session.isBusy && events.last == .timedOut)

        session.press()
        session.release()
        session.press()
        await waitFor { pending != nil }
        precondition(!mic.recording)
        pending?.resume(returning: "เปิด Safari")
        await waitFor { !session.isBusy }
        precondition(events.last == .heard("เปิด Safari") && !session.isBusy)

        for samples in [[Float](), [0.2], .init(repeating: 0, count: 8000), .init(repeating: 0.00001, count: 8000)] {
            mic.samples = samples
            session.press()
            session.release()
            precondition(events.last == .quiet && !session.isBusy)
        }
        mic.samples = .init(repeating: 0.03, count: 6400)
        let retry = VoiceSession(mic: mic, transcribe: { _ in throw RecognitionError.busy },
                                 update: { events.append($0) })
        retry.press()
        retry.release()
        await waitFor { !retry.isBusy }
        precondition(events.last == .decoderBusy)

        mic.fail = true
        session.press()
        session.release()
        precondition(events.last == .micUnavailable && !session.isBusy)
        print("Voice session: press, release, cancellation, late result, timeout, silence and microphone failure passed")
    }
}
