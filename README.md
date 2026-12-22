# DeskPin

A lightweight native macOS menu bar Swift app that creates always-on-top, clickable, draggable badges for multiple desktops (Spaces).

Create a badge with a name, SF Symbol icon, and custom color directly from the menu bar. Each badge stays pinned to the desktop where it was created so you can identify your Spaces at a glance.

## Features

- **Menu bar only** — runs as a background agent (`LSUIElement`) with no Dock icon.
- **Custom badges** — set a name, pick from 20 SF Symbols, and choose from 9 preset swatches or any custom color.
- **Readable automatically** — icon and text contrast adjust dynamically for light and dark badge colors.
- **Always on top per desktop** — floating, non-activating `NSPanel` badges stay pinned to the Space active when created and never steal keyboard focus.
- **Clickable & draggable** — drag badges anywhere, snap gently near screen edges, and remember positions across restarts (with automatic clamping if a monitor is unplugged).
- **Quick actions** — right-click any unlocked badge (or double-click to edit) to edit, lock (click-through), hide, or delete it.
- **Click-through lock** — lock individual badges once placed so mouse clicks pass right through.
- **Launch at login** — optional toggle using `SMAppService`.
- **Zero dependencies** — pure Swift, SwiftUI, and AppKit using public macOS APIs only.

## Requirements

- macOS 14.0 or later
- Swift 6.0+ / Xcode command line tools

## Build & Run

```bash
# Run unit tests
swift test

# Build release DeskPin.app bundle
./scripts/build-app.sh

# Launch the app
open build/DeskPin.app
```

To keep DeskPin permanently, drag `build/DeskPin.app` into `/Applications`.

## Note on macOS Spaces

DeskPin dynamically uses macOS's `SkyLight` Space APIs (`dlopen`/`dlsym`) to record each badge's Space UUID and display, automatically placing badges back onto their original desktops after restarts or reboots—and shows which desktop each badge is pinned to (`Desktop 1`, `Desktop 2`, etc.) in the menu bar popover. Because those symbols are undocumented, DeskPin loads them defensively at runtime and falls back cleanly to standard AppKit Space behavior if a future macOS release removes them. You can also move any badge onto the active desktop anytime with one click (`↓`).
