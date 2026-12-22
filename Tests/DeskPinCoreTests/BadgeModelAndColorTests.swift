import XCTest
@testable import DeskPinCore

final class BadgeModelAndColorTests: XCTestCase {
    func testBadgeItemCodableRoundTrip() throws {
        let id = UUID()
        let item = BadgeItem(
            id: id,
            name: "Work",
            symbolName: "briefcase.fill",
            colorHex: "#6366F1",
            position: BadgePosition(x: 120.5, y: 640.0),
            isVisible: false,
            isClickThrough: true,
            spaceUUID: "03B4EB92-A950-47EE-8F90-290176C147F9",
            displayUUID: "37D8832A-2D66-02CA-B9F7-8F30A301B230",
            desktopNumber: 2
        )

        let data = try JSONEncoder().encode(item)
        let decoded = try JSONDecoder().decode(BadgeItem.self, from: data)
        XCTAssertEqual(decoded, item)
    }

    func testBadgeItemDecodesLegacyPayloadWithoutSpaceMetadata() throws {
        let id = UUID()
        let legacyJSON = """
        {
            "id": "\(id.uuidString)",
            "name": "Legacy",
            "symbolName": "star.fill",
            "colorHex": "#3B82F6",
            "isVisible": true,
            "isClickThrough": false
        }
        """.data(using: .utf8)!

        let decoded = try JSONDecoder().decode(BadgeItem.self, from: legacyJSON)
        XCTAssertEqual(decoded.id, id)
        XCTAssertEqual(decoded.name, "Legacy")
        XCTAssertNil(decoded.spaceUUID)
        XCTAssertNil(decoded.displayUUID)
        XCTAssertNil(decoded.desktopNumber)
    }

    func testBadgeItemDefaults() {
        let item = BadgeItem(
            name: "Coding",
            symbolName: "terminal.fill",
            colorHex: "#3B82F6"
        )

        XCTAssertTrue(item.isVisible)
        XCTAssertFalse(item.isClickThrough)
        XCTAssertNil(item.position)
    }

    func testHexColorParseWithAndWithoutHash() {
        let withHash = HexColor.parse("#3B82F6")
        let withoutHash = HexColor.parse("3b82f6")

        XCTAssertNotNil(withHash)
        XCTAssertNotNil(withoutHash)
        if let c1 = withHash, let c2 = withoutHash {
            XCTAssertEqual(c1.red, 0x3B / 255.0, accuracy: 0.002)
            XCTAssertEqual(c1.green, 0x82 / 255.0, accuracy: 0.002)
            XCTAssertEqual(c1.blue, 0xF6 / 255.0, accuracy: 0.002)
            XCTAssertEqual(c2.red, c1.red, accuracy: 0.0001)
            XCTAssertEqual(c2.green, c1.green, accuracy: 0.0001)
            XCTAssertEqual(c2.blue, c1.blue, accuracy: 0.0001)
        }
    }

    func testHexColorInvalidFallsBack() {
        XCTAssertNil(HexColor.parse("not-a-color"))
        XCTAssertNil(HexColor.parse("#12345"))
        XCTAssertEqual(HexColor.normalizedHex("not-a-color"), "#3B82F6")
        XCTAssertEqual(HexColor.normalizedHex("  ef4444 "), "#EF4444")
    }

    func testHexColorFormatRoundTrip() {
        XCTAssertEqual(HexColor.format(red: 1.0, green: 128.0 / 255.0, blue: 0.0), "#FF8000")
        XCTAssertEqual(HexColor.format(red: -0.2, green: 1.5, blue: 0.0), "#00FF00")
    }

    func testPreferredForegroundLuminance() {
        XCTAssertTrue(HexColor.preferredForegroundIsDark(forHex: "#FACC15"))
        XCTAssertTrue(HexColor.preferredForegroundIsDark(forHex: "#FFFFFF"))
        XCTAssertFalse(HexColor.preferredForegroundIsDark(forHex: "#1E3A8A"))
        XCTAssertFalse(HexColor.preferredForegroundIsDark(forHex: "#111827"))
    }

    func testPresetsContainExpectedCountsAndDefaults() {
        XCTAssertEqual(BadgePresets.defaultColorHex, "#3B82F6")
        XCTAssertEqual(BadgePresets.colors.count, 9)
        XCTAssertEqual(BadgePresets.symbols.count, 20)
    }
}
