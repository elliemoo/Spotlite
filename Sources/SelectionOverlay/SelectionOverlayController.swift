import AppKit
import CaptureEngine
import OSLog

/// Presents a full-screen transparent overlay on a display and lets the user
/// click-drag a rectangle. Completes with the selected region (in the screen's
/// point coordinate space) or nil if the user cancels (Esc / too-small drag).
@MainActor
public final class SelectionOverlayController {

    private static let logger = Logger(subsystem: "com.spotlite.app", category: "SelectionOverlay")

    private var overlayWindow: NSWindow?

    public init() {}

    /// Begins an interactive selection on the given screen.
    public func beginSelection(
        on screen: NSScreen,
        completion: @escaping @MainActor (CaptureRegion?) -> Void
    ) {
        // TODO: borderless NSPanel at .screenSaver level covering `screen.frame`,
        // crosshair cursor, mouseDown/Dragged/Up → CaptureRegion(from:to:),
        // marching-ants rect drawing, Esc to cancel. The panel must set
        // sharingType = .none so the overlay itself is never captured.
        Self.logger.info("beginSelection requested on \(screen.localizedName) — not implemented yet")
        completion(nil)
    }

    /// Dismisses the overlay if it is showing.
    public func cancel() {
        overlayWindow?.orderOut(nil)
        overlayWindow = nil
    }
}
