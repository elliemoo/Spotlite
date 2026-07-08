import XCTest
@testable import CaptureEngine

final class CaptureRegionTests: XCTestCase {

    // MARK: - Drag normalization

    func testDragTopLeftToBottomRight() {
        let region = CaptureRegion(from: CGPoint(x: 10, y: 20), to: CGPoint(x: 110, y: 220))
        XCTAssertEqual(region.rect, CGRect(x: 10, y: 20, width: 100, height: 200))
    }

    func testDragBottomRightToTopLeftProducesSameRect() {
        let forward = CaptureRegion(from: CGPoint(x: 10, y: 20), to: CGPoint(x: 110, y: 220))
        let backward = CaptureRegion(from: CGPoint(x: 110, y: 220), to: CGPoint(x: 10, y: 20))
        XCTAssertEqual(forward, backward)
    }

    func testNegativeRectIsStandardized() {
        let region = CaptureRegion(rect: CGRect(x: 100, y: 100, width: -50, height: -40))
        XCTAssertEqual(region.rect, CGRect(x: 50, y: 60, width: 50, height: 40))
    }

    // MARK: - Aspect-constrained drags

    func testAspectConstrainedDragWideDominant() {
        // 160pt across, only 10pt down, locked to 16:9 → height follows width.
        let region = CaptureRegion(from: .zero, to: CGPoint(x: 160, y: 10), aspectRatio: 16.0 / 9.0)
        XCTAssertEqual(region.rect.width, 160)
        XCTAssertEqual(region.rect.height, 90)
    }

    func testAspectConstrainedDragTallDominant() {
        // 10pt across, 90pt down, locked to 16:9 → width follows height.
        let region = CaptureRegion(from: .zero, to: CGPoint(x: 10, y: 90), aspectRatio: 16.0 / 9.0)
        XCTAssertEqual(region.rect.width, 160)
        XCTAssertEqual(region.rect.height, 90)
    }

    func testAspectConstrainedDragPreservesDirection() {
        // Dragging up-left from (200, 200) must grow the rect up-left, not down-right.
        let region = CaptureRegion(from: CGPoint(x: 200, y: 200), to: CGPoint(x: 40, y: 190), aspectRatio: 16.0 / 9.0)
        XCTAssertEqual(region.rect, CGRect(x: 40, y: 110, width: 160, height: 90))
    }

    // MARK: - Validity

    func testTinyDragIsInvalid() {
        let region = CaptureRegion(from: .zero, to: CGPoint(x: 5, y: 5))
        XCTAssertFalse(region.isValid)
    }

    func testMinimumSizeIsValid() {
        let side = CaptureRegion.minimumSideLength
        let region = CaptureRegion(from: .zero, to: CGPoint(x: side, y: side))
        XCTAssertTrue(region.isValid)
    }

    // MARK: - Clamping to display bounds

    func testClampInsideBoundsIsUnchanged() {
        let bounds = CGRect(x: 0, y: 0, width: 1920, height: 1080)
        let region = CaptureRegion(rect: CGRect(x: 100, y: 100, width: 300, height: 200))
        XCTAssertEqual(region.clamped(to: bounds), region)
    }

    func testClampOverhangingRegionIsClipped() {
        let bounds = CGRect(x: 0, y: 0, width: 1920, height: 1080)
        let region = CaptureRegion(rect: CGRect(x: 1800, y: 1000, width: 300, height: 200))
        XCTAssertEqual(region.clamped(to: bounds)?.rect, CGRect(x: 1800, y: 1000, width: 120, height: 80))
    }

    func testClampFullyOutsideBoundsReturnsNil() {
        let bounds = CGRect(x: 0, y: 0, width: 1920, height: 1080)
        let region = CaptureRegion(rect: CGRect(x: 3000, y: 3000, width: 100, height: 100))
        XCTAssertNil(region.clamped(to: bounds))
    }

    // MARK: - Point → pixel conversion (Retina)

    func testPixelRectAtScaleTwo() {
        let region = CaptureRegion(rect: CGRect(x: 10, y: 20, width: 100, height: 50))
        XCTAssertEqual(region.pixelRect(scaleFactor: 2), CGRect(x: 20, y: 40, width: 200, height: 100))
    }

    func testPixelRectRoundsOutwardSoNoContentIsLost() {
        // 10.3pt at 2x = 20.6px — origin must round down, far edge must round up.
        let region = CaptureRegion(rect: CGRect(x: 10.3, y: 0, width: 100, height: 50))
        let pixels = region.pixelRect(scaleFactor: 2)
        XCTAssertEqual(pixels.minX, 20)
        XCTAssertGreaterThanOrEqual(pixels.maxX, 220.6)
    }

    // MARK: - Moving

    func testOffsetMovesOriginOnly() {
        let region = CaptureRegion(rect: CGRect(x: 10, y: 20, width: 100, height: 50))
        let moved = region.offsetBy(dx: 5, dy: -10)
        XCTAssertEqual(moved.rect, CGRect(x: 15, y: 10, width: 100, height: 50))
    }
}
