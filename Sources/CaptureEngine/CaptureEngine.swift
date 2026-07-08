import CoreGraphics
import CoreImage
import CoreMedia
import Foundation
import OSLog
import ScreenCaptureKit

public enum CaptureEngineError: Error, Equatable {
    case permissionDenied
    case displayNotFound
}

/// Owns the ScreenCaptureKit stream for one capture region.
///
/// Lifecycle: check/request Screen Recording permission → `setFrameHandler` →
/// `start(region:displayID:scaleFactor:)` → frames arrive on the handler →
/// `stop()`. Actor-isolated so start/stop can't race.
public actor CaptureEngine {

    private static let logger = Logger(subsystem: "com.spotlite.app", category: "CaptureEngine")

    private var stream: SCStream?
    private var output: FrameOutput?
    private var frameHandler: (@Sendable (CGImage) -> Void)?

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

    /// Called with each captured frame. Set before calling `start`.
    public func setFrameHandler(_ handler: @escaping @Sendable (CGImage) -> Void) {
        frameHandler = handler
    }

    /// Starts capturing the given region of the given display.
    ///
    /// - Parameters:
    ///   - region: the area to capture, in points, top-left origin, local to the
    ///     display (ScreenCaptureKit's coordinate space — flip AppKit rects first).
    ///   - displayID: the display to capture from.
    ///   - scaleFactor: the display's backing scale factor, for pixel-exact output.
    public func start(
        region: CaptureRegion,
        displayID: CGDirectDisplayID,
        scaleFactor: CGFloat
    ) async throws {
        guard Self.hasScreenRecordingPermission() else {
            Self.logger.error("Screen Recording permission not granted")
            throw CaptureEngineError.permissionDenied
        }
        await stop()

        let content = try await SCShareableContent.excludingDesktopWindows(
            false,
            onScreenWindowsOnly: true
        )
        guard let display = content.displays.first(where: { $0.displayID == displayID }) else {
            Self.logger.error("display \(displayID) not found in shareable content")
            throw CaptureEngineError.displayNotFound
        }

        // Exclude Spotlite's own windows so the mirror window can't capture
        // itself and create a feedback loop.
        let ownPID = pid_t(ProcessInfo.processInfo.processIdentifier)
        let ownWindows = content.windows.filter { $0.owningApplication?.processID == ownPID }
        let filter = SCContentFilter(display: display, excludingWindows: ownWindows)

        let pixels = region.pixelRect(scaleFactor: scaleFactor)
        let configuration = SCStreamConfiguration()
        configuration.sourceRect = region.rect
        configuration.width = Int(pixels.width)
        configuration.height = Int(pixels.height)
        configuration.pixelFormat = kCVPixelFormatType_32BGRA
        configuration.minimumFrameInterval = CMTime(value: 1, timescale: 30)
        configuration.showsCursor = true
        configuration.captureResolution = .best

        let output = FrameOutput(handler: frameHandler)
        let stream = SCStream(filter: filter, configuration: configuration, delegate: output)
        try stream.addStreamOutput(output, type: .screen, sampleHandlerQueue: FrameOutput.queue)
        try await stream.startCapture()

        self.stream = stream
        self.output = output
        isRunning = true
        Self.logger.info("capture started: \(String(describing: region.rect)) on display \(displayID) @\(scaleFactor)x")
    }

    /// Stops the active stream, if any.
    public func stop() async {
        guard let stream else { return }
        do {
            try await stream.stopCapture()
        } catch {
            // Already-stopped streams throw; nothing actionable.
            Self.logger.debug("stopCapture: \(error.localizedDescription)")
        }
        self.stream = nil
        output = nil
        isRunning = false
        Self.logger.info("capture stopped")
    }
}

/// Receives sample buffers off the capture queue and forwards decoded frames.
private final class FrameOutput: NSObject, SCStreamOutput, SCStreamDelegate {

    static let queue = DispatchQueue(label: "com.spotlite.app.frames", qos: .userInteractive)

    private static let logger = Logger(subsystem: "com.spotlite.app", category: "FrameOutput")

    private let handler: (@Sendable (CGImage) -> Void)?
    private let ciContext = CIContext()

    init(handler: (@Sendable (CGImage) -> Void)?) {
        self.handler = handler
    }

    func stream(
        _ stream: SCStream,
        didOutputSampleBuffer sampleBuffer: CMSampleBuffer,
        of type: SCStreamOutputType
    ) {
        guard
            type == .screen,
            sampleBuffer.isValid,
            let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer)
        else { return }

        let ciImage = CIImage(cvPixelBuffer: pixelBuffer)
        guard let cgImage = ciContext.createCGImage(ciImage, from: ciImage.extent) else { return }
        handler?(cgImage)
    }

    func stream(_ stream: SCStream, didStopWithError error: Error) {
        Self.logger.error("stream stopped with error: \(error.localizedDescription)")
    }
}
