import AppKit
import DeskPinCore
import SwiftUI

struct BadgePanelActions {
    let onEdit: () -> Void
    let onToggleClickThrough: () -> Void
    let onHide: () -> Void
    let onDelete: () -> Void
    let onInteract: () -> Void
}

private final class BadgeHostingView<Content: View>: NSHostingView<Content> {
    var actions: BadgePanelActions?
    var isLocked: Bool = false

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
        true
    }

    override func rightMouseDown(with event: NSEvent) {
        guard !isLocked, actions != nil else {
            super.rightMouseDown(with: event)
            return
        }

        let menu = NSMenu()
        let editItem = NSMenuItem(title: "Edit Badge…", action: #selector(handleEdit), keyEquivalent: "")
        editItem.target = self
        menu.addItem(editItem)

        let lockItem = NSMenuItem(title: "Lock (Click-Through)", action: #selector(handleLock), keyEquivalent: "")
        lockItem.target = self
        menu.addItem(lockItem)

        let hideItem = NSMenuItem(title: "Hide Badge", action: #selector(handleHide), keyEquivalent: "")
        hideItem.target = self
        menu.addItem(hideItem)

        menu.addItem(.separator())

        let deleteItem = NSMenuItem(title: "Delete Badge", action: #selector(handleDelete), keyEquivalent: "")
        deleteItem.target = self
        menu.addItem(deleteItem)

        NSMenu.popUpContextMenu(menu, with: event, for: self)
    }

    override func mouseDown(with event: NSEvent) {
        if !isLocked {
            actions?.onInteract()
            if event.clickCount == 2 {
                actions?.onEdit()
                return
            }
        }
        super.mouseDown(with: event)
    }

    @objc private func handleEdit() { actions?.onEdit() }
    @objc private func handleLock() { actions?.onToggleClickThrough() }
    @objc private func handleHide() { actions?.onHide() }
    @objc private func handleDelete() { actions?.onDelete() }
}

final class BadgePanel: NSPanel {
    let badgeID: UUID
    private let pulseState = BadgePulseState()
    private let hostingView: BadgeHostingView<BadgePillView>
    var isSnapping: Bool = false

    init(badge: BadgeItem, actions: BadgePanelActions) {
        self.badgeID = badge.id
        let rootView = BadgePillView(
            name: badge.name,
            symbolName: badge.symbolName,
            colorHex: badge.colorHex,
            isClickThrough: badge.isClickThrough,
            includeHaloPadding: true,
            pulseState: pulseState
        )
        let hostingView = BadgeHostingView(rootView: rootView)
        hostingView.actions = actions
        hostingView.isLocked = badge.isClickThrough
        self.hostingView = hostingView

        let fittingSize = hostingView.fittingSize
        super.init(
            contentRect: NSRect(origin: .zero, size: fittingSize),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        isFloatingPanel = true
        level = .floating
        hidesOnDeactivate = false
        backgroundColor = .clear
        isOpaque = false
        hasShadow = true
        // Omit .canJoinAllSpaces and .moveToActiveSpace so macOS pins the panel to the active Space at creation.
        collectionBehavior = [.stationary, .ignoresCycle]
        isMovableByWindowBackground = !badge.isClickThrough
        ignoresMouseEvents = badge.isClickThrough
        contentView = hostingView
        setContentSize(fittingSize)
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    func triggerPulse() {
        pulseState.trigger()
    }

    func update(with badge: BadgeItem, actions: BadgePanelActions) {
        let oldSize = frame.size
        let oldTopLeft = NSPoint(x: frame.minX, y: frame.maxY)

        hostingView.actions = actions
        hostingView.isLocked = badge.isClickThrough
        hostingView.rootView = BadgePillView(
            name: badge.name,
            symbolName: badge.symbolName,
            colorHex: badge.colorHex,
            isClickThrough: badge.isClickThrough,
            includeHaloPadding: true,
            pulseState: pulseState
        )

        hostingView.layoutSubtreeIfNeeded()
        let newSize = hostingView.fittingSize
        isMovableByWindowBackground = !badge.isClickThrough
        ignoresMouseEvents = badge.isClickThrough

        if abs(oldSize.width - newSize.width) > 0.5 || abs(oldSize.height - newSize.height) > 0.5 {
            isSnapping = true
            let newOrigin = NSPoint(x: oldTopLeft.x, y: oldTopLeft.y - newSize.height)
            setFrame(NSRect(origin: newOrigin, size: newSize), display: true)
            isSnapping = false
        }
        invalidateShadow()
    }

    var currentFittingSize: CGSize {
        hostingView.layoutSubtreeIfNeeded()
        return hostingView.fittingSize
    }
}
