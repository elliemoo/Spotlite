import CoreGraphics
import Foundation
import OSLog
import ScreenCaptureKit

public enum CaptureEngineError: Error, Equatable {
    case permissionDenied
    case displayNotFound
    case notImplemented
}

/// Owns the ScreenCaptureKit stream for one capture region.
///
/// Lifecycle: check/request Screen Recording permission → `start(region:displayID:)`
/// → frames arrive via `frameHandler` → `stop()`. Actor-isolated so start/stop and
/// display-reconfiguration handling can't race.
public actor CaptureEngine {

    private static let logger = Logger(subsystem: "com.spotlite.app", category: "CaptureEngine")

    /// Called with each captured frame. Set before calling `start`.
    public var frameHandler: (@Sendable (CGImage) -> Void)?

    public private(set) var isRunning = false

    public init() {}

    // MARK: - Permission (TCC)

    /// Whether Screen Recording permission is already granted.
    /// Does not prompt the user.
    public static func hasScreenRecordingPermission() -> Bool {
        CGPreflightScreenCaptureAccess()
    }

    /// Triggers the system Screen Recording prompt (first call only; afterwards the
    /// user must enable it in System Settings → Privacy & Security → Screen Recording).
    /// Returns whether permission is granted.
    @discardableResult
    public static func requestScreenRecordingPermission() -> Bool {
        CGRequestScreenCaptureAccess()
    }

    // MARK: - Stream lifecycle

    public func setFrameHandler(_ handler: @escaping @Sendable (CGImage) -> Void) {
        frameHandler = handler
    }

    /// Starts capturing the given region of the given display.
    public func start(region: CaptureRegion, displayID: CGDirectDisplayID) async throws {
        guard Self.hasScreenRecordingPermission() else {
            Self.logger.error("Screen Recording permission not granted")
            throw CaptureEngineError.permissionDenied
        }
        // TODO: SCShareableContent → SCContentFilter(display:excludingWindows:) with
        // Spotlite's own windows excluded (feedback-loop prevention), SCStreamConfiguration
        // sized from region.pixelRect(scaleFactor:), then SCStream start.
        Self.logger.info("start requested for region \(String(describing: region.rect)) on display \(displayID)")
        throw CaptureEngineError.notImplemented
    }

    /// Stops the active stream, if any.
    public func stop() async {
        guard isRunning else { return }
        // TODO: SCStream stopCapture.
        isRunning = false
        Self.logger.info("capture stopped")
    }
}
