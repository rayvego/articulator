import Foundation
import FoundationModels

struct Prompt: Decodable {
    let id, kind, context: String
}
struct Retrieval: Decodable {
    let id: String
    let words, glosses: [String]
    let ms: Double
}
struct ResultRow: Encodable {
    let id, mode: String
    let model = "Apple Foundation Models"
    let retrievalMS: Double
    let pool: [String]
    var raw = ""
    var words: [String] = []
    var ms1, ms5, totalMS: Double?
    var error: String?

    mutating func update(_ value: String, final: Bool, since start: Double) {
        raw = value
        var lines = value.components(separatedBy: "\n")
        if !final { lines.removeLast() }
        var seen = Set<String>()
        let valid = lines.map { $0.trimmingCharacters(in: .whitespaces).lowercased() }
            .filter { !$0.isEmpty && $0.allSatisfy(\.isLetter) && seen.insert($0).inserted }
        words = Array(valid.prefix(5))
        let ms = (ProcessInfo.processInfo.systemUptime - start) * 1000
        if ms1 == nil && !words.isEmpty { ms1 = ms }
        if ms5 == nil && words.count == 5 { ms5 = ms }
    }
}

let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
func read<T: Decodable>(_ path: String) throws -> T {
    try JSONDecoder().decode(T.self, from: Data(contentsOf: root.appending(path: path)))
}
let prompts: [Prompt] = try read("cases.json")
let retrieval: [Retrieval] = try read("results/retrieval.json")
let all: [String] = try read("results/dictionary.json")
let instructions = try String(contentsOf: root.appending(path: "instructions.txt"), encoding: .utf8)
let out = root.appending(path: "results/\(CommandLine.arguments.dropFirst().first ?? UUID().uuidString)")
try FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
guard SystemLanguageModel.default.isAvailable else { print("Model unavailable"); exit(1) }
for (i, prompt) in prompts.enumerated() {
    guard let row = retrieval.first(where: { $0.id == prompt.id }) else { exit(1) }
    let modes = [("control", [String]()), ("short", row.words), ("all", all), ("senses", row.glosses)]
    for offset in modes.indices {
        let (mode, options) = modes[(offset+i) % modes.count]
        let file = out.appending(path: "\(prompt.id)-apple-\(mode).json")
        guard !FileManager.default.fileExists(atPath: file.path) else { print("Use a new run name."); exit(1) }
        let input = (options.isEmpty ? "" : "Vocabulary: " + options.joined(separator: ", ") + "\n")
            + "\(prompt.kind): \(prompt.context)"
        var result = ResultRow(id: prompt.id, mode: mode, retrievalMS: ["senses","short"].contains(mode) ? row.ms : 0,
                               pool: mode == "senses" ? row.words : options)
        let start = ProcessInfo.processInfo.systemUptime
        let session = LanguageModelSession(instructions: instructions)
        do {
            let stream = session.streamResponse(to: input, options: GenerationOptions(samplingMode: .greedy, maximumResponseTokens: 128))
            for try await part in stream { result.update(part.content, final: false, since: start) }
            result.update(result.raw, final: true, since: start)
            if result.words.count < 5 { result.error = "incomplete" }
        } catch { result.error = String(describing: error).prefix(100).description }
        result.totalMS = (ProcessInfo.processInfo.systemUptime - start) * 1000
        try JSONEncoder().encode(result).write(to: file, options: .atomic)
    }
}
print(out.path)
