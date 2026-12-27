import Foundation

@main
struct ClaritySmoke {
    @MainActor static func main() async {
        guard let key = ProcessInfo.processInfo.environment["GEMINI_API_KEY"],
              let bank = try? String(contentsOfFile: ".build/Rayvel.txt", encoding: .utf8),
              !bank.isEmpty else { exit(1) }
        let cases = [
            "So, like, what I basically wanted to say is that I think it might help if we, like, waited until Friday.",
            "The thing is that the app might freeze if we do this, so if that happens I don't want you to ship it. Save the logs either way.",
            "He gave the application a review that he did purely out of duty and with barely any effort.",
            "The link between the two cases was so weak that it barely held up.",
            "She smiled in a way that showed she was a little embarrassed.",
            "I like the way you tell it. It sounds like home.",
            "Only 3 of 12 samples failed. We still don't know why.",
            "Can you, like, make the thing do that other thing instead?"
        ]
        var failed = false
        for (model, vocabulary) in [(Gemini.Model.flash, bank), (.lite, bank), (.flash, "")] {
            let provider = Gemini(key: key, bank: vocabulary, model: model)
            print(model.rawValue, vocabulary.isEmpty ? "control" : "Rayvel")
            for text in cases {
                do {
                    let passage = try Passage(text, range: NSRange(location: 0, length: text.utf16.count), forClarity: true)
                    var raw = ""
                    let start = ContinuousClock.now
                    try await provider.stream(.clarity(passage)) { raw = $0 }
                    print(try Rewrite.parse(raw, original: text), start.duration(to: .now))
                } catch { print(error.localizedDescription); failed = true }
            }
        }
        if failed { exit(1) }
    }
}
