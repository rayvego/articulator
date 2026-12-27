import Foundation

enum Rewrite: Equatable, Sendable {
    case edited(String)
    case unchanged
    case unclear

    static func parse(_ response: String, original: String) throws -> Self {
        struct Reply: Decodable {
            enum Status: String, Decodable { case edited, unchanged, unclear }
            let status: Status
            let replacement: String
        }
        let invalid = WordError.message("Couldn’t get a complete rewrite. Try again.")
        guard let reply = try? JSONDecoder().decode(Reply.self, from: Data(response.utf8)) else { throw invalid }
        switch reply.status {
        case .unchanged: return .unchanged
        case .unclear: return .unclear
        case .edited:
            let body = reply.replacement.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !body.isEmpty else { throw invalid }
            let leading = original.prefix(while: \.isWhitespace)
            let trailing = original.reversed().prefix(while: \.isWhitespace).reversed()
            let replacement = String(leading) + body + String(trailing)
            return replacement == original ? .unchanged : .edited(replacement)
        }
    }

}
