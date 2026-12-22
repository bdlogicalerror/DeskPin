import AppKit
import DeskPinCore
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private let popover = NSPopover()
    private let store = BadgeStore()
    private let launchAtLogin = LaunchAtLoginController()
    private let router = PopoverRouter()
    private var windowManager: BadgeWindowManager!

    func applicationDidFinishLaunching(_ notification: Notification) {
        windowManager = BadgeWindowManager(store: store) { [weak self] id in
            self?.openEditor(for: id)
        }

        setupStatusItem()
        setupPopover()

        DispatchQueue.main.async { [weak self] in
            self?.windowManager.syncAll()
        }
    }

    private func setupStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = item.button {
            let image = NSImage(systemSymbolName: "tag.fill", accessibilityDescription: "DeskPin")
            image?.isTemplate = true
            button.image = image
            button.action = #selector(togglePopover(_:))
            button.target = self
            button.toolTip = "DeskPin — Desktop Badges"
        }
        self.statusItem = item
    }

    private func setupPopover() {
        popover.behavior = .transient
        popover.animates = true
        let rootView = MenuBarView(
            store: store,
            launchAtLogin: launchAtLogin,
            router: router,
            onPlaceHere: { [weak self] id in
                self?.windowManager.placeOnCurrentSpace(id: id)
            },
            onRestoreAllHere: { [weak self] in
                self?.windowManager.restoreAllOnCurrentSpace()
            },
            onQuit: {
                NSApplication.shared.terminate(nil)
            }
        )
        let hostingController = NSHostingController(rootView: rootView)
        popover.contentViewController = hostingController
    }

    @objc private func togglePopover(_ sender: Any?) {
        if popover.isShown {
            popover.performClose(sender)
        } else {
            router.route = .list
            showPopover()
        }
    }

    private func openEditor(for badgeID: UUID) {
        router.route = .edit(badgeID)
        showPopover()
    }

    private func showPopover() {
        guard let button = statusItem?.button else { return }
        launchAtLogin.refresh()
        NSApplication.shared.activate(ignoringOtherApps: true)
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()
    }
}
