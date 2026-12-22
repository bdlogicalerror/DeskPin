import AppKit
import DeskPinCore
import SwiftUI

enum PopoverRoute: Equatable {
    case list
    case create
    case edit(UUID)
}

@MainActor
final class PopoverRouter: ObservableObject {
    @Published var route: PopoverRoute = .list
}

struct MenuBarView: View {
    @ObservedObject var store: BadgeStore
    @ObservedObject var launchAtLogin: LaunchAtLoginController
    @ObservedObject var router: PopoverRouter

    let onPlaceHere: (UUID) -> Void
    let onRestoreAllHere: () -> Void
    let onQuit: () -> Void

    var body: some View {
        Group {
            switch router.route {
            case .list:
                listView
            case .create:
                BadgeEditorView(
                    initialBadge: nil,
                    onCancel: { router.route = .list },
                    onSave: { name, symbolName, colorHex, isClickThrough in
                        let currentSpace = SpaceManager.shared.currentSpace(for: NSScreen.main)
                        store.add(
                            name: name,
                            symbolName: symbolName,
                            colorHex: colorHex,
                            isClickThrough: isClickThrough,
                            spaceUUID: currentSpace?.uuid,
                            displayUUID: currentSpace?.displayUUID,
                            desktopNumber: currentSpace?.desktopNumber
                        )
                        router.route = .list
                    }
                )
            case .edit(let id):
                if let badge = store.badges.first(where: { $0.id == id }) {
                    BadgeEditorView(
                        initialBadge: badge,
                        onCancel: { router.route = .list },
                        onSave: { name, symbolName, colorHex, isClickThrough in
                            store.update(
                                id: id,
                                name: name,
                                symbolName: symbolName,
                                colorHex: colorHex,
                                isClickThrough: isClickThrough
                            )
                            router.route = .list
                        }
                    )
                } else {
                    listView
                        .onAppear { router.route = .list }
                }
            }
        }
        .frame(width: 320)
    }

    private var listView: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 1) {
                    Text("DeskPin")
                        .font(.headline)
                    Text(badgeCountLabel)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    router.route = .create
                } label: {
                    Label("New", systemImage: "plus")
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
            }
            .padding(12)

            Divider()

            if store.badges.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "tag.fill")
                        .font(.system(size: 24))
                        .foregroundStyle(.secondary)
                    Text("No desktop badges yet")
                        .font(.subheadline.weight(.medium))
                    Text("Create a badge on each desktop to tell your Spaces apart at a glance.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 26)
                .padding(.horizontal, 18)
            } else {
                ScrollView {
                    LazyVStack(spacing: 6) {
                        ForEach(store.badges) { badge in
                            badgeRow(badge)
                        }
                    }
                    .padding(10)
                }
                .frame(maxHeight: 280)
            }

            Divider()

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Toggle("Launch at login", isOn: Binding(
                        get: { launchAtLogin.isEnabled },
                        set: { launchAtLogin.setEnabled($0) }
                    ))
                    .font(.caption)
                    .toggleStyle(.switch)
                    .controlSize(.mini)

                    Spacer()

                    if !store.badges.isEmpty {
                        Button("Restore All Here") {
                            onRestoreAllHere()
                        }
                        .font(.caption)
                        .buttonStyle(.link)
                    }
                }

                if let error = launchAtLogin.lastError {
                    Text(error)
                        .font(.caption2)
                        .foregroundStyle(.orange)
                }

                HStack {
                    Spacer()
                    Button("Quit DeskPin", action: onQuit)
                        .font(.caption)
                        .buttonStyle(.borderless)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
        }
    }

    private var badgeCountLabel: String {
        let total = store.badges.count
        if total == 0 {
            return "Ready to pin desktops"
        }
        let visible = store.badges.filter(\.isVisible).count
        return "\(visible) of \(total) visible"
    }

    private func badgeRow(_ badge: BadgeItem) -> some View {
        let fgIsDark = HexColor.preferredForegroundIsDark(forHex: badge.colorHex)
        return HStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(HexColor.color(hex: badge.colorHex))
                    .frame(width: 28, height: 28)
                Image(systemName: badge.symbolName)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(fgIsDark ? Color.black.opacity(0.85) : Color.white)
            }

            VStack(alignment: .leading, spacing: 1) {
                Text(badge.name)
                    .font(.subheadline.weight(.medium))
                    .lineLimit(1)
                if badge.desktopNumber != nil || !badge.isVisible || badge.isClickThrough {
                    HStack(spacing: 6) {
                        if let desktopNumber = badge.desktopNumber {
                            Text("Desktop \(desktopNumber)")
                        }
                        if !badge.isVisible {
                            Text("Hidden")
                        }
                        if badge.isClickThrough {
                            Text("Locked")
                        }
                    }
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                }
            }

            Spacer(minLength: 4)

            HStack(spacing: 4) {
                Button {
                    onPlaceHere(badge.id)
                } label: {
                    Image(systemName: "arrow.down.to.line")
                }
                .help("Place on this desktop")

                Button {
                    store.setVisibility(id: badge.id, isVisible: !badge.isVisible)
                } label: {
                    Image(systemName: badge.isVisible ? "eye" : "eye.slash")
                }
                .help(badge.isVisible ? "Hide badge" : "Show badge")

                Button {
                    store.setClickThrough(id: badge.id, isClickThrough: !badge.isClickThrough)
                } label: {
                    Image(systemName: badge.isClickThrough ? "lock.fill" : "lock.open")
                }
                .help(badge.isClickThrough ? "Unlock (make clickable)" : "Lock (click-through)")

                Button {
                    router.route = .edit(badge.id)
                } label: {
                    Image(systemName: "pencil")
                }
                .help("Edit badge")

                Button {
                    store.delete(id: badge.id)
                } label: {
                    Image(systemName: "trash")
                        .foregroundStyle(.red.opacity(0.85))
                }
                .help("Delete badge")
            }
            .buttonStyle(.borderless)
            .font(.system(size: 12))
            .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.primary.opacity(0.04))
        )
    }
}
