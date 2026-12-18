import AVFoundation
import Testing
@testable import DiveZap

// Only synthetic fixtures. The benchmark cannot dispatch commands to other apps.
@Test(.enabled(if: ProcessInfo.processInfo.environment["VOICE_SAMPLES"] != nil))
func benchmarkCommands() async throws {
    let env = ProcessInfo.processInfo.environment
    let folder = URL(filePath: try #require(env["VOICE_SAMPLES"]))
    let model = try #require(VoiceModel(rawValue: env["VOICE_MODEL"] ?? "small"))
    let recognizer = OfflineRecognizer(model: model)
    let expected: [LocalCommand?] = [
        .open(.safari), .open(.textEdit), .scroll(.down, 3), .scroll(.up, 1), .scroll(.down, 2),
        .transfer, .stop, .open(.safari), .scroll(.up, 2), nil,
        .open(.textEdit), .transfer, nil, nil
    ]
    let loadStart = ContinuousClock.now
    try await recognizer.load()
    print("Model", model.rawValue, "load", loadStart.duration(to: .now))
    var correct = 0
    var durations = [Duration]()
    for (index, command) in expected.enumerated() {
        let name = String(format: "%02d.wav", index + 1)
        let file = try AVAudioFile(forReading: folder.appending(path: name))
        let buffer = try #require(AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length)))
        try file.read(into: buffer)
        let input = try VoiceBuffer(format: file.processingFormat)
        input.append(buffer)
        let samples = try input.finish()
        let start = ContinuousClock.now
        let text = try await recognizer.transcribe(samples)
        let actual = LocalCommand.spoken(text)
        let duration = start.duration(to: .now)
        durations.append(duration)
        print(name, command == actual ? "PASS" : "MISS", duration, text)
        if command == actual { correct += 1 }
        if actual != nil { #expect(actual == command) }
        if index == 9 { print("Original comparison", correct, "/ 10") }
    }
    print("Exact commands", correct, "/", expected.count, "first", durations[0],
          "median of remaining clips", durations.dropFirst().sorted()[durations.count / 2 - 1])
    var usage = rusage()
    if getrusage(RUSAGE_SELF, &usage) == 0 { print("Peak process RSS (MiB)", usage.ru_maxrss / 1_048_576) }
    #expect(correct > expected.filter { $0 == nil }.count)
}
