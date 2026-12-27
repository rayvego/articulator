import AppKit
import SwiftUI

enum Assistance: String {
    case words, clarity, craft
}

@MainActor
final class Editor: NSObject, NSTextViewDelegate, NSWindowDelegate {
    let text = NSTextView(usingTextLayoutManager: true)
    let window = NSWindow(
        contentRect: NSRect(x: 0, y: 0, width: 1100, height: 720),
        styleMask: [.titled, .closable, .miniaturizable, .resizable],
        backing: .buffered, defer: false)

    private let notes = NSHostingView(rootView: Notes())
    private let helper = NSHostingView(rootView: Helper())
    private var active: Assistance?
    private var target = NSRange()
    private var choices: [String] = []
    private var index = 0
    private var filter = WordKind.any

    override init() {
        super.init()
        window.delegate = self
        window.isReleasedWhenClosed = false
        window.title = "Articulator  ·  Scratch note (unsaved)"
        window.titlebarAppearsTransparent = true
        window.appearance = NSAppearance(named: .darkAqua)
        window.backgroundColor = NSColor(srgbRed: 20/255, green: 20/255, blue: 20/255, alpha: 1)
        window.minSize = NSSize(width: 820, height: 460)
        window.center()

        let scroll = NSScrollView()
        scroll.drawsBackground = false
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        text.isRichText = false
        text.allowsUndo = true
        text.drawsBackground = false
        text.isVerticallyResizable = true
        text.autoresizingMask = [.width]
        text.textContainer?.widthTracksTextView = true
        text.textContainerInset = NSSize(width: 42, height: 32)
        text.font = NSFont(name: "Helvetica", size: 21)
        text.textColor = NSColor(srgbRed: 200/255, green: 200/255, blue: 200/255, alpha: 1)
        text.insertionPointColor = pink
        text.selectedTextAttributes = [.backgroundColor: pink.withAlphaComponent(0.25)]
        text.delegate = self
        scroll.documentView = text

        let columns = NSStackView(views: [notes, scroll, helper])
        notes.sizingOptions = []
        helper.sizingOptions = []
        columns.distribution = .fill
        columns.orientation = .horizontal
        columns.spacing = 0
        columns.alignment = .height
        notes.widthAnchor.constraint(equalToConstant: 190).isActive = true
        helper.widthAnchor.constraint(equalToConstant: 270).isActive = true
        helper.isHidden = true
        let bar = NSHostingView(rootView: Bar(
            toggleNotes: { [weak self] in self?.toggleNotes() },
            font: { [weak self] name in self?.setFont(name) },
            toggleHelper: { [weak self] in self?.toggleHelper() }))
        let layout = NSStackView(views: [bar, columns])
        layout.orientation = .vertical
        layout.alignment = .width
        layout.spacing = 0
        layout.wantsLayer = true
        layout.layer?.backgroundColor = window.backgroundColor.cgColor
        window.contentView = layout
        installMenu()
        window.initialFirstResponder = text
    }

    func setFont(_ name: String) {
        guard let font = NSFont(name: name, size: 21) else { return }
        text.font = font
        window.makeFirstResponder(text)
    }

    @objc func toggleNotes() {
        notes.isHidden.toggle()
        window.makeFirstResponder(text)
    }

    @objc func toggleHelper() {
        if helper.isHidden {
            helper.isHidden = false
            window.makeFirstResponder(text)
        } else {
            dismiss()
        }
    }

    @objc func words() { show(.words) }
    @objc func clarity() { show(.clarity) }
    @objc func craft() { show(.craft) }

    func show(_ command: Assistance) {
        guard !text.hasMarkedText() else { return }
        target = text.selectedRange()
        guard command == .words ? target.length == 0 : target.length > 0 else {
            dismiss()
            NSSound.beep()
            return
        }
        active = command
        filter = .any
        refresh()
        helper.isHidden = false
        window.makeFirstResponder(text)
    }

    private func refresh() {
        guard let active else { return }
        index = 0
        switch active {
        case .words: choices = filter.examples
        case .clarity: choices = ["It might help."]
        case .craft: choices = []
        }
        render(active)
    }

    private func render(_ command: Assistance) {
        helper.rootView = Helper(command: command, choices: choices, index: index, filter: filter,
            change: { [weak self] kind in
                self?.filter = kind
                self?.refresh()
                self?.window.makeFirstResponder(self?.text)
            }, choose: { [weak self] i in self?.accept(i) })
    }

    private func accept(_ i: Int) {
        guard active != nil, text.selectedRange() == target, choices.indices.contains(i) else { return }
        let replacement = choices[i]
        dismiss()
        text.breakUndoCoalescing()
        text.insertText(replacement, replacementRange: target)
        text.breakUndoCoalescing()
    }

    func dismiss() {
        active = nil
        helper.isHidden = true
        helper.rootView = Helper()
        window.makeFirstResponder(text)
    }

    func textDidChange(_ notification: Notification) {
        if active != nil { dismiss() }
    }

    func textViewDidChangeSelection(_ notification: Notification) {
        if active != nil && text.selectedRange() != target { dismiss() }
    }

    func textView(_ textView: NSTextView, doCommandBy selector: Selector) -> Bool {
        if selector == #selector(NSResponder.cancelOperation(_:)), !helper.isHidden {
            dismiss()
            return true
        }
        guard let active, !choices.isEmpty, !textView.hasMarkedText() else { return false }
        switch selector {
        case #selector(NSResponder.moveDown(_:)): index = min(index + 1, choices.count - 1)
        case #selector(NSResponder.moveUp(_:)): index = max(index - 1, 0)
        case #selector(NSResponder.insertNewline(_:)): accept(index); return true
        default: return false
        }
        render(active)
        return true
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        guard !text.string.isEmpty else { return true }
        let alert = NSAlert()
        alert.messageText = "Discard this scratch note?"
        alert.informativeText = "This prototype does not save notes."
        alert.addButton(withTitle: "Keep writing")
        alert.addButton(withTitle: "Discard")
        return alert.runModal() == .alertSecondButtonReturn
    }

    private func installMenu() {
        let menu = NSMenu()
        func group(_ title: String) -> NSMenu {
            let submenu = NSMenu(title: title)
            menu.addItem(withTitle: title, action: nil, keyEquivalent: "").submenu = submenu
            return submenu
        }
        group("Articulator").addItem(withTitle: "Quit Articulator", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        let edit = group("Edit")
        for (name, action, key) in [
            ("Undo", Selector(("undo:")), "z"), ("Redo", Selector(("redo:")), "Z"),
            ("Cut", #selector(NSText.cut(_:)), "x"), ("Copy", #selector(NSText.copy(_:)), "c"),
            ("Paste", #selector(NSText.paste(_:)), "v"), ("Select All", #selector(NSText.selectAll(_:)), "a")
        ] {
            edit.addItem(withTitle: name, action: action, keyEquivalent: key)
        }
        let writing = group("Writing")
        for (name, action, key) in [
            ("Find a word", #selector(words), "j"), ("Rewrite for clarity", #selector(clarity), "l"),
            ("Find patterns", #selector(craft), "k"), ("Toggle notes", #selector(toggleNotes), "1"),
            ("Toggle helper", #selector(toggleHelper), "2")
        ] {
            writing.addItem(withTitle: name, action: action, keyEquivalent: key).target = self
        }
        group("Window").addItem(withTitle: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        NSApp.mainMenu = menu
    }
}
