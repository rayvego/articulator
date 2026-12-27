import Foundation

@main
struct PhraseSmoke {
    @MainActor static func main() async {
        guard let key = ProcessInfo.processInfo.environment["GEMINI_API_KEY"] else { exit(1) }
        let provider = Gemini(key: key, bank: .fixed("beat around the bush\nbreak the ice\nskirt the issue"))
        do {
            let prefix = "He tried to "
            let selection = "avoid the real question"
            let passage = try Passage(prefix + selection + ".", range: NSRange(location: prefix.utf16.count, length: selection.utf16.count))
            let query = WordQuery(passage: passage, kind: .any, reach: .precise, anchor: nil, exclude: [], phrases: true)
            var results: [String] = []
            try await provider.stream(.suggestions(query)) { results.append($0) }
            guard let first = results.first else { exit(1) }
            print(results)
            var raw = ""
            try await provider.stream(.meaning(passage, first)) { raw = $0 }
            print(try WordMeaning.parse(raw, for: first))
            let more = WordQuery(passage: passage, kind: .any, reach: .precise, anchor: first, exclude: results, phrases: true)
            var related: [String] = []
            try await provider.stream(.suggestions(more)) { related.append($0) }
            guard !related.isEmpty, Set(related).isDisjoint(with: results) else { exit(1) }
            print(related)
        } catch { print(error.localizedDescription); exit(1) }
    }
}
