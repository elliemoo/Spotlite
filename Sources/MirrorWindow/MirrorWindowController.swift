import AppKit
import CaptureEngine
import OSLog
import QuartzCore

/// The standalone window that live-mirrors a capture region. This window is what
/// the user shares in Zoom / Teams / Meet.
///
/// Requirements it must keep: `sharingType == .readOnly` so conferencing apps can
/// pick it up, a stable window title for the share picker, and content locked to
/// the region's aspect ratio.
@MainActor
public final class MirrorWindowController: NSObject, NSWindowDelegate {

    private static let logger = Logger(subsystem: "com.spotlite.app", category: "MirrorWindow")

    public let window: NSWindow
    private let frameView: FrameView

    /// Called when the user closes the window — stop the capture stream here.
    public var onClose: (() -> Void)?

    public init(region: CaptureRegion) {
        frameView = FrameView()

        window = NSWindow(
            contentRect: CGRect(origin: .zero, size: region.rect.size),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Spotlite"
        window.sharingType = .readOnly
        window.contentAspectRatio = region.rect.size
        // The stream delivers pixels for the region at its on-screen size; growing
        // the window past that means upscaling a fixed-resolution image, which turns
        // the share blurry. Cap at native size — shrinking (downscale) stays sharp.
        window.contentMaxSize = region.rect.size
        window.contentMinSize = CGSize(
            width: CaptureRegion.minimumSideLength * 4,
            height: CaptureRegion.minimumSideLength * 4 * (region.rect.height / region.rect.width)
        )
        window.contentView = frameView
        window.isReleasedWhenClosed = false
        window.center()

        super.init()
        window.delegate = self
    }

    public func show() {
        window.makeKeyAndOrderFront(nil)
    }

    public func close() {
        window.close()
    }

    /// Displays the latest captured frame.
    public func display(frame: CGImage) {
        frameView.show(frame)
    }

    public func windowWillClose(_ notification: Notification) {
        Self.logger.info("mirror window closed")
        onClose?()
    }
}

/// Renders captured frames directly as layer contents — no NSImage wrapper, no
/// extra interpolation pass, and Retina-correct `contentsScale` so a 2x frame
/// maps 1:1 onto a 2x backing store.
private final class FrameView: NSView {

    init() {
        super.init(frame: .zero)
        wantsLayer = true
        layerContentsRedrawPolicy = .never
        layer?.backgroundColor = NSColor.black.cgColor
        layer?.contentsGravity = .resizeAspect
        layer?.minificationFilter = .trilinear
        layer?.magnificationFilter = .linear
    }

    required init?(coder: NSCoder) {
        fatalError("FrameView does not support NSCoding")
    }

    func show(_ image: CGImage) {
        layer?.contents = image
    }

    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        layer?.contentsScale = window?.backingScaleFactor ?? 2
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        layer?.contentsScale = window?.backingScaleFactor ?? 2
    }
}
