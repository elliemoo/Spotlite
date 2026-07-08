import AppKit
import CaptureEngine
import OSLog

/// Presents a full-screen transparent overlay on a display and lets the user
/// click-drag a rectangle, optionally locked to an aspect ratio.
/// Completes with the selected region (points, bottom-left origin, local to
/// the screen) or nil if the user cancels (Esc or a too-small drag).
@MainActor
public final class SelectionOverlayController {

    private static let logger = Logger(subsystem: "com.spotlite.app", category: "SelectionOverlay")

    private var panel: SelectionPanel?

    public init() {}

    /// Begins an interactive selection on the given screen.
    /// - Parameter aspectRatio: width/height to lock the selection to (e.g. 16.0/9.0),
    ///   or nil for a free-form selection.
    public func beginSelection(
        on screen: NSScreen,
        aspectRatio: CGFloat? = nil,
        completion: @escaping @MainActor (CaptureRegion?) -> Void
    ) {
        cancel()
        Self.logger.info("beginning selection on \(screen.localizedName) (aspectRatio: \(aspectRatio.map(String.init(describing:)) ?? "free"))")
        let panel = SelectionPanel(screen: screen, aspectRatio: aspectRatio) { [weak self] region in
            self?.cancel()
            completion(region)
        }
        self.panel = panel
        panel.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    /// Dismisses the overlay if it is showing.
    public func cancel() {
        panel?.orderOut(nil)
        panel = nil
    }
}

/// Borderless full-screen panel hosting the selection view.
private final class SelectionPanel: NSPanel {

    init(
        screen: NSScreen,
        aspectRatio: CGFloat?,
        onComplete: @escaping @MainActor (CaptureRegion?) -> Void
    ) {
        super.init(
            contentRect: screen.frame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        level = .screenSaver
        // The overlay must never appear in captures or screen shares.
        sharingType = .none
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        isReleasedWhenClosed = false
        contentView = SelectionView(aspectRatio: aspectRatio, onComplete: onComplete)
    }

    // Borderless panels refuse key status by default; we need it for Esc.
    override var canBecomeKey: Bool { true }
}

/// Draws the dimmed backdrop + live selection rectangle and tracks the drag.
private final class SelectionView: NSView {

    private let aspectRatio: CGFloat?
    private let onComplete: @MainActor (CaptureRegion?) -> Void
    private var dragStart: CGPoint?
    private var dragCurrent: CGPoint?

    init(aspectRatio: CGFloat?, onComplete: @escaping @MainActor (CaptureRegion?) -> Void) {
        self.aspectRatio = aspectRatio
        self.onComplete = onComplete
        super.init(frame: .zero)
    }

    required init?(coder: NSCoder) {
        fatalError("SelectionView does not support NSCoding")
    }

    override var acceptsFirstResponder: Bool { true }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .crosshair)
    }

    private func selectedRegion(from start: CGPoint, to end: CGPoint) -> CaptureRegion {
        if let aspectRatio {
            return CaptureRegion(from: start, to: end, aspectRatio: aspectRatio)
        }
        return CaptureRegion(from: start, to: end)
    }

    override func mouseDown(with event: NSEvent) {
        dragStart = convert(event.locationInWindow, from: nil)
        dragCurrent = dragStart
        needsDisplay = true
    }

    override func mouseDragged(with event: NSEvent) {
        dragCurrent = convert(event.locationInWindow, from: nil)
        needsDisplay = true
    }

    override func mouseUp(with event: NSEvent) {
        defer {
            dragStart = nil
            dragCurrent = nil
        }
        guard let start = dragStart else {
            onComplete(nil)
            return
        }
        let end = convert(event.locationInWindow, from: nil)
        let region = selectedRegion(from: start, to: end)
        onComplete(region.isValid ? region : nil)
    }

    override func keyDown(with event: NSEvent) {
        let escapeKeyCode: UInt16 = 53
        if event.keyCode == escapeKeyCode {
            onComplete(nil)
        } else {
            super.keyDown(with: event)
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        NSColor.black.withAlphaComponent(0.25).setFill()
        bounds.fill()

        guard let start = dragStart, let current = dragCurrent else { return }
        let selection = selectedRegion(from: start, to: current).rect

        // Punch the selection out of the dimming layer.
        NSColor.clear.setFill()
        selection.fill(using: .copy)

        let border = NSBezierPath(rect: selection)
        border.lineWidth = 2
        NSColor.controlAccentColor.setStroke()
        border.stroke()

        // Live size readout under the selection, like the system screenshot tool.
        let label = "\(Int(selection.width)) × \(Int(selection.height))" + (aspectRatio != nil ? "  (16:9)" : "")
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .medium),
            .foregroundColor: NSColor.white,
        ]
        let size = label.size(withAttributes: attributes)
        let labelOrigin = CGPoint(x: selection.midX - size.width / 2, y: max(selection.minY - size.height - 6, 4))
        let backdrop = CGRect(origin: labelOrigin, size: size).insetBy(dx: -6, dy: -3)
        NSColor.black.withAlphaComponent(0.6).setFill()
        NSBezierPath(roundedRect: backdrop, xRadius: 4, yRadius: 4).fill()
        label.draw(at: labelOrigin, withAttributes: attributes)
    }
}
