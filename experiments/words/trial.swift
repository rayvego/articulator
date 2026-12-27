import Foundation
import FoundationModels

struct Example: Decodable {
    let id, kind, context, target: String
}

struct Trial: Encodable {
    let id, mode: String
    let output: String
    let firstWordMS: Double?
    let elapsedMS: Double
    let targetRank: Int?
    let error: String?
}

let base = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
let cases = try JSONDecoder().decode([Example].self, from: Data(contentsOf: base.appending(path: "cases.json")))
let file = base.appending(path: "../../../2026-rayvel/craft/lexicon/words.md")
let source = try String(contentsOf: file, encoding: .utf8)
var seen = Set<String>()
let words = source.components(separatedBy: .newlines).compactMap { line -> String? in
    guard line.hasPrefix("**"), let end = line.dropFirst(2).range(of: "**") else { return nil }
    let word = String(line[line.index(line.startIndex, offsetBy: 2)..<end.lowerBound])
    return seen.insert(word.lowercased()).inserted ? word : nil
}
guard !words.isEmpty, SystemLanguageModel.default.isAvailable else {
    print("Check the lexicon and Apple Intelligence availability.")
    exit(1)
}
let directory = base.appending(path: "results/\(UUID().uuidString)")
try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
let instructions = """
Complete the unfinished sentence at the very end. Use earlier sentences to infer meaning and tone.
Return five distinct single words of the requested part of speech, most precise first.
Use exactly one lowercase word per line. No punctuation, numbering, definitions, or commentary.
"""
let introduction = "\nConsider these candidates alongside ordinary English. Prefer the natural fit:\n"
let catalogs = [
    ("control", ""),
    ("lexicon", introduction + words.joined(separator: ", ")),
    ("reversed", introduction + words.reversed().joined(separator: ", "))
]
for (mode, catalog) in catalogs {
    try (instructions + catalog).write(to: directory.appending(path: "\(mode).txt"), atomically: true, encoding: .utf8)
}
print("On-device trial: \(words.count) unique entries. \(directory.path)")
for (i, example) in cases.enumerated() {
    for offset in catalogs.indices {
        let (mode, catalog) = catalogs[(i + offset) % catalogs.count]
        let start = ProcessInfo.processInfo.systemUptime
        func elapsed() -> Double { (ProcessInfo.processInfo.systemUptime - start) * 1000 }
        let session = LanguageModelSession(instructions: instructions + catalog)
        var output = ""
        var first: Double?
        var failure: String?
        do {
            let stream = session.streamResponse(to: "\(example.kind): \(example.context)",
                options: GenerationOptions(sampling: .greedy, maximumResponseTokens: 64))
            for try await part in stream {
                output = part.content
                if first == nil && output.contains("\n") && !output.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    first = elapsed()
                }
            }
        } catch { failure = String(describing: error) }
        let lines = output.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces).lowercased() }
        let trial = Trial(id: example.id, mode: mode, output: output, firstWordMS: first,
            elapsedMS: elapsed(), targetRank: lines.prefix(5).firstIndex(of: example.target).map { $0 + 1 }, error: failure)
        try JSONEncoder().encode(trial).write(to: directory.appending(path: "\(example.id)-\(mode).json"))
        print(example.id, mode, failure.map { String($0.prefix(90)) } ?? lines.joined(separator: ", "))
    }
}
