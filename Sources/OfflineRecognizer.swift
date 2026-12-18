import CryptoKit
import Foundation
@preconcurrency import WhisperKit

enum VoiceModel: String, CaseIterable, Sendable {
    case small, turbo

    var folder: URL {
        URL.applicationSupportDirectory.appending(path: "DiveZap/\(rawValue)", directoryHint: .isDirectory)
    }

    // Argmax assumes valid tokenizer structure. Reject damaged JSON before it is parsed.
    func validateTokenizer() throws {
        let expected = switch self {
        case .small:
            ["27fc476bfe7f17299480be2273fc0608e4d5a99aba2ab5dec5374b4482d1a566",
             "2a4c4281cf9f51ac6ccc406fdc711a087afe6530f671fa7b80953edc498275ce"]
        case .turbo:
            ["6d8cbd7cd0d8d5815e478dac67b85a26bbe77c1f5e0c6d76d1ce2abc0e5f21ca",
             "844b642c73a91359722f47b35705f7174686df33d252695d8572cf9ac03a6389"]
        }
        for (name, hash) in zip(["tokenizer.json", "tokenizer_config.json"], expected) {
            let data = try Data(contentsOf: folder.appending(path: name))
            guard SHA256.hash(data: data).map({ String(format: "%02x", $0) }).joined() == hash
            else { throw RecognitionError.invalidTokenizer }
        }
    }

    var installed: Bool {
        ["AudioEncoder", "MelSpectrogram", "TextDecoder"].allSatisfy {
            FileManager.default.isReadableFile(atPath: folder.appending(path: "\($0).mlmodelc/weights/weight.bin").path)
        } && ["tokenizer.json", "tokenizer_config.json"].allSatisfy {
            FileManager.default.isReadableFile(atPath: folder.appending(path: $0).path)
        }
    }
}

/// Own one WhisperKit instance. A cancelled job may still be inside Core ML,
/// so a second job must not reenter the same decoder across an await.
actor OfflineRecognizer {
    private let model: VoiceModel
    private var engine: WhisperKit?
    private var busy = false

    init(model: VoiceModel) { self.model = model }

    func load() async throws {
        guard engine == nil else { return }
        guard !busy else { throw RecognitionError.busy }
        guard model.installed else { throw RecognitionError.missingFiles }
        busy = true
        defer { busy = false }
        try model.validateTokenizer()
        let folder = model.folder
        let config = WhisperKitConfig(modelFolder: folder.path, verbose: false, load: false, download: false)
        let kit = try await WhisperKit(config)
        // WhisperKit's default loader retries on the Hub even with download disabled.
        // Providing the tokenizer before loadModels() skips that loader altogether.
        kit.tokenizer = try await LocalTokenizer(folder: folder)
        kit.textDecoder.isModelMultilingual = true
        try Task.checkCancellation()
        try await kit.loadModels()
        try Task.checkCancellation()
        engine = kit
    }

    func transcribe(_ samples: [Float]) async throws -> String {
        try await load()
        guard !busy, let engine else { throw RecognitionError.busy }
        busy = true
        defer { busy = false }
        try Task.checkCancellation()
        let vocabulary = engine.tokenizer?.encode(text: " Safari, TextEdit, เปิด, กลับไป, เลื่อนลง, เลื่อนขึ้น, หน้า, ครั้ง, หยุด, Scroll")
        let options = DecodingOptions(temperatureFallbackCount: 0, sampleLength: 64,
                                      detectLanguage: true, skipSpecialTokens: true, withoutTimestamps: true,
                                      promptTokens: vocabulary)
        let results = try await engine.transcribe(audioArray: samples, decodeOptions: options)
        try Task.checkCancellation()
        return results.map(\.text).joined(separator: " ").trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

/// Adapt the public, local-only Argmax tokenizer API to WhisperKit.
private struct LocalTokenizer: WhisperTokenizer {
    private let base: TokenizerWrapper
    let specialTokens: SpecialTokens
    let allLanguageTokens: Set<Int>

    init(folder: URL) async throws {
        let hub = HubApiWrapper(downloadBase: folder, hfToken: "")
        let tokenizer = try await AutoTokenizerWrapper.from(modelFolder: folder, hubApi: hub)
        base = tokenizer
        func token(_ key: String) throws -> Int {
            guard let id = tokenizer.convertTokenToId(key), tokenizer.convertIdToToken(id) == key
            else { throw RecognitionError.invalidTokenizer }
            return id
        }
        let silence = (try? token("<|nospeech|>")) ?? (try? token("<|nocaptions|>"))
        guard let silence else { throw RecognitionError.invalidTokenizer }
        specialTokens = try SpecialTokens(
            endToken: token("<|endoftext|>"), englishToken: token("<|en|>"), noSpeechToken: silence,
            noTimestampsToken: token("<|notimestamps|>"), specialTokenBegin: token("<|endoftext|>"),
            startOfPreviousToken: token("<|startofprev|>"), startOfTranscriptToken: token("<|startoftranscript|>"),
            timeTokenBegin: token("<|0.00|>"), transcribeToken: token("<|transcribe|>"),
            translateToken: token("<|translate|>"), whitespaceToken: token("Ġ"))
        allLanguageTokens = Set(Constants.languages.values.compactMap { try? token("<|\($0)|>") })
    }

    func encode(text: String) -> [Int] { base.encode(text: text) }
    func decode(tokens: [Int]) -> String { base.decode(tokens: tokens) }
    func convertTokenToId(_ token: String) -> Int? { base.convertTokenToId(token) }
    func convertIdToToken(_ id: Int) -> String? { base.convertIdToToken(id) }

    // Only whole utterances are requested. No word-level timestamps.
    func splitToWordTokens(tokenIds: [Int]) -> (words: [String], wordTokens: [[Int]]) {
        ([decode(tokens: tokenIds)], [tokenIds])
    }
}
