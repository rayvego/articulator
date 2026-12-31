import AppKit

final class WordCountCorner: NSView {
    private let badge = NSVisualEffectView()
    private let label = NSTextField(labelWithString: "")
    private weak var text: NSTextView?
    private var counting: Task<Void, Never>?
    private var hovering = false
    var enabled = true {
        didSet { updateVisibility() }
    }

    init(text: NSTextView, page: NSView) {
        self.text = text
        super.init(frame: NSRect(x: page.bounds.width - 200, y: 0, width: 200, height: 64))
        autoresizingMask = [.minXMargin, .maxYMargin]
        page.addSubview(self)
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.inVisibleRect, .activeInKeyWindow,
            .mouseEnteredAndExited], owner: self))
        badge.blendingMode = .withinWindow
        badge.material = .popover
        badge.wantsLayer = true
        badge.layer?.cornerRadius = 13
        badge.layer?.masksToBounds = true
        badge.isHidden = true
        label.font = .monospacedDigitSystemFont(ofSize: 12, weight: .medium)
        label.textColor = .secondaryLabelColor
        label.setAccessibilityIdentifier("word-count")
        badge.addSubview(label)
        addSubview(badge)
    }

    required init?(coder: NSCoder) { fatalError() }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func mouseEntered(with event: NSEvent) {
        hovering = true
        updateVisibility()
    }

    override func mouseExited(with event: NSEvent) {
        hovering = false
        updateVisibility()
    }

    private func updateVisibility() {
        if hovering && enabled {
            refresh()
        } else {
            counting?.cancel()
            badge.isHidden = true
        }
    }

    func refresh() {
        guard enabled, hovering, let text else { return }
        counting?.cancel()
        let body = text.string
        let selection = text.selectedRange()
        counting = Task { [weak self] in
            let value = await Self.count(body, selection: selection)
            guard !Task.isCancelled, let self else { return }
            label.stringValue = value
            label.sizeToFit()
            label.frame.origin = NSPoint(x: 10, y: round((26 - label.frame.height) / 2))
            let width = label.frame.width + 20
            badge.frame = NSRect(x: bounds.width - 32 - width, y: 16, width: width, height: 26)
            badge.isHidden = false
        }
    }

    @concurrent private static func count(_ body: String, selection: NSRange) async -> String {
        var total = 0
        var selected = 0
        (body as NSString).enumerateSubstrings(in: NSRange(location: 0, length: body.utf16.count),
                                             options: [.byWords, .substringNotRequired]) { _, word, _, stop in
            if Task.isCancelled { stop.pointee = true; return }
            total += 1
            if NSIntersectionRange(word, selection).length > 0 { selected += 1 }
        }
        let prefix = selection.length > 0 ? "\(selected.formatted()) of " : ""
        return prefix + total.formatted() + (total == 1 ? " word" : " words")
    }
}
