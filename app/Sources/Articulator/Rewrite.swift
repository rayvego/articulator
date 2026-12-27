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
            func numbers(_ text: String) -> [Substring] {
                text.matches(of: /\d+(?:[.,]\d+)*/).map(\.output).sorted()
            }
            guard numbers(body) == numbers(original) else {
                throw WordError.message("The rewrite changed a number. Your original is unchanged.")
            }
            if hasTentativeClaim(original) && !hasTentativeClaim(body) {
                throw WordError.message("The rewrite may sound too certain. Your original is unchanged.")
            }
            let leading = original.prefix(while: \.isWhitespace)
            let trailing = original.reversed().prefix(while: \.isWhitespace).reversed()
            let replacement = String(leading) + body + String(trailing)
            return replacement == original ? .unchanged : .edited(replacement)
        }
    }

    private static func hasTentativeClaim(_ text: String) -> Bool {
        // A request can be rephrased with “please” without changing a claim's certainty.
        let request = /\b(?:if\s+you\s+could|could\s+you)\s+(?:please\s+|kindly\s+)?(?:let|tell|share|send|check|give|reply|confirm|provide|review|help|explain|take|look|forward|update)\b/.ignoresCase()
        let claims = text.replacing(request, with: " ")
        return claims.contains(/\b(may|might|could|perhaps|possibly|probably|maybe|I think|I suspect)\b/.ignoresCase())
    }
}
