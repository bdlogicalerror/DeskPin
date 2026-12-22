import AppKit
import DeskPinCore

@MainActor
final class BadgeWindowManager: NSObject, NSWindowDelegate {
    private let store: BadgeStore
    private let onEditRequested: (UUID) -> Void
    private let spaceManager = SpaceManager.shared
    private var panels: [UUID: BadgePanel] = [:]
    private var moveWorkItems: [UUID: DispatchWorkItem] = [:]
    private var lastActiveSpaceIDs: Set<UInt64> = []
    private nonisolated(unsafe) var spaceObserver: NSObjectProtocol?
    private var spacePulseWorkItem: DispatchWorkItem?
    private var isSyncing = false

    init(store: BadgeStore, onEditRequested: @escaping (UUID) -> Void) {
        self.store = store
        self.onEditRequested = onEditRequested
        super.init()

        self.lastActiveSpaceIDs = spaceManager.activeSpaceIDs()

        self.store.onChange = { [weak self] _ in
            self?.syncAll()
        }

        spaceObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.activeSpaceDidChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.scheduleActiveSpacePulse()
            }
        }
    }

    deinit {
        if let spaceObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(spaceObserver)
        }
    }

    func syncAll() {
        guard !isSyncing else { return }
        isSyncing = true
        defer { isSyncing = false }

        let badges = store.badges
        let activeIDs = Set(badges.filter(\.isVisible).map(\.id))

        for (id, panel) in panels where !activeIDs.contains(id) {
            moveWorkItems[id]?.cancel()
            moveWorkItems[id] = nil
            panel.delegate = nil
            panel.orderOut(nil)
            panel.close()
            panels[id] = nil
        }

        let visibleFrames = NSScreen.screens.map(\.visibleFrame)
        let defaultFrame = (NSScreen.main ?? NSScreen.screens.first)?.visibleFrame
            ?? CGRect(x: 0, y: 0, width: 1440, height: 900)

        var newPositions: [(UUID, BadgePosition)] = []
        var newSpaces: [(UUID, SpaceDescriptor)] = []
        var panelsToPulse: [BadgePanel] = []

        for (index, badge) in badges.enumerated() where badge.isVisible {
            let actions = makeActions(for: badge.id)
            if let existing = panels[badge.id] {
                existing.update(with: badge, actions: actions)
            } else {
                let panel = BadgePanel(badge: badge, actions: actions)
                panel.delegate = self

                let size = panel.currentFittingSize
                let origin: CGPoint
                if let saved = badge.position {
                    origin = BadgePlacement.clampedOrigin(
                        CGPoint(x: saved.x, y: saved.y),
                        badgeSize: size,
                        within: visibleFrames,
                        margin: 0
                    )
                } else {
                    origin = BadgePlacement.defaultOrigin(
                        badgeSize: size,
                        in: defaultFrame,
                        existingCount: index,
                        margin: max(20 - BadgePillView.haloPadding, 0),
                        verticalStep: 56
                    )
                    newPositions.append((badge.id, BadgePosition(x: Double(origin.x), y: Double(origin.y))))
                }

                panel.isSnapping = true
                panel.setFrameOrigin(origin)
                panel.isSnapping = false
                panels[badge.id] = panel
                panel.orderFrontRegardless()
                panel.invalidateShadow()

                var pulseNow = true
                if let targetSpace = spaceManager.resolveSpace(
                    uuid: badge.spaceUUID,
                    displayUUID: badge.displayUUID,
                    desktopNumber: badge.desktopNumber
                ) {
                    if !targetSpace.isCurrentOnDisplay {
                        spaceManager.moveWindow(panel, toSpaceID: targetSpace.id)
                        pulseNow = false
                    }
                    if badge.spaceUUID != targetSpace.uuid || badge.desktopNumber != targetSpace.desktopNumber {
                        newSpaces.append((badge.id, targetSpace))
                    }
                } else if badge.spaceUUID == nil {
                    let targetScreen = screenContaining(origin: origin, size: size) ?? NSScreen.main
                    if let current = spaceManager.currentSpace(for: targetScreen) {
                        newSpaces.append((badge.id, current))
                    }
                }

                if pulseNow {
                    panelsToPulse.append(panel)
                }
            }
        }

        for (id, position) in newPositions {
            store.setPosition(id: id, position: position)
        }
        for (id, space) in newSpaces {
            store.setSpace(
                id: id,
                spaceUUID: space.uuid,
                displayUUID: space.displayUUID,
                desktopNumber: space.desktopNumber
            )
        }

        if !panelsToPulse.isEmpty {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                for panel in panelsToPulse {
                    panel.triggerPulse()
                }
            }
        }
    }

    func placeOnCurrentSpace(id: UUID) {
        let targetSpace = spaceManager.currentSpace(for: NSScreen.main)
        if let existing = panels[id] {
            moveWorkItems[id]?.cancel()
            moveWorkItems[id] = nil
            existing.delegate = nil
            existing.orderOut(nil)
            existing.close()
            panels[id] = nil
        }

        if let targetSpace {
            store.setSpace(
                id: id,
                spaceUUID: targetSpace.uuid,
                displayUUID: targetSpace.displayUUID,
                desktopNumber: targetSpace.desktopNumber
            )
        }
        store.setVisibility(id: id, isVisible: true)
        syncAll()
    }

    func restoreAllOnCurrentSpace() {
        let targetSpace = spaceManager.currentSpace(for: NSScreen.main)
        for (id, panel) in panels {
            moveWorkItems[id]?.cancel()
            moveWorkItems[id] = nil
            panel.delegate = nil
            panel.orderOut(nil)
            panel.close()
            panels[id] = nil
        }
        if let targetSpace {
            for badge in store.badges {
                store.setSpace(
                    id: badge.id,
                    spaceUUID: targetSpace.uuid,
                    displayUUID: targetSpace.displayUUID,
                    desktopNumber: targetSpace.desktopNumber
                )
            }
        }
        store.setAllVisible()
        syncAll()
    }

    func windowDidMove(_ notification: Notification) {
        guard let panel = notification.object as? BadgePanel, !panel.isSnapping else {
            return
        }

        let id = panel.badgeID
        moveWorkItems[id]?.cancel()

        let work = DispatchWorkItem { [weak self, weak panel] in
            guard let self, let panel else { return }
            self.finalizePosition(for: panel)
        }
        moveWorkItems[id] = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25, execute: work)
    }

    private func scheduleActiveSpacePulse() {
        spacePulseWorkItem?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            let currentActive = self.spaceManager.activeSpaceIDs()
            let newlyActive = currentActive.subtracting(self.lastActiveSpaceIDs)
            self.lastActiveSpaceIDs = currentActive

            for panel in self.panels.values where panel.isVisible {
                if !newlyActive.isEmpty {
                    let windowSpaces = self.spaceManager.spaceIDs(for: panel)
                    if !windowSpaces.isDisjoint(with: newlyActive) {
                        panel.triggerPulse()
                    }
                } else if panel.isOnActiveSpace {
                    panel.triggerPulse()
                }
            }
        }
        spacePulseWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1, execute: work)
    }

    private func finalizePosition(for panel: BadgePanel) {
        let screens = NSScreen.screens
        let visibleFrames = screens.map(\.visibleFrame)
        let currentOrigin = panel.frame.origin
        let size = panel.frame.size

        var finalOrigin = BadgePlacement.clampedOrigin(
            currentOrigin,
            badgeSize: size,
            within: visibleFrames,
            margin: 0
        )

        let center = CGPoint(x: finalOrigin.x + size.width / 2, y: finalOrigin.y + size.height / 2)
        if let screenFrame = visibleFrames.first(where: { $0.contains(center) }) {
            finalOrigin = BadgePlacement.snappedOrigin(
                finalOrigin,
                badgeSize: size,
                in: screenFrame,
                threshold: 14,
                margin: max(12 - BadgePillView.haloPadding, 0)
            )
        }

        if abs(finalOrigin.x - currentOrigin.x) > 0.5 || abs(finalOrigin.y - currentOrigin.y) > 0.5 {
            panel.isSnapping = true
            panel.setFrameOrigin(finalOrigin)
            panel.isSnapping = false
        }

        store.setPosition(
            id: panel.badgeID,
            position: BadgePosition(x: Double(finalOrigin.x), y: Double(finalOrigin.y))
        )

        if let screen = screenContaining(origin: finalOrigin, size: size),
           let currentSpace = spaceManager.currentSpace(for: screen) {
            store.setSpace(
                id: panel.badgeID,
                spaceUUID: currentSpace.uuid,
                displayUUID: currentSpace.displayUUID,
                desktopNumber: currentSpace.desktopNumber
            )
        }
    }

    private func screenContaining(origin: CGPoint, size: CGSize) -> NSScreen? {
        let center = CGPoint(x: origin.x + size.width / 2, y: origin.y + size.height / 2)
        return NSScreen.screens.first(where: { $0.frame.contains(center) })
    }

    private func makeActions(for id: UUID) -> BadgePanelActions {
        BadgePanelActions(
            onEdit: { [weak self] in
                self?.onEditRequested(id)
            },
            onToggleClickThrough: { [weak self] in
                guard let self,
                      let badge = self.store.badges.first(where: { $0.id == id }) else { return }
                self.store.setClickThrough(id: id, isClickThrough: !badge.isClickThrough)
            },
            onHide: { [weak self] in
                self?.store.setVisibility(id: id, isVisible: false)
            },
            onDelete: { [weak self] in
                self?.store.delete(id: id)
            },
            onInteract: { [weak self] in
                self?.panels[id]?.triggerPulse()
            }
        )
    }
}
