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
        styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
        backing: .buffered, defer: false)

    private let helper = NSHostingController(rootView: Helper())
    private let split = NSSplitViewController()
    private lazy var notes = NSSplitViewItem(sidebarWithViewController: NSHostingController(rootView: Notes()))
    private lazy var inspector = NSSplitViewItem(inspectorWithViewController: helper)
    private var active: Assistance?
    private var target = NSRange()
    private var choices: [String] = []
    private var index = 0
    private var filter = WordKind.any

    override init() {
        super.init()
        window.delegate = self
        window.isReleasedWhenClosed = false
        window.title = "Scratch note"
        window.subtitle = "Unsaved"
        window.toolbarStyle = .unified
        window.titlebarSeparatorStyle = .none
        window.appearance = NSAppearance(named: .darkAqua)
        window.backgroundColor = NSColor(srgbRed: 20/255, green: 20/255, blue: 20/255, alpha: 1)
        window.minSize = NSSize(width: 820, height: 460)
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
        text.textContainer?.lineFragmentPadding = 0
        text.textContainerInset = NSSize(width: 20, height: 16)
        text.setAccessibilityIdentifier("draft")
        text.font = NSFont(name: "Helvetica", size: 21)
        text.textColor = NSColor(srgbRed: 200/255, green: 200/255, blue: 200/255, alpha: 1)
        text.insertionPointColor = pink
        text.selectedTextAttributes = [.backgroundColor: pink.withAlphaComponent(0.25)]
        text.delegate = self
        scroll.documentView = text

        let page = NSViewController()
        page.view = scroll
        split.splitView.isVertical = true
        notes.minimumThickness = 210
        notes.maximumThickness = 320
        notes.preferredThicknessFraction = 0.23
        notes.canCollapse = true
        inspector.canCollapse = true
        inspector.isCollapsed = true
        split.addSplitViewItem(notes)
        split.addSplitViewItem(NSSplitViewItem(viewController: page))
        split.addSplitViewItem(inspector)
        window.contentViewController = split
        window.setContentSize(NSSize(width: 1100, height: 720))
        let toolbar = NSToolbar(identifier: "Writing")
        toolbar.delegate = self
        toolbar.displayMode = .iconOnly
        window.toolbar = toolbar
        window.center()
        installMenu()
        window.initialFirstResponder = text
    }

    func setFont(_ name: String) {
        guard let font = NSFont(name: name, size: 21) else { return }
        text.font = font
        window.toolbar?.items.first { $0.itemIdentifier == Self.format }?.toolTip = "Font: \(name)"
        window.makeFirstResponder(text)
    }

    private func setCollapsed(_ collapsed: Bool, for item: NSSplitViewItem, animated: Bool = false) {
        if animated {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = collapsed ? 0.20 : 0.25
                context.timingFunction = CAMediaTimingFunction(controlPoints: 0.32, 0.72, 0, 1)
                item.animator().isCollapsed = collapsed
            }
        } else {
            item.isCollapsed = collapsed
        }
        window.makeFirstResponder(text)
    }

    @objc func toggleNotes() { setCollapsed(!notes.isCollapsed, for: notes) }

    @objc func toggleHelper() {
        toggleInspector(animated: false)
    }

    private func toggleInspector(animated: Bool) {
        if inspector.isCollapsed {
            active = nil
            helper.rootView = Helper()
            setCollapsed(false, for: inspector, animated: animated)
        }
        else { dismiss(animated: animated) }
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
        setCollapsed(false, for: inspector)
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

    func dismiss(animated: Bool = false) {
        active = nil
        setCollapsed(true, for: inspector, animated: animated)
        if !animated { helper.rootView = Helper() }
    }

    func textDidChange(_ notification: Notification) {
        if active != nil { dismiss() }
    }

    func textViewDidChangeSelection(_ notification: Notification) {
        if active != nil && text.selectedRange() != target { dismiss() }
    }

    func textView(_ textView: NSTextView, doCommandBy selector: Selector) -> Bool {
        if selector == #selector(NSResponder.cancelOperation(_:)), !inspector.isCollapsed {
            dismiss()
            return true
        }
        guard !inspector.isCollapsed, let active, !choices.isEmpty, !textView.hasMarkedText() else { return false }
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

extension Editor: NSToolbarDelegate {
    private static let library = NSToolbarItem.Identifier("Notes")
    private static let format = NSToolbarItem.Identifier("Font")
    private static let assistance = NSToolbarItem.Identifier("Helper")

    func toolbarDefaultItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        [Self.library, .sidebarTrackingSeparator, .flexibleSpace, Self.format,
         .inspectorTrackingSeparator, Self.assistance]
    }

    func toolbarAllowedItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        toolbarDefaultItemIdentifiers(toolbar)
    }

    func toolbar(_ toolbar: NSToolbar, itemForItemIdentifier id: NSToolbarItem.Identifier,
                 willBeInsertedIntoToolbar flag: Bool) -> NSToolbarItem? {
        let item: NSToolbarItem
        let symbol: String
        switch id {
        case Self.library, Self.assistance:
            item = NSToolbarItem(itemIdentifier: id)
            symbol = id == Self.library ? "sidebar.left" : "sidebar.right"
            item.target = self
            item.action = #selector(togglePanel(_:))
            item.toolTip = id == Self.library ? "Toggle notes (⌘1)" : "Toggle helper (⌘2)"
        case Self.format:
            let picker = NSMenuToolbarItem(itemIdentifier: id)
            picker.showsIndicator = false
            let menu = NSMenu()
            menu.autoenablesItems = false
            menu.delegate = self
            for family in ["Kalam", "Helvetica", "JetBrains Mono", "Manrope", "Inter", "Georgia"] {
                let entry = menu.addItem(withTitle: family, action: #selector(selectFont(_:)), keyEquivalent: "")
                entry.target = self
                entry.isEnabled = NSFont(name: family, size: 21) != nil
            }
            picker.menu = menu
            item = picker
            item.toolTip = "Choose font"
            symbol = "textformat"
        default: return nil
        }
        item.label = id.rawValue
        item.image = NSImage(systemSymbolName: symbol, accessibilityDescription: item.label)
        return item
    }

    @objc private func togglePanel(_ sender: NSToolbarItem) {
        activatePanel(sender, event: NSApp.currentEvent?.type,
                      reduceMotion: NSWorkspace.shared.accessibilityDisplayShouldReduceMotion)
    }

    func activatePanel(_ sender: NSToolbarItem, event: NSEvent.EventType?, reduceMotion: Bool) {
        let animate = !reduceMotion && (event == .leftMouseUp || event == .leftMouseDown)
        if sender.itemIdentifier == Self.library {
            setCollapsed(!notes.isCollapsed, for: notes, animated: animate)
        } else {
            toggleInspector(animated: animate)
        }
    }
}

extension Editor: NSMenuDelegate {
    @objc private func selectFont(_ sender: NSMenuItem) { setFont(sender.title) }

    func menuNeedsUpdate(_ menu: NSMenu) {
        for entry in menu.items {
            entry.state = entry.title == text.font?.familyName ? .on : .off
        }
    }
}
