import Foundation

@main
struct WordSmoke {
    @MainActor static func main() async {
        do { try await check() }
        catch { print(error.localizedDescription); exit(1) }
    }

    @MainActor static func check() async throws {
        guard let key = ProcessInfo.processInfo.environment["GEMINI_API_KEY"] else { exit(1) }
        let provider = Gemini(key: key, bank: try String(contentsOfFile: ".build/Rayvel.txt", encoding: .utf8))
        let noise = "fjaskldj qopwueir"
        let passage = try Passage(noise, range: NSRange(location: noise.utf16.count, length: 0))
        do {
            try await provider.stream(.suggestions(WordQuery(passage: passage, kind: .any, reach: .precise,
                                                            anchor: nil, exclude: []))) { _ in exit(1) }
            exit(1)
        } catch WordError.insufficientContext { print("Declined random input") }
        func run(_ request: WordRequest) async throws -> [String] {
            var words: [String] = []
            try await provider.stream(request) { words.append($0) }
            print(words.joined(separator: " | "))
            guard !words.isEmpty else { exit(1) }
            return words
        }
        for (prefix, description, suffix) in [
            ("Watching everyone else move on made me feel ", "", "."),
            ("I felt ", "happy for them but sad about my own lack of progress", "."),
            ("I missed her terribly. Looking at the empty chair left me ", "", ".")
        ] {
            let passage = try Passage(prefix + description + suffix,
                range: NSRange(location: prefix.utf16.count, length: description.utf16.count))
            let words = try await run(.suggestions(WordQuery(passage: passage, kind: .any, reach: .precise,
                                                             anchor: nil, exclude: [])))
            if !description.isEmpty {
                let response = try await run(.meaning(passage, words[0]))
                _ = try WordMeaning.parse(response[0], for: words[0])
                _ = try await run(.suggestions(WordQuery(passage: passage, kind: .any, reach: .precise,
                                                         anchor: words[0], exclude: words)))
            }
        }
    }
}
