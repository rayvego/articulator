import AppKit
import SwiftUI

enum Assistance: String {
    case words, phrases, clarity
}

private final class DividerFragment: NSTextLayoutFragment {
    private var ruleSize: CGSize {
        CGSize(width: textLayoutManager?.textContainer?.size.width ?? layoutFragmentFrame.width,
               height: layoutFragmentFrame.height)
    }

    override var renderingSurfaceBounds: CGRect {
        super.renderingSurfaceBounds.union(CGRect(origin: .zero, size: ruleSize))
    }

    override func draw(at point: CGPoint, in context: CGContext) {
        let size = ruleSize
        context.saveGState()
        context.setFillColor(NSColor.labelColor.withAlphaComponent(0.24).cgColor)
        let center = textLineFragments.first?.typographicBounds.midY ?? size.height / 2
        context.fill(CGRect(x: point.x, y: (point.y + center).rounded(), width: size.width, height: 1))
        context.restoreGState()
    }
}

extension DraftTextView: @preconcurrency NSTextLayoutManagerDelegate {
    func textLayoutManager(_ textLayoutManager: NSTextLayoutManager,
                           textLayoutFragmentFor location: any NSTextLocation,
                           in textElement: NSTextElement) -> NSTextLayoutFragment {
        if let paragraph = textElement as? NSTextParagraph,
           paragraph.attributedString.length <= 5,
           paragraph.attributedString.string.trimmingCharacters(in: .newlines) == "---" {
            return DividerFragment(textElement: textElement, range: nil)
        }
        return NSTextLayoutFragment(textElement: textElement, range: nil)
    }
}

final class DraftTextView: NSTextView {
    private var indicator: NSTextInsertionIndicator? {
        subviews.first { $0 is NSTextInsertionIndicator } as? NSTextInsertionIndicator
    }
    private var caret: CALayer? { indicator?.layer }

    override func keyDown(with event: NSEvent) {
        moveCaret {
            if event.characters == "-", event.modifierFlags.intersection([.command, .control, .option]).isEmpty,
               !hasMarkedText(), insertDividerHyphen() { return }
            super.keyDown(with: event)
        }
    }

    private func insertDividerHyphen() -> Bool {
        let source = string as NSString
        let cursor = selectedRange()
        guard cursor.length == 0 else { return false }
        var start = 0, end = 0, contentEnd = 0
        source.getParagraphStart(&start, end: &end, contentsEnd: &contentEnd, for: cursor)
        guard cursor.location == contentEnd, contentEnd - start <= 2,
              source.substring(with: NSRange(location: start, length: contentEnd - start))
                .allSatisfy({ $0 == "-" }) else { return false }
        if contentEnd - start < 2 {
            insertText("-", replacementRange: cursor)
        } else {
            breakUndoCoalescing()
            // Reuse an existing blank line without pushing the rest of the note down.
            let blankBelow = end > contentEnd && (end == source.length || source.character(at: end) == 10)
            insertText(blankBelow ? "-" : "-\n", replacementRange: cursor)
            if blankBelow { setSelectedRange(NSRange(location: end + 1, length: 0)) }
            scrollRangeToVisible(selectedRange())
            breakUndoCoalescing()
        }
        return true
    }

    private func divider(at index: Int) -> NSRange? {
        let source = string as NSString
        guard index <= source.length else { return nil }
        var start = 0, end = 0, contentEnd = 0
        source.getParagraphStart(&start, end: &end, contentsEnd: &contentEnd,
                                 for: NSRange(location: index, length: 0))
        guard contentEnd - start == 3,
              source.substring(with: NSRange(location: start, length: 3)) == "---" else { return nil }
        return NSRange(location: start, length: end - start)
    }

    private var selectedDivider: NSRange?

    func updateDividerSelection() {
        let cursor = selectedRange()
        if cursor.length == 0, !hasMarkedText(), let range = divider(at: cursor.location) {
            caret?.removeAnimation(forKey: "caretGlide")
            setSelectedRange(range)
            return
        }
        let selected = (3...5).contains(cursor.length) && divider(at: cursor.location) == cursor ? cursor : nil
        if selected != selectedDivider {
            selectedDivider = selected
            selectedTextAttributes = [.backgroundColor: selected == nil ? pink.withAlphaComponent(0.25) : NSColor.clear]
            needsDisplay = true
        }
    }

    override func drawBackground(in rect: NSRect) {
        super.drawBackground(in: rect)
        // Paint one selection across the same container as the rule, independent of glyph width.
        guard let selectedDivider, selectedDivider == selectedRange(),
              let layout = textLayoutManager, let content = layout.textContentManager,
              let location = content.location(content.documentRange.location, offsetBy: selectedDivider.location),
              let fragment = layout.textLayoutFragment(for: location) as? DividerFragment,
              let container = textContainer, let line = fragment.textLineFragments.first else { return }
        let selection = NSRect(x: textContainerOrigin.x,
                               y: textContainerOrigin.y + fragment.layoutFragmentFrame.minY,
                               width: container.size.width, height: line.typographicBounds.height)
        pink.withAlphaComponent(0.25).setFill()
        selection.intersection(rect).fill()
    }

    func handleDivider(_ command: Selector) -> Bool {
        let cursor = selectedRange()
        let backward = command == #selector(moveLeft(_:)) || command == #selector(moveBackward(_:))
            || command == #selector(moveUp(_:))
        if cursor.length == 0 {
            guard command == #selector(deleteBackward(_:)), cursor.location > 0,
                  let previous = divider(at: cursor.location - 1),
                  NSMaxRange(previous) == cursor.location else { return false }
            setSelectedRange(previous)
        } else {
            guard backward, cursor.location > 0, divider(at: cursor.location) == cursor else { return false }
            setSelectedRange(NSRange(location: cursor.location - 1, length: 0))
        }
        scrollRangeToVisible(selectedRange())
        return true
    }

    override func mouseDown(with event: NSEvent) {
        guard event.clickCount == 1, !event.modifierFlags.contains(.shift),
              !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion,
              selectedRange().length == 0, !hasMarkedText(),
              let indicator, let layer = indicator.layer else {
            super.mouseDown(with: event)
            return
        }
        // AppKit tracks the mouse until release. Animate the first frame change inside
        // that tracking loop, before the new position can appear on screen.
        let initial = indicator.frame.origin
        let start = layer.presentation()?.position ?? layer.position
        let viewport = visibleRect
        let wasPosting = indicator.postsFrameChangedNotifications
        indicator.postsFrameChangedNotifications = true
        var moved = false
        let observer = NotificationCenter.default.addObserver(forName: NSView.frameDidChangeNotification,
                                                               object: indicator, queue: nil) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, !moved, indicator.frame.origin != initial else { return }
                moved = true
                guard self.visibleRect == viewport, self.selectedRange().length == 0 else { return }
                if let target = indicator.layer { self.glide(target, from: start) }
            }
        }
        defer {
            NotificationCenter.default.removeObserver(observer)
            indicator.postsFrameChangedNotifications = wasPosting
        }
        super.mouseDown(with: event)
    }

    // Only move the presentation layer. AppKit updates the actual insertion point immediately.
    private func moveCaret(_ edit: () -> Void) {
        guard !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion,
              selectedRange().length == 0, !hasMarkedText(), let layer = caret else {
            edit()
            return
        }
        let start = layer.position
        let visibleStart = layer.presentation()?.position ?? start
        let viewport = visibleRect
        edit()
        guard selectedRange().length == 0, !hasMarkedText(), let target = caret,
              viewport == visibleRect, target === layer else {
            layer.removeAnimation(forKey: "caretGlide")
            return
        }
        guard start != target.position else { return }
        glide(target, from: visibleStart)
    }

    private func glide(_ target: CALayer, from visibleStart: CGPoint) {
        let glide = CABasicAnimation(keyPath: "position")
        glide.fromValue = visibleStart
        glide.toValue = target.position
        glide.duration = 0.1
        glide.timingFunction = CAMediaTimingFunction(controlPoints: 0.23, 1, 0.32, 1)
        target.add(glide, forKey: "caretGlide")
    }
}

private final class SuggestionOverlay: NSVisualEffectView {
    private let content = NSHostingView(rootView: Helper())
    private weak var text: NSTextView?

    init() {
        super.init(frame: .zero)
        material = .popover
        blendingMode = .withinWindow
        wantsLayer = true
        layer?.cornerRadius = 16
        layer?.masksToBounds = true
        layer?.borderWidth = 1
        content.autoresizingMask = [.width, .height]
        content.sizingOptions = []
        addSubview(content)
    }

    required init?(coder: NSCoder) { fatalError() }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        layer?.borderColor = NSColor.separatorColor.cgColor
    }

    func show(_ helper: Helper, beside text: NSTextView) {
        guard let page = text.enclosingScrollView?.superview else { return }
        self.text = text
        content.rootView = helper
        if superview == nil { page.addSubview(self) }
        position()
        isHidden = false
    }

    override func resize(withOldSuperviewSize oldSize: NSSize) {
        position()
    }

    private func position() {
        guard let text, let page = superview, let window else { return }
        let area = page.visibleRect.intersection(page.safeAreaRect).insetBy(dx: 16, dy: 16)
        guard area.width > 0, area.height > 0 else { return }
        let screen = text.firstRect(forCharacterRange: text.selectedRange(), actualRange: nil)
        let caret = page.convert(window.convertFromScreen(screen), from: nil)
        let width = min(310, area.width)
        let above = area.maxY - caret.maxY - 12
        let below = caret.minY - area.minY - 12
        let right = area.maxX - width
        var height = min(460, area.height)
        var x = right
        var y = above > below ? area.maxY - height : area.minY
        if max(above, below) < height && caret.maxX + 16 > right {
            if caret.minX - 16 >= area.minX + width {
                x = area.minX
            } else {
                height = min(height, max(above, below))
                y = above > below ? area.maxY - height : area.minY
            }
        }
        frame = NSRect(x: x, y: y, width: width, height: height)
        content.frame = bounds
    }

    func close() {
        text = nil
        removeFromSuperview()
        content.rootView = Helper()
    }
}

private final class PrivacyBlur: NSView {
    init(over content: NSView) {
        super.init(frame: content.bounds)
        autoresizingMask = [.width, .height]
        wantsLayer = true
        setAccessibilityElement(false)
        content.addSubview(self)
    }

    required init?(coder: NSCoder) { fatalError() }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    func cover(_ covered: Bool, animated: Bool) {
        guard let effect = layer else { return }
        let path = "backgroundFilters.privacy.inputRadius"
        let current = (effect.presentation() ?? effect).backgroundFilters?.first as? CIFilter
        let start = current?.value(forKey: kCIInputRadiusKey) as? NSNumber
        let radius = covered ? 7.0 : 0.0
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }
        effect.removeAnimation(forKey: path)
        guard let blur = CIFilter(name: "CIGaussianBlur", parameters: [kCIInputRadiusKey: radius]) else {
            effect.backgroundColor = covered ? NSColor.windowBackgroundColor.cgColor : nil
            return
        }
        blur.name = "privacy"
        backgroundFilters = [blur]
        guard animated else { return }
        let fade = CABasicAnimation(keyPath: path)
        fade.fromValue = start ?? 0
        fade.toValue = radius
        fade.duration = covered ? 0.10 : 0.18
        fade.timingFunction = CAMediaTimingFunction(controlPoints: 0.23, 1, 0.32, 1)
        effect.add(fade, forKey: path)
    }
}

@MainActor
final class Editor: NSObject, NSTextViewDelegate, NSWindowDelegate {
    let text = DraftTextView(usingTextLayoutManager: true)
    private var draftFont = NSFont.systemFont(ofSize: 21)
    private let ink = NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.aqua, .darkAqua]) == .aqua
            ? NSColor(srgbRed: 20/255, green: 20/255, blue: 20/255, alpha: 1)
            : NSColor(srgbRed: 200/255, green: 200/255, blue: 200/255, alpha: 1)
    }
    let window = NSWindow(
        contentRect: NSRect(x: 0, y: 0, width: 1100, height: 720),
        styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
        backing: .buffered, defer: false)

    private let helper = NSHostingController(rootView: Helper())
    private let suggestions = SuggestionOverlay()
    private let split = NSSplitViewController()
    private var privacy: PrivacyBlur?
    private var modalPrivacy: PrivacyBlur?
    private var covered = false
    let library: Library
    private var pending: Task<Void, Never>?
    private var lastEdit: ContinuousClock.Instant?
    private var revision = 0
    private var dirty = false
    private lazy var notes = NSSplitViewItem(sidebarWithViewController: NSHostingController(rootView:
        Notes(library: library, open: { [weak self] in self?.open($0) },
              create: { [weak self] in self?.create(in: $0) },
              move: { [weak self] in self?.move($0, to: $1) },
              discard: { [weak self] in self?.discard($0) },
              restore: { [weak self] in self?.restore($0) },
              erase: { [weak self] in self?.erase($0) },
              emptyTrash: { [weak self] in self?.emptyTrash() },
              deleteFolder: { [weak self] in self?.deleteFolder($0) },
              newFolder: { [weak self] in self?.newFolder() })))
    private lazy var inspector = NSSplitViewItem(inspectorWithViewController: helper)
    private var active: Assistance?
    private var target = NSRange()
    private var rewriteTask: Task<Void, Never>?
    private(set) var replacement: String?
    private(set) var lookup: WordSession?
    private let access = WordAccess()
    private var invocation = UUID()
    private var priorPanels: (notes: Bool, helper: Bool)? {
        didSet { updateWordCount() }
    }
    private var wordCount: WordCountCorner?
    private var showWordCount: Bool { !library.preferences.bool(forKey: "hideWordCount") }

    init(library: Library) throws {
        self.library = library
        super.init()
        window.delegate = self
        window.isReleasedWhenClosed = false
        window.toolbarStyle = .unified
        window.titlebarSeparatorStyle = .none
        applyAppearance(white: library.preferences.bool(forKey: "whiteMode"))
        window.minSize = NSSize(width: 820, height: 460)
        let scroll = NSScrollView()
        scroll.drawsBackground = false
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        text.isRichText = false
        // Smart dashes can replace a completed divider after the caret leaves it.
        text.isAutomaticDashSubstitutionEnabled = false
        text.textLayoutManager?.delegate = text
        text.allowsUndo = true
        text.drawsBackground = false
        text.isVerticallyResizable = true
        text.autoresizingMask = [.width]
        text.textContainer?.widthTracksTextView = true
        text.textContainer?.lineFragmentPadding = 0
        text.textContainerInset = NSSize(width: 32, height: 16)
        text.setAccessibilityIdentifier("draft")
        draftFont = NSFont(name: library.preferences.string(forKey: "font") ?? "Helvetica", size: 21)
            ?? NSFont.systemFont(ofSize: 21)
        text.font = draftFont
        text.textColor = ink
        text.textStorage?.delegate = self
        text.insertionPointColor = pink
        text.selectedTextAttributes = [.backgroundColor: pink.withAlphaComponent(0.25)]
        text.delegate = self
        scroll.documentView = text

        let page = NSViewController()
        page.view = NSView(frame: window.contentView!.bounds)
        scroll.frame = page.view.bounds
        scroll.autoresizingMask = [.width, .height]
        page.view.addSubview(scroll)
        wordCount = WordCountCorner(text: text, page: page.view)
        updateWordCount()
        split.splitView.isVertical = true
        notes.minimumThickness = 210
        notes.maximumThickness = 320
        notes.preferredThicknessFraction = 0.23
        notes.canCollapse = true
        inspector.canCollapse = true
        inspector.minimumThickness = 278
        inspector.isCollapsed = true
        split.addSplitViewItem(notes)
        split.addSplitViewItem(NSSplitViewItem(viewController: page))
        split.addSplitViewItem(inspector)
        let root = NSViewController()
        root.view = NSView(frame: window.contentView!.bounds)
        root.addChild(split)
        split.view.frame = root.view.bounds
        split.view.autoresizingMask = [.width, .height]
        root.view.addSubview(split.view)
        window.contentViewController = root
        privacy = PrivacyBlur(over: root.view)
        window.setContentSize(NSSize(width: 1100, height: 720))
        let toolbar = NSToolbar(identifier: "Writing")
        toolbar.delegate = self
        toolbar.displayMode = .iconOnly
        window.toolbar = toolbar
        window.center()
        installMenu()
        window.initialFirstResponder = text
        display(try library.open(library.selected))
    }

    func setPrivacy(_ hidden: Bool, reduceMotion: Bool = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion) {
        guard covered != hidden else { return }
        covered = hidden
        updateWordCount()
        updateTitle()
        privacy?.cover(hidden, animated: !reduceMotion)
        if hidden, let content = NSApp.modalWindow?.contentView, content.window !== window,
           modalPrivacy?.superview !== content {
            modalPrivacy = PrivacyBlur(over: content)
        }
        modalPrivacy?.cover(hidden, animated: !reduceMotion)
    }

    private func updateTitle() {
        window.title = covered ? "Articulator" : library.current.title
    }

    func setFont(_ name: String) {
        guard let font = NSFont(name: name, size: 21) else { return }
        draftFont = font
        text.font = font
        if let storage = text.textStorage {
            style(storage, in: NSRange(location: 0, length: storage.length))
        }
        library.preferences.set(name, forKey: "font")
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

    @objc func toggleFocus() {
        if let priorPanels {
            self.priorPanels = nil
            setCollapsed(!priorPanels.notes, for: notes)
            setCollapsed(!priorPanels.helper, for: inspector)
            suggestions.isHidden = false
        } else if notes.isCollapsed && inspector.isCollapsed {
            setCollapsed(false, for: notes)
        } else {
            priorPanels = (!notes.isCollapsed, !inspector.isCollapsed)
            suggestions.isHidden = true
            setCollapsed(true, for: inspector)
            setCollapsed(true, for: notes)
        }
    }

    @objc func toggleNotes() {
        priorPanels = nil
        setCollapsed(!notes.isCollapsed, for: notes)
    }

    @objc func toggleHelper() {
        toggleInspector(animated: false)
    }

    private func toggleInspector(animated: Bool) {
        priorPanels = nil
        if suggestions.superview != nil { dismiss(); return }
        if inspector.isCollapsed {
            resetHelper()
            helper.rootView = Helper()
            setCollapsed(false, for: inspector, animated: animated)
        }
        else {
            resetHelper()
            setCollapsed(true, for: inspector, animated: animated)
        }
    }

    @objc func words() { show(.words) }
    @objc func phrases() { show(.phrases) }
    @objc func clarity() { show(.clarity) }

    func show(_ command: Assistance) {
        guard !text.hasMarkedText() else { return }
        if active != nil { resetHelper() }
        target = text.selectedRange()
        guard command == .words || command == .phrases || target.length > 0 else {
            dismiss()
            NSSound.beep()
            return
        }
        let token = UUID()
        invocation = token
        if command == .clarity {
            priorPanels = nil
            do {
                let passage = try Passage(text.string, range: target, forClarity: true)
                guard let provider = try access.provider(for: command) else { dismiss(); return }
                helper.rootView = Helper(command: .clarity, rewrite: .loading)
                rewriteTask = Task { [weak self] in
                    do {
                        var raw = ""
                        try await provider.stream(.clarity(passage)) { raw = $0 }
                        guard !Task.isCancelled, let self, self.invocation == token else { return }
                        let result = try Rewrite.parse(raw, original: passage.description)
                        if case .edited(let value) = result { self.replacement = value }
                        self.helper.rootView = Helper(command: .clarity, rewrite: .result(result),
                            choose: { [weak self] in self?.applyRewrite(token) })
                    } catch {
                        guard !Task.isCancelled, let self, self.invocation == token else { return }
                        self.helper.rootView = Helper(command: .clarity, rewrite: .failed(error.localizedDescription),
                            choose: { [weak self] in self?.clarity() })
                    }
                }
            } catch WordError.insufficientContext {
                helper.rootView = Helper(command: .clarity, rewrite: .result(.unclear))
            } catch {
                dismiss()
                showError("Couldn’t rewrite the selection", error)
                return
            }
        } else {
            let panel: Helper
            do {
                let passage = try Passage(text.string, range: target)
                guard let provider = try access.provider(for: command) else { dismiss(); return }
                let session = WordSession(passage: passage, provider: provider, preferences: library.preferences,
                    phrases: command == .phrases,
                    focus: { [weak self] in
                        guard let self else { return }
                        self.window.makeFirstResponder(self.text)
                    }, insert: { [weak self] word in self?.accept(passage.insertion(word), token: token) })
                lookup = session
                panel = Helper(session: session)
                session.load()
            } catch WordError.insufficientContext {
                panel = Helper(command: command)
            } catch {
                dismiss()
                showError(command == .phrases ? "Couldn’t find a phrase" : "Couldn’t find a word", error)
                return
            }
            active = command
            if inspector.isCollapsed {
                suggestions.show(panel, beside: text)
            } else {
                helper.rootView = panel
            }
            window.makeFirstResponder(text)
            return
        }
        active = command
        setCollapsed(false, for: inspector)
    }

    private func applyRewrite(_ token: UUID) {
        guard let replacement else { return }
        accept(replacement, token: token)
    }

    @objc private func configureWords() {
        if active != nil { dismiss() }
        do { try access.configure() }
        catch { showError("Couldn’t update Gemini access", error) }
    }

    private func accept(_ replacement: String, token: UUID) {
        guard active != nil, invocation == token, text.selectedRange() == target, !text.hasMarkedText() else { return }
        dismiss()
        text.breakUndoCoalescing()
        text.insertText(replacement, replacementRange: target)
        text.breakUndoCoalescing()
    }

    private func resetHelper() {
        suggestions.close()
        rewriteTask?.cancel()
        rewriteTask = nil
        replacement = nil
        lookup?.cancel()
        lookup = nil
        active = nil
    }

    func dismiss(animated: Bool = false) {
        let lookupOnly = active == .words || active == .phrases
        resetHelper()
        if !lookupOnly { setCollapsed(true, for: inspector, animated: animated) }
        if !animated { helper.rootView = Helper() }
    }

    func textView(_ textView: NSTextView, shouldChangeTextIn affectedCharRange: NSRange,
                  replacementString: String?) -> Bool {
        // Let AppKit group continuous typing, but end a run after a pause or at Return.
        if !textView.hasMarkedText(), let lastEdit,
           lastEdit.duration(to: .now) >= .seconds(1) || replacementString == "\n" {
            textView.breakUndoCoalescing()
        }
        return true
    }

    func textDidChange(_ notification: Notification) {
        wordCount?.refresh()
        lastEdit = .now
        if active != nil { dismiss() }
        dirty = true
        revision += 1
        pending?.cancel()
        pending = Task { [weak self] in
            do { try await Task.sleep(for: .milliseconds(300)) } catch { return }
            self?.autosave()
        }
    }

    func textViewDidChangeSelection(_ notification: Notification) {
        text.updateDividerSelection()
        wordCount?.refresh()
        if active != nil && text.selectedRange() != target { dismiss() }
    }

    func textView(_ textView: NSTextView, doCommandBy selector: Selector) -> Bool {
        if selector == #selector(NSResponder.cancelOperation(_:)), active != nil || !inspector.isCollapsed {
            dismiss()
            return true
        }
        guard !textView.hasMarkedText() else { return false }
        if lookup == nil && text.handleDivider(selector) { return true }
        if let lookup, !inspector.isCollapsed || !suggestions.isHidden { return lookup.handle(selector) }
        guard !inspector.isCollapsed else { return false }
        if active == .clarity && selector == #selector(NSResponder.insertNewline(_:)) {
            applyRewrite(invocation)
            return true
        }
        return false
    }

    private func autosave() {
        guard dirty, !text.hasMarkedText() else { return }
        let draft = Draft(id: library.selected, body: text.string)
        let version = revision
        library.database.asyncWrite({ try draft.write($0) }) { [weak self] _, result in
            Task { @MainActor in
                guard let self, version == self.revision else { return }
                switch result {
                case .success: self.saved(draft)
                case .failure: self.window.subtitle = "Not saved. Press ⌘S to retry."
                }
            }
        }
    }

    private func saved(_ draft: Draft) {
        dirty = false
        library.saved(draft)
        updateTitle()
        window.subtitle = ""
    }

    @discardableResult
    func flush() -> Bool {
        if text.hasMarkedText() { text.unmarkText() }
        guard dirty else { return true }
        pending?.cancel()
        revision += 1
        let draft = Draft(id: library.selected, body: text.string)
        do {
            // A synchronous write on the same queue waits for any older snapshot.
            try library.database.write { try draft.write($0) }
            saved(draft)
            return true
        } catch {
            window.subtitle = "Not saved. Press ⌘S to retry."
            showError("Couldn’t save this note", error)
            return false
        }
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool { flush() }

    private func showError(_ message: String, _ error: Error) {
        let alert = NSAlert()
        alert.messageText = message
        alert.informativeText = error.localizedDescription
        alert.runModal()
    }

    private func display(_ body: String) {
        if active != nil { dismiss() }
        lastEdit = nil
        text.string = body
        text.undoManager?.removeAllActions()
        text.setSelectedRange(NSRange(location: 0, length: 0))
        text.scrollToBeginningOfDocument(nil)
        wordCount?.refresh()
        updateTitle()
        window.subtitle = ""
        window.makeFirstResponder(text)
        // A sidebar click finishes assigning focus after the selection binding returns.
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.window.makeFirstResponder(self.text)
        }
    }

    func open(_ id: Int64) {
        guard id != library.selected, flush() else { return }
        do { display(try library.open(id)) }
        catch { showError("Couldn’t open the note", error) }
    }

    @objc func newNote() { create(in: library.current.folder) }
    @objc private func saveNote() { flush() }
    @objc private func trashCurrent() { discard(library.selected) }

    func discard(_ id: Int64) {
        guard flush() else { return }
        do {
            if let body = try library.discard(id) { display(body) }
        } catch { showError("Couldn’t move the note to Trash", error) }
    }

    func restore(_ id: Int64) {
        guard flush() else { return }
        do { display(try library.restore(id)) }
        catch { showError("Couldn’t restore the note", error) }
    }

    private func confirm(_ title: String, detail: String, action: String) -> Bool {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = detail
        alert.addButton(withTitle: "Cancel")
        alert.addButton(withTitle: action).hasDestructiveAction = true
        return alert.runModal() == .alertSecondButtonReturn
    }

    private func erase(_ note: NoteSummary) {
        guard confirm("Permanently delete “\(note.title)”?", detail: "This note can’t be recovered.", action: "Delete Permanently") else { return }
        do { try library.erase(note.id) }
        catch { showError("Couldn’t delete the note", error) }
    }

    private func emptyTrash() {
        let count = library.trash.count
        let subject = count == 1 ? "the note" : "all \(count) notes"
        guard count > 0, confirm("Permanently delete \(subject) in Trash?",
                                 detail: "This action can’t be undone.", action: "Delete All") else { return }
        do { try library.emptyTrash() }
        catch { showError("Couldn’t empty Trash", error) }
    }

    private func deleteFolder(_ folder: String) {
        guard confirm("Delete “\(folder)”?", detail: "Its notes will move to Notes. Deleted notes will stay in Trash.", action: "Delete Folder"),
              flush() else { return }
        do { try library.deleteFolder(folder) }
        catch { showError("Couldn’t delete the folder", error) }
    }

    private func create(in folder: String?) {
        guard flush() else { return }
        if folder == library.current.folder && text.string.allSatisfy(\.isWhitespace) {
            window.makeFirstResponder(text)
            return
        }
        do {
            if let blank = try library.blankNote(in: folder) {
                open(blank)
                return
            }
            try library.create(in: folder)
            display("")
        } catch { showError("Couldn’t create a note", error) }
    }

    private func move(_ id: Int64, to folder: String?) {
        guard flush() else { return }
        do { try library.move(id, to: folder) }
        catch { showError("Couldn’t move the note", error) }
    }

    @objc private func newFolder() {
        let alert = NSAlert()
        alert.messageText = "New Folder"
        let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 250, height: 24))
        field.placeholderString = "Folder name"
        alert.accessoryView = field
        alert.window.initialFirstResponder = field
        alert.addButton(withTitle: "Create")
        alert.addButton(withTitle: "Cancel").keyEquivalent = "\u{1b}"
        while alert.runModal() == .alertFirstButtonReturn {
            let name = field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !name.isEmpty, !(library.folders + ["Notes", "Trash"]).contains(where: {
                $0.localizedCaseInsensitiveCompare(name) == .orderedSame
            }) else {
                alert.informativeText = "Enter a unique folder name."
                continue
            }
            do {
                try library.addFolder(name)
                priorPanels = nil
                setCollapsed(false, for: notes)
            } catch { showError("Couldn’t create the folder", error) }
            return
        }
    }

    private func applyAppearance(white: Bool) {
        NSApp.appearance = NSAppearance(named: white ? .aqua : .darkAqua)
        window.backgroundColor = white ? .white : NSColor(srgbRed: 20/255, green: 20/255, blue: 20/255, alpha: 1)
    }

    @objc private func toggleWhiteMode(_ sender: NSMenuItem) {
        let white = sender.state == .off
        library.preferences.set(white, forKey: "whiteMode")
        sender.state = white ? .on : .off
        applyAppearance(white: white)
    }

    private func updateWordCount() {
        wordCount?.enabled = showWordCount && priorPanels == nil && !covered
    }

    @objc private func toggleWordCount(_ sender: NSMenuItem) {
        library.preferences.set(showWordCount, forKey: "hideWordCount")
        sender.state = showWordCount ? .on : .off
        updateWordCount()
    }

    private func installMenu() {
        let menu = NSMenu()
        func group(_ title: String) -> NSMenu {
            let submenu = NSMenu(title: title)
            menu.addItem(withTitle: title, action: nil, keyEquivalent: "").submenu = submenu
            return submenu
        }
        let app = group("Articulator")
        app.addItem(withTitle: "Hide Articulator", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h").target = NSApp
        let hideOthers = app.addItem(withTitle: "Hide Others", action: #selector(NSApplication.hideOtherApplications(_:)), keyEquivalent: "h")
        hideOthers.keyEquivalentModifierMask = [.command, .option]
        hideOthers.target = NSApp
        app.addItem(withTitle: "Show All", action: #selector(NSApplication.unhideAllApplications(_:)), keyEquivalent: "").target = NSApp
        app.addItem(.separator())
        app.addItem(withTitle: "Quit Articulator", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        let file = group("File")
        file.addItem(withTitle: "New Note", action: #selector(newNote), keyEquivalent: "n").target = self
        file.addItem(withTitle: "New Folder", action: #selector(newFolder), keyEquivalent: "N").target = self
        file.addItem(withTitle: "Save", action: #selector(saveNote), keyEquivalent: "s").target = self
        file.addItem(withTitle: "Move Note to Trash", action: #selector(trashCurrent), keyEquivalent: "").target = self
        let edit = group("Edit")
        for (name, action, key) in [
            ("Undo", Selector(("undo:")), "z"), ("Redo", Selector(("redo:")), "Z"),
            ("Cut", #selector(NSText.cut(_:)), "x"), ("Copy", #selector(NSText.copy(_:)), "c"),
            ("Paste", #selector(NSText.paste(_:)), "v"), ("Select All", #selector(NSText.selectAll(_:)), "a")
        ] {
            edit.addItem(withTitle: name, action: action, keyEquivalent: key)
        }
        edit.addItem(.separator())
        edit.addItem(withTitle: "Italic", action: #selector(toggleItalic), keyEquivalent: "I").target = self
        let view = group("View")
        let whiteMode = view.addItem(withTitle: "White Mode", action: #selector(toggleWhiteMode(_:)), keyEquivalent: "")
        whiteMode.target = self
        whiteMode.state = library.preferences.bool(forKey: "whiteMode") ? .on : .off
        let count = view.addItem(withTitle: "Show Word Count", action: #selector(toggleWordCount(_:)), keyEquivalent: "")
        count.target = self
        count.state = showWordCount ? .on : .off
        let writing = group("Writing")
        writing.addItem(withTitle: "Gemini Access…", action: #selector(configureWords), keyEquivalent: "").target = self
        for (name, action, key) in [
            ("Find a word", #selector(words), "j"), ("Find an idiom or phrase", #selector(phrases), "i"),
            ("Rewrite for clarity", #selector(clarity), "l"),
            ("Toggle notes", #selector(toggleNotes), "1"),
            ("Toggle helper", #selector(toggleHelper), "2"), ("Toggle Focus Mode", #selector(toggleFocus), ".")
        ] {
            writing.addItem(withTitle: name, action: action, keyEquivalent: key).target = self
        }
        group("Window").addItem(withTitle: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        NSApp.mainMenu = menu
    }
}

extension Editor: @preconcurrency NSTextStorageDelegate {
    // Keep the caret at full line height when it lands on a delimiter.
    private var markerFont: NSFont {
        var thin = CGAffineTransform(scaleX: 0.005, y: 1)
        return CTFontCreateCopyWithAttributes(draftFont, 0, &thin, nil)
    }

    // Formatting before character processing ends can move the caret to the paragraph end.
    func textStorage(_ storage: NSTextStorage, didProcessEditing editedMask: NSTextStorageEditActions,
                     range editedRange: NSRange, changeInLength delta: Int) {
        guard editedMask.contains(.editedCharacters) else { return }
        style(storage, in: (storage.string as NSString).paragraphRange(for: editedRange))
    }

    private func style(_ storage: NSTextStorage, in range: NSRange) {
        guard range.length > 0 else { return }
        let source = (storage.string as NSString).substring(with: range)
        let matches = inlineItalics.matches(in: source, range: NSRange(location: 0, length: range.length))
        storage.beginEditing()
        defer { storage.endEditing() }
        storage.addAttributes([.font: draftFont, .foregroundColor: ink], range: range)
        guard !matches.isEmpty else { return }
        let marker = markerFont
        let manager = NSFontManager.shared
        var italic = manager.convert(draftFont, toHaveTrait: .italicFontMask)
        if !manager.traits(of: italic).contains(.italicFontMask) {
            var shear = CGAffineTransform(a: 1, b: 0, c: 0.22, d: 1, tx: 0, ty: 0)
            italic = CTFontCreateCopyWithAttributes(draftFont, 0, &shear, nil)
        }
        for match in matches {
            var phrase = match.range(at: 1)
            phrase.location += range.location
            storage.addAttribute(.font, value: italic, range: phrase)
            for index in [phrase.location - 1, NSMaxRange(phrase)] {
                storage.addAttributes([.font: marker, .foregroundColor: NSColor.clear],
                                      range: NSRange(location: index, length: 1))
            }
        }
    }

    @objc private func toggleItalic() {
        guard window.firstResponder === text, !text.hasMarkedText() else { return }
        let source = text.string as NSString
        let selection = text.selectedRange()
        let paragraph = source.paragraphRange(for: selection)
        let range: NSRange
        let replacement: String
        let result: NSRange
        if let match = inlineItalics.matches(in: text.string, range: paragraph).first(where: {
            $0.range == selection || NSLocationInRange(selection.location, $0.range)
                && NSMaxRange(selection) <= NSMaxRange($0.range)
        }) {
            range = match.range
            replacement = source.substring(with: match.range(at: 1))
            result = NSRange(location: range.location, length: match.range(at: 1).length)
        } else {
            let phrase = source.substring(with: selection).trimmingCharacters(in: .whitespacesAndNewlines)
            guard !phrase.isEmpty, !phrase.contains("_"), !phrase.contains(where: \.isNewline) else {
                NSSound.beep()
                return
            }
            range = source.range(of: phrase, options: .literal, range: selection)
            replacement = "_\(phrase)_"
            let preview = source.replacingCharacters(in: range, with: replacement)
            let wrapped = NSRange(location: range.location, length: range.length + 2)
            guard inlineItalics.firstMatch(in: preview, options: .withTransparentBounds, range: wrapped)?.range == wrapped else {
                NSSound.beep()
                return
            }
            result = NSRange(location: range.location + 1, length: range.length)
        }
        text.breakUndoCoalescing()
        text.insertText(replacement, replacementRange: range)
        text.setSelectedRange(result)
        text.breakUndoCoalescing()
    }
}

extension Editor: NSToolbarDelegate {
    private static let sidebar = NSToolbarItem.Identifier("Notes")
    private static let compose = NSToolbarItem.Identifier("New Note")
    private static let format = NSToolbarItem.Identifier("Font")
    private static let assistance = NSToolbarItem.Identifier("Helper")

    func toolbarDefaultItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        [Self.sidebar, .sidebarTrackingSeparator, .flexibleSpace, Self.compose, Self.format,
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
        case Self.compose:
            item = NSToolbarItem(itemIdentifier: id)
            symbol = "square.and.pencil"
            item.target = self
            item.action = #selector(newNote)
            item.toolTip = "New note (⌘N)"
        case Self.sidebar, Self.assistance:
            item = NSToolbarItem(itemIdentifier: id)
            symbol = id == Self.sidebar ? "sidebar.left" : "sidebar.right"
            item.target = self
            item.action = #selector(togglePanel(_:))
            item.toolTip = id == Self.sidebar ? "Toggle notes (⌘1)" : "Toggle helper (⌘2)"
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
        if sender.itemIdentifier == Self.sidebar {
            priorPanels = nil
            setCollapsed(!notes.isCollapsed, for: notes, animated: animate)
        } else {
            toggleInspector(animated: animate)
        }
    }
}

extension Editor: NSMenuDelegate {
    @objc private func selectFont(_ sender: NSMenuItem) {
        setFont(sender.title)
        if let menu = sender.menu { menuNeedsUpdate(menu) }
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        for entry in menu.items {
            entry.state = entry.title == draftFont.familyName ? .on : .off
        }
    }
}
