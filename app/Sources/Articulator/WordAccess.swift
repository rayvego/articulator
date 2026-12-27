import AppKit
import Security

@MainActor
final class WordAccess {
    private var key: String?
    private let isolated = CommandLine.arguments.contains("--verify") ||
        ProcessInfo.processInfo.environment["ARTICULATOR_TEST_LIBRARY"] != nil
    private let item: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: "local.rayvego.Articulator",
        kSecAttrAccount as String: "Gemini"
    ]

    private var includePhrases: Bool?

    func provider(for command: Assistance) throws -> (any WordProvider)? {
        if isolated {
            if ProcessInfo.processInfo.environment["ARTICULATOR_TEST_SETUP"] == "1" {
                try configure(command: command)
                return nil
            }
            return FixtureWords()
        }
        if key == nil {
            var query = item
            query[kSecReturnData as String] = true
            var result: CFTypeRef?
            if SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
               let data = result as? Data { key = String(data: data, encoding: .utf8) }
        }
        if key == nil { try configure(command: command) }
        guard let key else { return nil }
        let bank = command == .phrases ? Gemini.phrases : Gemini.vocabulary
        if bank.isEmpty {
            let alert = NSAlert()
            alert.messageText = command == .phrases ? "Rayvel phrases are unavailable" : "Rayvel vocabulary is unavailable"
            alert.informativeText = "Use general vocabulary for this request?"
            alert.addButton(withTitle: "Continue")
            alert.addButton(withTitle: "Cancel")
            guard alert.runModal() == .alertFirstButtonReturn else { return nil }
        } else if command == .phrases {
            if includePhrases == nil {
                let alert = NSAlert()
                alert.messageText = "Include Rayvel phrases?"
                alert.informativeText = "For phrase suggestions, Google receives your selection and nearby text. You can also include Rayvel’s phrase headings, some of which are full sentences. Definitions and examples stay local. This choice lasts until you quit."
                alert.addButton(withTitle: "Include Phrases")
                alert.addButton(withTitle: "General Only")
                alert.addButton(withTitle: "Cancel").keyEquivalent = "\u{1b}"
                switch alert.runModal() {
                case .alertFirstButtonReturn: includePhrases = true
                case .alertSecondButtonReturn: includePhrases = false
                default: return nil
                }
            }
            if includePhrases == false { return Gemini(key: key, bank: "") }
        }
        return Gemini(key: key, bank: bank)
    }

    func configure(command: Assistance? = nil) throws {
        let alert = NSAlert()
        alert.messageText = "Use Gemini for writing assistance?"
        alert.informativeText = """
        When you request words, phrases, meanings or a rewrite, Articulator sends Google your selection, up to 1,200 characters before it and 240 after it. Word suggestions and rewrites include Rayvel’s word list. Related searches include earlier choices.

        Enter your Gemini API key. You can change or remove it in Writing → Gemini Access.
        """
        let field = NSSecureTextField()
        field.placeholderString = "Gemini API key"
        let save = NSButton(checkboxWithTitle: "Remember in Keychain", target: nil, action: nil)
        let stack = NSStackView(views: [field, save])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.frame = NSRect(x: 0, y: 0, width: 300, height: 58)
        field.widthAnchor.constraint(equalToConstant: 300).isActive = true
        alert.accessoryView = stack
        alert.window.initialFirstResponder = field
        let action = switch command {
        case .words: "Find Words"
        case .phrases: "Find Phrases"
        case .clarity: "Preview Rewrite"
        default: "Use Key"
        }
        alert.addButton(withTitle: action)
        alert.addButton(withTitle: "Cancel").keyEquivalent = "\u{1b}"
        if command == nil { alert.addButton(withTitle: "Remove Key") }
        let answer = alert.runModal()
        guard !isolated else { return }
        guard answer == .alertFirstButtonReturn || answer == .alertThirdButtonReturn else { return }
        let value = field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard answer == .alertThirdButtonReturn || !value.isEmpty else {
            throw WordError.message("Enter a Gemini API key to continue.")
        }
        var status: OSStatus
        if answer == .alertThirdButtonReturn || save.state == .off {
            status = SecItemDelete(item as CFDictionary)
            if status == errSecItemNotFound { status = errSecSuccess }
        } else {
            let data = [kSecValueData as String: Data(value.utf8)]
            status = SecItemUpdate(item as CFDictionary, data as CFDictionary)
            if status == errSecItemNotFound {
                status = SecItemAdd(item.merging(data) { _, new in new } as CFDictionary, nil)
            }
        }
        guard status == errSecSuccess else { throw WordError.message("Keychain couldn’t update the key.") }
        key = answer == .alertThirdButtonReturn ? nil : value
        includePhrases = nil
    }
}
