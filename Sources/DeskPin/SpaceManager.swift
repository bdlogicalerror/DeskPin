import AppKit
import CoreGraphics
import Foundation

struct SpaceDescriptor: Equatable {
    let id: UInt64
    let uuid: String
    let displayUUID: String
    let desktopNumber: Int?
    let isCurrentOnDisplay: Bool
}

/// Dynamically wraps private SkyLight Space APIs with safe runtime lookup.
/// Falls back cleanly to standard AppKit Space behavior if unavailable on a future macOS release.
@MainActor
final class SpaceManager {
    static let shared = SpaceManager()

    private typealias MainConnFn = @convention(c) () -> Int32
    private typealias CopyDisplaySpacesFn = @convention(c) (Int32) -> CFArray?
    private typealias GetActiveSpaceFn = @convention(c) (Int32) -> UInt64
    private typealias MoveWindowsFn = @convention(c) (Int32, CFArray, UInt64) -> Void
    private typealias CopySpacesForWindowsFn = @convention(c) (Int32, Int32, CFArray) -> CFArray?

    private let mainConn: MainConnFn?
    private let copyDisplaySpaces: CopyDisplaySpacesFn?
    private let getActiveSpace: GetActiveSpaceFn?
    private let moveWindows: MoveWindowsFn?
    private let copySpacesForWindows: CopySpacesForWindowsFn?

    var isAvailable: Bool {
        mainConn != nil && copyDisplaySpaces != nil && moveWindows != nil
    }

    private init() {
        guard let handle = dlopen("/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight", RTLD_LAZY) else {
            mainConn = nil
            copyDisplaySpaces = nil
            getActiveSpace = nil
            moveWindows = nil
            copySpacesForWindows = nil
            return
        }

        mainConn = dlsym(handle, "SLSMainConnectionID").map { unsafeBitCast($0, to: MainConnFn.self) }
        copyDisplaySpaces = dlsym(handle, "SLSCopyManagedDisplaySpaces").map { unsafeBitCast($0, to: CopyDisplaySpacesFn.self) }
        getActiveSpace = dlsym(handle, "SLSGetActiveSpace").map { unsafeBitCast($0, to: GetActiveSpaceFn.self) }
        moveWindows = dlsym(handle, "SLSMoveWindowsToManagedSpace").map { unsafeBitCast($0, to: MoveWindowsFn.self) }
        copySpacesForWindows = dlsym(handle, "SLSCopySpacesForWindows").map { unsafeBitCast($0, to: CopySpacesForWindowsFn.self) }
    }

    func allSpaces() -> [SpaceDescriptor] {
        guard let mainConn, let copyDisplaySpaces else { return [] }
        let cid = mainConn()
        guard let rawDisplays = copyDisplaySpaces(cid) as? [[String: Any]] else { return [] }

        var result: [SpaceDescriptor] = []
        for display in rawDisplays {
            guard let displayUUID = display["Display Identifier"] as? String else { continue }
            let currentID = (display["Current Space"] as? [String: Any])?["ManagedSpaceID"] as? UInt64
            guard let spaces = display["Spaces"] as? [[String: Any]] else { continue }

            var normalCounter = 0
            for space in spaces {
                guard let id = space["ManagedSpaceID"] as? UInt64,
                      let uuid = space["uuid"] as? String else {
                    continue
                }
                let type = (space["type"] as? Int) ?? -1
                let desktopNumber: Int?
                if type == 0 {
                    normalCounter += 1
                    desktopNumber = normalCounter
                } else {
                    desktopNumber = nil
                }
                result.append(
                    SpaceDescriptor(
                        id: id,
                        uuid: uuid,
                        displayUUID: displayUUID,
                        desktopNumber: desktopNumber,
                        isCurrentOnDisplay: id == currentID
                    )
                )
            }
        }
        return result
    }

    func activeSpaceIDs() -> Set<UInt64> {
        Set(allSpaces().filter(\.isCurrentOnDisplay).map(\.id))
    }

    func currentSpace(for screen: NSScreen? = nil) -> SpaceDescriptor? {
        let spaces = allSpaces()
        guard !spaces.isEmpty else { return nil }

        if let targetScreen = screen ?? NSScreen.main,
           let targetDisplayUUID = displayUUID(for: targetScreen),
           let match = spaces.first(where: { $0.displayUUID == targetDisplayUUID && $0.isCurrentOnDisplay }) {
            return match
        }

        if let mainConn, let getActiveSpace {
            let activeID = getActiveSpace(mainConn())
            if let match = spaces.first(where: { $0.id == activeID }) {
                return match
            }
        }

        return spaces.first(where: \.isCurrentOnDisplay)
    }

    func resolveSpace(
        uuid: String?,
        displayUUID: String?,
        desktopNumber: Int?
    ) -> SpaceDescriptor? {
        let spaces = allSpaces()
        guard !spaces.isEmpty else { return nil }

        if let uuid, let exact = spaces.first(where: { $0.uuid == uuid }) {
            return exact
        }

        if let displayUUID,
           let desktopNumber,
           let fallback = spaces.first(where: { $0.displayUUID == displayUUID && $0.desktopNumber == desktopNumber }) {
            return fallback
        }

        if let desktopNumber,
           let fallback = spaces.first(where: { $0.desktopNumber == desktopNumber }) {
            return fallback
        }

        return nil
    }

    @discardableResult
    func moveWindow(_ window: NSWindow, toSpaceID spaceID: UInt64) -> Bool {
        guard let mainConn, let moveWindows, window.windowNumber > 0 else { return false }
        let cid = mainConn()
        let windows = [NSNumber(value: window.windowNumber)] as CFArray
        moveWindows(cid, windows, spaceID)
        return true
    }

    func spaceIDs(for window: NSWindow) -> Set<UInt64> {
        guard let mainConn, let copySpacesForWindows, window.windowNumber > 0 else { return [] }
        let cid = mainConn()
        let windows = [NSNumber(value: window.windowNumber)] as CFArray
        let ids = copySpacesForWindows(cid, 0x7, windows) as? [UInt64] ?? []
        return Set(ids)
    }

    private func displayUUID(for screen: NSScreen) -> String? {
        guard let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else {
            return nil
        }
        let displayID = CGDirectDisplayID(number.uint32Value)
        guard let cfUUID = CGDisplayCreateUUIDFromDisplayID(displayID)?.takeRetainedValue() else {
            return nil
        }
        return CFUUIDCreateString(nil, cfUUID) as String?
    }
}
