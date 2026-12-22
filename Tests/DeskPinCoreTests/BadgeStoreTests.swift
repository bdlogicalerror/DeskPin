import XCTest
@testable import DeskPinCore

@MainActor
final class BadgeStoreTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private let storageKey = "deskpin.test.badges"

    override func setUp() async throws {
        try await super.setUp()
        suiteName = "com.deskpin.tests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        suiteName = nil
        try await super.tearDown()
    }

    func testAddAndPersistAcrossReload() {
        let store = BadgeStore(defaults: defaults, storageKey: storageKey)
        let added = store.add(
            name: "  Work  ",
            symbolName: "briefcase.fill",
            colorHex: "#6366f1",
            isClickThrough: false
        )

        XCTAssertNotNil(added)
        XCTAssertEqual(added?.name, "Work")
        XCTAssertEqual(added?.colorHex, "#6366F1")

        let reloaded = BadgeStore(defaults: defaults, storageKey: storageKey)
        XCTAssertEqual(reloaded.badges.count, 1)
        XCTAssertEqual(reloaded.badges.first, added)
    }

    func testAddRejectsEmptyOrWhitespaceName() {
        let store = BadgeStore(defaults: defaults, storageKey: storageKey)
        XCTAssertNil(store.add(name: "   \n\t ", symbolName: "star.fill", colorHex: "#3B82F6"))
        XCTAssertTrue(store.badges.isEmpty)
    }

    func testUpdateTrimsAndNormalizesHex() {
        let store = BadgeStore(defaults: defaults, storageKey: storageKey)
        guard let badge = store.add(name: "Old", symbolName: "star.fill", colorHex: "#22C55E") else {
            return XCTFail("Expected badge to be created")
        }

        XCTAssertFalse(store.update(id: badge.id, name: "   ", symbolName: "star.fill", colorHex: "#22C55E", isClickThrough: false))
        XCTAssertFalse(store.update(id: UUID(), name: "Ghost", symbolName: "star.fill", colorHex: "#22C55E", isClickThrough: false))

        let updated = store.update(
            id: badge.id,
            name: "  Design  ",
            symbolName: "paintbrush.fill",
            colorHex: "badhex",
            isClickThrough: true
        )
        XCTAssertTrue(updated)
        XCTAssertEqual(store.badges.first?.name, "Design")
        XCTAssertEqual(store.badges.first?.symbolName, "paintbrush.fill")
        XCTAssertEqual(store.badges.first?.colorHex, "#3B82F6")
        XCTAssertEqual(store.badges.first?.isClickThrough, true)
    }

    func testDeleteAndToggleStates() {
        let store = BadgeStore(defaults: defaults, storageKey: storageKey)
        guard let badge = store.add(name: "Dev", symbolName: "terminal.fill", colorHex: "#3B82F6") else {
            return XCTFail("Expected badge to be created")
        }

        var changeCount = 0
        store.onChange = { _ in changeCount += 1 }

        store.setPosition(id: badge.id, position: BadgePosition(x: 42, y: 88))
        XCTAssertEqual(store.badges.first?.position, BadgePosition(x: 42, y: 88))

        store.setSpace(
            id: badge.id,
            spaceUUID: "SPACE-UUID-2",
            displayUUID: "DISPLAY-UUID-1",
            desktopNumber: 2
        )
        XCTAssertEqual(store.badges.first?.spaceUUID, "SPACE-UUID-2")
        XCTAssertEqual(store.badges.first?.displayUUID, "DISPLAY-UUID-1")
        XCTAssertEqual(store.badges.first?.desktopNumber, 2)

        store.setVisibility(id: badge.id, isVisible: false)
        XCTAssertEqual(store.badges.first?.isVisible, false)

        store.setAllVisible()
        XCTAssertEqual(store.badges.first?.isVisible, true)

        store.setClickThrough(id: badge.id, isClickThrough: true)
        XCTAssertEqual(store.badges.first?.isClickThrough, true)

        store.delete(id: badge.id)
        XCTAssertTrue(store.badges.isEmpty)
        XCTAssertEqual(changeCount, 6)
    }

    func testCorruptedJSONRecoversGracefully() {
        defaults.set(Data("not valid json".utf8), forKey: storageKey)
        let store = BadgeStore(defaults: defaults, storageKey: storageKey)
        XCTAssertTrue(store.badges.isEmpty)
    }
}
