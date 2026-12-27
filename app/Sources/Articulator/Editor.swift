import AppKit
import SwiftUI

enum Assistance {
    case words, clarity, craft
}

@MainActor
final class Editor: NSObject, NSTextViewDelegate {
    let text = NSTextView(usingTextLayoutManager: true)
    let window = NSWindow(
        contentRect: NSRect(x: 0, y: 0, width: 1100, height: 720),
        styleMask: [.titled, .closable, .miniaturizable, .resizable],
        backing: .buffered, defer: false)

    func show(_ command: Assistance) {}
    func dismiss() {}
}
