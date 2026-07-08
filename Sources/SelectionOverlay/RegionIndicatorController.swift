import AppKit

/// Shows a persistent "on air" border around the region currently being shared,
/// so the presenter always knows exactly what viewers can see.
///
/// The indicator is click-through (`ignoresMouseEvents`) and `sharingType = .none`,
/// and Spotlite's capture filter excludes its own windows — so the border is
/// visible to the presenter but never appears in the shared output.
@MainActor
public final class RegionIndicatorController {

    private var panel: NSPanel?

    public init() {}

    /// Shows the indicator around a rect in global (bottom-left origin) screen coordinates.
    public func show(around globalRect: CGRect) {
        hide()
        let borderWidth: CGFloat = 3
        let frame = globalRect.insetBy(dx: -borderWidth, dy: -borderWidth)

        let panel = NSPanel(
            contentRect: frame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.level = .floating
        panel.sharingType = .none
        panel.ignoresMouseEvents = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.isReleasedWhenClosed = false
        panel.contentView = IndicatorBorderView(borderWidth: borderWidth)
        panel.orderFrontRegardless()
        self.panel = panel
    }

    public func hide() {
        panel?.orderOut(nil)
        panel = nil
    }
}

private final class IndicatorBorderView: NSView {

    private let borderWidth: CGFloat

    init(borderWidth: CGFloat) {
        self.borderWidth = borderWidth
        super.init(frame: .zero)
    }

    required init?(coder: NSCoder) {
        fatalError("IndicatorBorderView does not support NSCoding")
    }

    override func draw(_ dirtyRect: NSRect) {
        let border = NSBezierPath(rect: bounds.insetBy(dx: borderWidth / 2, dy: borderWidth / 2))
        border.lineWidth = borderWidth
        NSColor.systemGreen.setStroke()
        border.stroke()
    }
}
