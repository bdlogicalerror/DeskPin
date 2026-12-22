import Foundation

@MainActor
public final class BadgeStore: ObservableObject {
    @Published public private(set) var badges: [BadgeItem] = []

    public var onChange: (([BadgeItem]) -> Void)?

    private let defaults: UserDefaults
    private let storageKey: String

    public init(
        defaults: UserDefaults = .standard,
        storageKey: String = "deskpin.badges.v1"
    ) {
        self.defaults = defaults
        self.storageKey = storageKey
        self.badges = Self.load(from: defaults, key: storageKey)
    }

    @discardableResult
    public func add(
        name: String,
        symbolName: String,
        colorHex: String,
        isClickThrough: Bool = false,
        spaceUUID: String? = nil,
        displayUUID: String? = nil,
        desktopNumber: Int? = nil
    ) -> BadgeItem? {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            return nil
        }

        let item = BadgeItem(
            name: trimmedName,
            symbolName: symbolName.isEmpty ? BadgePresets.defaultSymbolName : symbolName,
            colorHex: HexColor.normalizedHex(colorHex),
            position: nil,
            isVisible: true,
            isClickThrough: isClickThrough,
            spaceUUID: spaceUUID,
            displayUUID: displayUUID,
            desktopNumber: desktopNumber
        )
        badges.append(item)
        persistAndNotify()
        return item
    }

    @discardableResult
    public func update(
        id: UUID,
        name: String,
        symbolName: String,
        colorHex: String,
        isClickThrough: Bool
    ) -> Bool {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty,
              let index = badges.firstIndex(where: { $0.id == id }) else {
            return false
        }

        badges[index].name = trimmedName
        badges[index].symbolName = symbolName.isEmpty ? BadgePresets.defaultSymbolName : symbolName
        badges[index].colorHex = HexColor.normalizedHex(colorHex)
        badges[index].isClickThrough = isClickThrough
        persistAndNotify()
        return true
    }

    public func delete(id: UUID) {
        let originalCount = badges.count
        badges.removeAll { $0.id == id }
        guard badges.count != originalCount else { return }
        persistAndNotify()
    }

    public func setVisibility(id: UUID, isVisible: Bool) {
        guard let index = badges.firstIndex(where: { $0.id == id }),
              badges[index].isVisible != isVisible else {
            return
        }
        badges[index].isVisible = isVisible
        persistAndNotify()
    }

    public func setClickThrough(id: UUID, isClickThrough: Bool) {
        guard let index = badges.firstIndex(where: { $0.id == id }),
              badges[index].isClickThrough != isClickThrough else {
            return
        }
        badges[index].isClickThrough = isClickThrough
        persistAndNotify()
    }

    public func setPosition(id: UUID, position: BadgePosition) {
        guard let index = badges.firstIndex(where: { $0.id == id }),
              badges[index].position != position else {
            return
        }
        badges[index].position = position
        persistAndNotify()
    }

    public func setSpace(
        id: UUID,
        spaceUUID: String?,
        displayUUID: String?,
        desktopNumber: Int?
    ) {
        guard let index = badges.firstIndex(where: { $0.id == id }) else {
            return
        }
        if badges[index].spaceUUID == spaceUUID,
           badges[index].displayUUID == displayUUID,
           badges[index].desktopNumber == desktopNumber {
            return
        }
        badges[index].spaceUUID = spaceUUID
        badges[index].displayUUID = displayUUID
        badges[index].desktopNumber = desktopNumber
        persistAndNotify()
    }

    public func setAllVisible() {
        var changed = false
        for index in badges.indices where !badges[index].isVisible {
            badges[index].isVisible = true
            changed = true
        }
        if changed {
            persistAndNotify()
        }
    }

    private func persistAndNotify() {
        if let data = try? JSONEncoder().encode(badges) {
            defaults.set(data, forKey: storageKey)
        }
        onChange?(badges)
    }

    private static func load(from defaults: UserDefaults, key: String) -> [BadgeItem] {
        guard let data = defaults.data(forKey: key),
              let decoded = try? JSONDecoder().decode([BadgeItem].self, from: data) else {
            return []
        }
        return decoded
    }
}
