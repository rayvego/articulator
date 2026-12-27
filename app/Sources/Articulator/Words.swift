import Foundation

enum WordKind: String, CaseIterable, Sendable {
    case any = "Any", noun = "Noun", verb = "Verb", adjective = "Adjective", adverb = "Adverb"
}

enum Reach: String, CaseIterable, Sendable {
    case natural = "Natural", precise = "Precise", adventurous = "Adventurous"
}

struct Passage: Encodable, Sendable {
    let before, description, after: String
}

struct WordQuery: Sendable {
    let passage: Passage
    let kind: WordKind
    let reach: Reach
    let anchor: String?
    let exclude: [String]
}

enum WordRequest: Sendable {
    case suggestions(WordQuery)
    case meaning(Passage, String)
}

protocol WordProvider: Sendable {
    func stream(_ request: WordRequest, receive: @escaping @MainActor @Sendable (String) -> Void) async throws
}
