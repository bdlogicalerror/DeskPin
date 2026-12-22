import XCTest
@testable import DeskPinCore

final class BadgePlacementTests: XCTestCase {
    private let badgeSize = CGSize(width: 140, height: 36)
    private let primary = CGRect(x: 0, y: 0, width: 1440, height: 900)
    private let secondary = CGRect(x: 1440, y: 0, width: 1920, height: 1080)

    func testDefaultOriginPlacesTopRightWithStagger() {
        let first = BadgePlacement.defaultOrigin(badgeSize: badgeSize, in: primary, existingCount: 0)
        let second = BadgePlacement.defaultOrigin(badgeSize: badgeSize, in: primary, existingCount: 1)

        XCTAssertEqual(first.x, 1440 - 140 - 20, accuracy: 0.01)
        XCTAssertEqual(first.y, 900 - 36 - 20, accuracy: 0.01)
        XCTAssertEqual(second.x, first.x, accuracy: 0.01)
        XCTAssertEqual(second.y, first.y - 46, accuracy: 0.01)

        let wrapped = BadgePlacement.defaultOrigin(badgeSize: badgeSize, in: primary, existingCount: 50)
        XCTAssertTrue(primary.contains(CGRect(origin: wrapped, size: badgeSize)))
    }

    func testClampedOriginKeepsVisibleSingleScreen() {
        let farTopLeft = CGPoint(x: -500, y: 2000)
        let clamped = BadgePlacement.clampedOrigin(farTopLeft, badgeSize: badgeSize, within: [primary])

        XCTAssertEqual(clamped.x, 8, accuracy: 0.01)
        XCTAssertEqual(clamped.y, 900 - 36 - 8, accuracy: 0.01)
    }

    func testClampedOriginHandlesUnpluggedMonitor() {
        let unplugged = CGPoint(x: 2400, y: 500)
        let clamped = BadgePlacement.clampedOrigin(unplugged, badgeSize: badgeSize, within: [primary])

        XCTAssertEqual(clamped.x, 1440 - 140 - 8, accuracy: 0.01)
        XCTAssertEqual(clamped.y, 500, accuracy: 0.01)
    }

    func testClampedOriginPreservesValidMultiMonitorOrigin() {
        let onSecondary = CGPoint(x: 2000, y: 600)
        let clamped = BadgePlacement.clampedOrigin(onSecondary, badgeSize: badgeSize, within: [primary, secondary])

        XCTAssertEqual(clamped.x, 2000, accuracy: 0.01)
        XCTAssertEqual(clamped.y, 600, accuracy: 0.01)
    }

    func testClampedOriginReturnsInputWhenNoScreens() {
        let point = CGPoint(x: 321, y: 654)
        let clamped = BadgePlacement.clampedOrigin(point, badgeSize: badgeSize, within: [])
        XCTAssertEqual(clamped, point)
    }

    func testSnappedOriginSnapsNearEdgesAndLeavesCenterAlone() {
        let nearRightTop = CGPoint(x: 1440 - 140 - 18, y: 900 - 36 - 4)
        let snapped = BadgePlacement.snappedOrigin(nearRightTop, badgeSize: badgeSize, in: primary)
        XCTAssertEqual(snapped.x, 1440 - 140 - 12, accuracy: 0.01)
        XCTAssertEqual(snapped.y, 900 - 36 - 12, accuracy: 0.01)

        let center = CGPoint(x: 650, y: 420)
        let unsnapped = BadgePlacement.snappedOrigin(center, badgeSize: badgeSize, in: primary)
        XCTAssertEqual(unsnapped, center)
    }
}
