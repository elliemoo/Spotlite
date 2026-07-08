import AppKit
import CaptureEngine
import MirrorWindow
import OSLog
import SelectionOverlay
import SwiftUI

/// Wires the three modules together: selection overlay → capture engine → mirror window.
@MainActor
final class SpotliteController: ObservableObject {

    private static let logger = Logger(subsystem: "com.spotlite.app", category: "App")

    @Published var hasPermission = CaptureEngine.hasScreenRecordingPermission()
    @Published var isCapturing = false
    @Published var lockToWidescreen = false
    @Published var lastError: String?

    private let engine = CaptureEngine()
    private let overlay = SelectionOverlayController()
    private let indicator = RegionIndicatorController()
    private var mirror: MirrorWindowController?

    private var permissionMonitor: Timer?

    init() {
        startPermissionMonitor()
    }

    private static let didRequestPermissionKey = "didRequestScreenRecordingPermission"

    func requestPermission() {
        // The system prompt appears only once per app, ever. On the first click let
        // that prompt do its job alone (it has its own "Open System Settings" button);
        // opening Settings ourselves at the same time double-fires. Only on repeat
        // clicks — when the prompt is spent and nothing visible would happen — do we
        // send the user straight to the right pane.
        let promptAlreadySpent = UserDefaults.standard.bool(forKey: Self.didRequestPermissionKey)
        let granted = CaptureEngine.requestScreenRecordingPermission()
        hasPermission = CaptureEngine.hasScreenRecordingPermission()
        if !granted, promptAlreadySpent {
            openScreenRecordingSettings()
        }
        UserDefaults.standard.set(true, forKey: Self.didRequestPermissionKey)
    }

    func openScreenRecordingSettings() {
        guard let url = URL(
            string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture"
        ) else { return }
        NSWorkspace.shared.open(url)
    }

    /// TCC grants land while we're running (the user flips a toggle in System
    /// Settings) — poll so the UI picks the change up without a manual refresh.
    private func startPermissionMonitor() {
        permissionMonitor = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                let granted = CaptureEngine.hasScreenRecordingPermission()
                if granted != self.hasPermission {
                    self.hasPermission = granted
                }
            }
        }
    }

    /// Ready-made regions relative to the current screen, for one-click sharing
    /// without drawing.
    enum RegionPreset: String, CaseIterable, Identifiable {
        case leftHalf = "Left Half"
        case rightHalf = "Right Half"
        case centerHalf = "Centered Half"

        var id: String { rawValue }

        /// The preset rect in screen-local points (bottom-left origin).
        func rect(in screenSize: CGSize) -> CGRect {
            switch self {
            case .leftHalf:
                CGRect(x: 0, y: 0, width: screenSize.width / 2, height: screenSize.height)
            case .rightHalf:
                CGRect(x: screenSize.width / 2, y: 0, width: screenSize.width / 2, height: screenSize.height)
            case .centerHalf:
                CGRect(
                    x: screenSize.width / 4,
                    y: screenSize.height / 4,
                    width: screenSize.width / 2,
                    height: screenSize.height / 2
                )
            }
        }
    }

    /// Starts capturing a preset region of the screen the mouse is on — no drag needed.
    func startPreset(_ preset: RegionPreset) {
        lastError = nil
        guard let screen = currentScreen() else {
            lastError = "No screen available."
            return
        }
        let region = CaptureRegion(rect: preset.rect(in: screen.frame.size))
        startCapture(of: region, on: screen)
    }

    /// Starts a new click-drag selection on the screen the mouse is on.
    func newCaptureRegion() {
        lastError = nil
        guard let screen = currentScreen() else {
            lastError = "No screen available."
            return
        }
        overlay.beginSelection(
            on: screen,
            aspectRatio: lockToWidescreen ? 16.0 / 9.0 : nil
        ) { [weak self] region in
            guard let self else { return }
            guard let region else {
                Self.logger.info("selection cancelled")
                return
            }
            self.startCapture(of: region, on: screen)
        }
    }

    func stopCapture() {
        indicator.hide()
        mirror?.onClose = nil
        mirror?.close()
        mirror = nil
        Task { await engine.stop() }
        isCapturing = false
    }

    // MARK: - Private

    /// The screen the mouse is currently on, falling back to the main screen.
    private func currentScreen() -> NSScreen? {
        let mouse = NSEvent.mouseLocation
        return NSScreen.screens.first(where: { $0.frame.contains(mouse) }) ?? NSScreen.main
    }

    /// - Parameter region: points, bottom-left origin, local to `screen` (AppKit space).
    private func startCapture(of region: CaptureRegion, on screen: NSScreen) {
        guard
            let screenNumber = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber
        else {
            lastError = "Could not identify the selected display."
            return
        }
        let displayID = CGDirectDisplayID(screenNumber.uint32Value)

        // AppKit rects are bottom-left origin; ScreenCaptureKit wants top-left.
        let flipped = CaptureRegion(rect: CGRect(
            x: region.rect.origin.x,
            y: screen.frame.height - region.rect.maxY,
            width: region.rect.width,
            height: region.rect.height
        ))

        // Replace any existing mirror session.
        mirror?.onClose = nil
        mirror?.close()

        let mirror = MirrorWindowController(region: region)
        mirror.onClose = { [weak self] in self?.stopCapture() }
        self.mirror = mirror
        mirror.show()

        Task {
            await engine.setFrameHandler { [weak mirror] frame in
                Task { @MainActor in
                    mirror?.display(frame: frame)
                }
            }
            do {
                try await engine.start(
                    region: flipped,
                    displayID: displayID,
                    scaleFactor: screen.backingScaleFactor
                )
                isCapturing = true
                // "On air" border around the shared zone, in global screen coordinates.
                indicator.show(around: region.rect.offsetBy(
                    dx: screen.frame.origin.x,
                    dy: screen.frame.origin.y
                ))
            } catch CaptureEngineError.permissionDenied {
                lastError = "Screen Recording permission is required. Enable it in System Settings → Privacy & Security."
                hasPermission = false
                stopCapture()
            } catch {
                Self.logger.error("capture failed: \(error.localizedDescription)")
                lastError = "Capture failed: \(error.localizedDescription)"
                stopCapture()
            }
        }
    }
}
