# DeskPin — Short Design

## Intent & Why
Make it effortless to tell macOS desktops (Spaces) apart at a glance by pinning small, always-on-top colored badges with a name and icon from the menu bar.

## Goals
- Menu bar-only macOS app (no Dock icon) written in native Swift/SwiftUI/AppKit.
- Create, edit, show/hide, lock (click-through), and delete badges with a name, SF Symbol icon, and color (curated swatches + custom color).
- Each badge floats above normal windows (`NSWindow.Level.floating`) and stays pinned only to the desktop (Space) active when it was created.
- Badges are **clickable and draggable** by default, snap gently near screen edges, and **remember their position** across app restarts.
- Per-badge click-through lock toggle so users can lock a badge once positioned.
- Save badges automatically as preferences; on relaunch, restore visible badges on the active desktop and allow placing any saved badge onto the current desktop in one click.
- Optional "Launch at Login" toggle.

## Non-Goals
- No private macOS SkyLight/CGS Space APIs to force badges back onto their original Spaces after restart/reboot.
- No third-party dependencies.
- No App Store sandboxing / distribution packaging beyond a local `.app` bundle.

## Anti-Goals
- Badges stealing keyboard focus while typing in another app.
- Badges vanishing when switching away from DeskPin (`hidesOnDeactivate` must stay `false`).
- Badges spawning permanently off-screen after unplugging an external monitor.

## Constraints
- macOS 14.0+ (developed/verified on macOS 26.5.1, Apple Swift 6.3.3, Xcode installed).
- Built with Swift Package Manager (`Package.swift`) with zero external dependencies, packaged into `build/DeskPin.app` with `LSUIElement = true`.

## Approaches Considered
1. **Menu bar app with public AppKit `NSPanel` APIs (chosen):** Uses borderless non-activating `NSPanel` windows without `.canJoinAllSpaces`/`.moveToActiveSpace`, pinning each badge naturally to the Space where it was created. Trade-off: relaunching can only restore badges to the active Space (or let the user place each preset with one click), but it stays completely resilient across macOS updates with zero private APIs.
2. **Private SkyLight/CGS Space APIs:** Could attempt to read Space IDs and re-assign badges on relaunch. Rejected because these APIs are undocumented, fragile across macOS versions (especially macOS 26+), and unnecessary for the core experience.
3. **Pure SwiftUI `MenuBarExtra` + `Window`:** Less code up front, but lacks clean control over `NSWindow.Level`, `collectionBehavior`, `ignoresMouseEvents`, non-activating focus behavior, and `TextField` focus quirks inside popovers. Rejected in favor of `NSStatusItem` + `NSPopover` + `NSPanel`.

## Decided Behavior
- Default interaction: **clickable and draggable**, remembering screen position.
- Optional per-badge **click-through (locked)** toggle; when locked, mouse events pass through the badge and it is managed from the menu bar.
- Right-click context menu on unlocked badges: Edit, Lock (Click-Through), Move Here (via menu bar), Hide, Delete.
- Persistence via `UserDefaults` JSON; `SMAppService.mainApp` for Launch at Login.

## Left to Builder
- Exact default color palette, curated SF Symbol list, spacing, corner radii, and edge-snap threshold (`14pt`).
- Debounce interval for persisting window position changes during drags.
- Internal module layout (`DeskPinCore` testable library + `DeskPinApp` UI + `DeskPin` executable).
