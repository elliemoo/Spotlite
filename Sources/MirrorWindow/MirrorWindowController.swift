import AppKit
import CaptureEngine
import OSLog

/// The standalone window that live-mirrors a capture region. This window is what
/// the user shares in Zoom / Teams / Meet.
///
/// Requirements it must keep: `sharingType == .readOnly` so conferencing apps can
/// pick it up, a stable window title for the share picker, and content sized to
/// the region's aspect ratio.
@MainActor
public final class MirrorWindowController {

    private static let logger = Logger(subsystem: "com.spotlite.app", category: "MirrorWindow")

    public let window: NSWindow
    private let imageView: NSImageView

    public init(region: CaptureRegion) {
        imageView = NSImageView()
        imageView.imageScaling = .scaleProportionallyUpOrDown

        window = NSWindow(
            contentRect: CGRect(origin: .zero, size: region.rect.size),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Spotlite"
        window.sharingType = .readOnly
        window.contentAspectRatio = region.rect.size
        window.contentView = imageView
        window.center()
    }

    public func show() {
        window.makeKeyAndOrderFront(nil)
    }

    /// Displays the latest captured frame.
    public func display(frame: CGImage) {
        imageView.image = NSImage(cgImage: frame, size: .zero)
    }
}
