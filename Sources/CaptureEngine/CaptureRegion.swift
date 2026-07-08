import CoreGraphics

/// A user-selected screen region, in points, within a single display's coordinate space.
///
/// Pure geometry only — no AppKit or ScreenCaptureKit dependencies, so it can be
/// unit-tested without a live screen. Conversion between AppKit's bottom-left
/// origin and Core Graphics' top-left origin happens at the call site.
public struct CaptureRegion: Equatable, Sendable {

    /// Smallest useful selection, in points. Drags smaller than this are rejected.
    public static let minimumSideLength: CGFloat = 16

    /// The selected rectangle in points. Always standardized (positive width/height).
    public var rect: CGRect

    public init(rect: CGRect) {
        self.rect = rect.standardized
    }

    /// Builds a region from a click-drag constrained to an aspect ratio (width/height),
    /// e.g. 16.0/9.0. The larger drag dimension wins; the drag direction is preserved.
    public init(from start: CGPoint, to end: CGPoint, aspectRatio: CGFloat) {
        let dx = end.x - start.x
        let dy = end.y - start.y
        let width = max(abs(dx), abs(dy) * aspectRatio)
        let height = width / aspectRatio
        let constrainedEnd = CGPoint(
            x: start.x + (dx < 0 ? -width : width),
            y: start.y + (dy < 0 ? -height : height)
        )
        self.init(from: start, to: constrainedEnd)
    }

    /// Builds a region from the two corners of a click-drag, in any order.
    public init(from start: CGPoint, to end: CGPoint) {
        self.init(rect: CGRect(
            x: min(start.x, end.x),
            y: min(start.y, end.y),
            width: abs(end.x - start.x),
            height: abs(end.y - start.y)
        ))
    }

    /// Whether the region is large enough to capture.
    public var isValid: Bool {
        rect.width >= Self.minimumSideLength && rect.height >= Self.minimumSideLength
    }

    /// The region clipped to the given display bounds.
    /// Returns nil if the region falls entirely outside the bounds.
    public func clamped(to bounds: CGRect) -> CaptureRegion? {
        let intersection = rect.intersection(bounds)
        guard !intersection.isNull, !intersection.isEmpty else { return nil }
        return CaptureRegion(rect: intersection)
    }

    /// The region in physical pixels for a display with the given backing scale factor.
    /// Origin and size are rounded outward to whole pixels so no selected content is lost.
    public func pixelRect(scaleFactor: CGFloat) -> CGRect {
        let scaled = CGRect(
            x: rect.origin.x * scaleFactor,
            y: rect.origin.y * scaleFactor,
            width: rect.width * scaleFactor,
            height: rect.height * scaleFactor
        )
        return scaled.integral
    }

    /// Moves the region by the given delta, in points.
    public func offsetBy(dx: CGFloat, dy: CGFloat) -> CaptureRegion {
        CaptureRegion(rect: rect.offsetBy(dx: dx, dy: dy))
    }
}
