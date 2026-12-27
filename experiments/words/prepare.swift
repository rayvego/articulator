import Foundation
import NaturalLanguage
import Accelerate

// This input intentionally has no answer field.
struct Prompt: Decodable {
    let id, kind, context: String
}

struct Entry {
    let word: String
    let meaning: String
    let vectors: [[Double]]
}

struct Retrieval: Encodable {
    let id: String
    let words, glosses: [String]
    let ms: Double
}

let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
let source = root.appending(path: "../../../2026-rayvel/craft/lexicon/words.md")
let examples = try JSONDecoder().decode([Prompt].self, from: Data(contentsOf: root.appending(path: "cases.json")))
guard let model = NLEmbedding.sentenceEmbedding(for: .english) else {
    print("macOS English sentence embeddings are unavailable.")
    exit(1)
}
func vector(_ text: String) -> [Double]? {
    guard let v = model.vector(for: text.lowercased()) else { return nil }
    let norm = sqrt(vDSP.dot(v, v))
    return norm > 0 ? vDSP.divide(v, norm) : nil
}

let contents = try String(contentsOf: source, encoding: .utf8)
var entries: [Entry] = []
for block in contents.components(separatedBy: "\n**").dropFirst() {
    let lines = block.components(separatedBy: "\n")
    let fields = lines[0].components(separatedBy: "** - ")
    guard fields.count >= 2 else { continue }
    let word = fields[0].lowercased()
    guard word.allSatisfy(\.isLetter), !word.isEmpty else { continue }
    let meaning = fields[1]
    let example = lines.dropFirst().first(where: { $0.hasPrefix("- *") }) ?? ""
    let vectors = [word, meaning, String(example.dropFirst(3).dropLast())]
        .filter { !$0.isEmpty }.compactMap(vector)
    entries.append(Entry(word: word, meaning: meaning, vectors: vectors))
}
let dictionary = Array(Set(entries.map(\.word))).sorted()
let tagger = NLTagger(tagSchemes: [.lexicalClass])
var banks: [String: [String]] = [:]
for word in dictionary {
    tagger.string = word
    tagger.setLanguage(.english, range: word.startIndex..<word.endIndex)
    let tags = tagger.tagHypotheses(at: word.startIndex, unit: .word, scheme: .lexicalClass,
                                    maximumCount: 4).0
    for tag in [NLTag.adverb, .adjective, .noun, .verb] {
        let suffix = tag == .adverb && word.hasSuffix("ly")
        if suffix || tags.isEmpty || tags[tag.rawValue, default: 0] >= 0.05 {
            banks[tag.rawValue.lowercased(), default: []].append(word)
        }
    }
}
let encoder = JSONEncoder()
let out = root.appending(path: "results")
try FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
try encoder.encode(dictionary).write(to: out.appending(path: "dictionary.json"), options: .atomic)
try encoder.encode(banks).write(to: out.appending(path: "banks.json"), options: .atomic)
var rows: [Retrieval] = []
for prompt in examples {
    let start = ProcessInfo.processInfo.systemUptime
    let tokenizer = NLTokenizer(unit: .sentence)
    tokenizer.string = prompt.context
    let sentences = tokenizer.tokens(for: prompt.context.startIndex..<prompt.context.endIndex)
        .map { String(prompt.context[$0]) }
    let queries = ([prompt.context] + sentences.dropLast()).compactMap(vector)
    guard !queries.isEmpty else { throw CocoaError(.fileReadCorruptFile) }
    let ranked = entries.map { entry -> (Entry, Double) in
        var best = -Double.infinity
        for query in queries {
            for embedding in entry.vectors { best = max(best, vDSP.dot(query, embedding)) }
        }
        return (entry, best)
    }.sorted { $0.1 > $1.1 }
    var seen = Set<String>()
    let selected = ranked.map(\.0).filter { seen.insert($0.word).inserted }.prefix(32)
    let words = selected.map(\.word)
    let glosses = selected.map { "\($0.word): \($0.meaning)" }
    let ms = (ProcessInfo.processInfo.systemUptime - start) * 1000
    rows.append(Retrieval(id: prompt.id, words: words, glosses: glosses, ms: ms))
}
try encoder.encode(rows).write(to: out.appending(path: "retrieval.json"), options: .atomic)
print("Indexed \(dictionary.count) distinct single words, \(rows.count) prompts. English embedding revision \(model.revision).")
