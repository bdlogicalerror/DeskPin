import Foundation

public struct BadgePosition: Codable, Equatable, Sendable {
    public var x: Double
    public var y: Double

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }
}

public struct BadgeItem: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var name: String
    public var symbolName: String
    public var colorHex: String
    public var position: BadgePosition?
    public var isVisible: Bool
    public var isClickThrough: Bool
    public var spaceUUID: String?
    public var displayUUID: String?
    public var desktopNumber: Int?

    public init(
        id: UUID = UUID(),
        name: String,
        symbolName: String,
        colorHex: String,
        position: BadgePosition? = nil,
        isVisible: Bool = true,
        isClickThrough: Bool = false,
        spaceUUID: String? = nil,
        displayUUID: String? = nil,
        desktopNumber: Int? = nil
    ) {
        self.id = id
        self.name = name
        self.symbolName = symbolName
        self.colorHex = colorHex
        self.position = position
        self.isVisible = isVisible
        self.isClickThrough = isClickThrough
        self.spaceUUID = spaceUUID
        self.displayUUID = displayUUID
        self.desktopNumber = desktopNumber
    }
}

public enum BadgePresets {
    public static let defaultColorHex = "#3B82F6"
    public static let defaultSymbolName = "tag.fill"

    public static let colors: [(name: String, hex: String)] = [
        ("Blue", "#3B82F6"),
        ("Indigo", "#6366F1"),
        ("Purple", "#A855F7"),
        ("Pink", "#EC4899"),
        ("Red", "#EF4444"),
        ("Orange", "#F97316"),
        ("Amber", "#EAB308"),
        ("Green", "#22C55E"),
        ("Teal", "#14B8A6")
    ]

    public static let symbols: [String] = [
        "briefcase.fill",
        "laptopcomputer",
        "terminal.fill",
        "hammer.fill",
        "paintbrush.fill",
        "doc.text.fill",
        "book.fill",
        "globe",
        "bubble.left.and.bubble.right.fill",
        "envelope.fill",
        "chart.bar.fill",
        "banknote.fill",
        "music.note",
        "film.fill",
        "gamecontroller.fill",
        "house.fill",
        "star.fill",
        "bolt.fill",
        "flame.fill",
        "tag.fill"
    ]
}
