# Copycat

A lightweight macOS menubar clipboard manager. Monitors the system clipboard automatically and saves text, URLs, rich text, and image history to a local SQLite database. No dock icon, no main window — just a menubar icon.

## Features

- **Clipboard history** — automatically saves everything you copy (text, URLs, rich text, images)
- **Search** — real-time search to filter through history
- **Image support** — saves copied images as PNG thumbnails
- **Security** — skips capturing clipboard content when a password field is active or the source is a known password manager
- **Auto-launch** — can be installed to start automatically at login
- **Privacy** — clipboard history is stored locally with owner-only file permissions
- **Lightweight** — uses SQLite via GRDB for efficient storage, auto-deletes entries older than 30 days

## Requirements

- macOS 13 Ventura or later
- Xcode 15+ or Command Line Tools for macOS
- Swift 5.9+

## Installation

### 1. Clone the repository

```bash
git clone https://github.com/Shankara-run/copycat.git
cd copycat
```

### 2. Build

```bash
swift build -c release
```

### 3. Run

**Quick test (terminal stays attached):**
```bash
swift run
```

**Full .app bundle (recommended):**
```bash
./build-app.sh
open Copycat.app
```

The menubar icon (your logo) will appear in the top-right of the screen. Click it to open the clipboard history popover.

### 4. Install for auto-launch (optional)

```bash
./install.sh
```

This builds the release bundle, copies it to `/Applications/Copycat.app`, installs a LaunchAgent, and sets it to start automatically at login.

## Usage

1. Click the menubar icon to open the popover
2. Search your clipboard history using the search bar
3. Click any entry to copy it back to the clipboard
4. Click **Quit** at the bottom of the popover to exit

## Project Structure

```
copycat/
├── Sources/copycat/
│   ├── main.swift              # App entry point
│   ├── AppDelegate.swift       # NSStatusItem + NSPopover setup
│   ├── ClipboardMonitor.swift  # Clipboard polling (0.5s), password detection
│   ├── DatabaseManager.swift   # GRDB SQLite storage, permission hardening
│   ├── Models.swift            # ClipboardEntry data model
│   └── ContentView.swift       # SwiftUI popover UI with search and quit
├── Resources/
│   ├── Info.plist              # LSUIElement, bundle config
│   ├── copycatlogo.png         # Menubar icon source
│   └── copycatlogo.icns        # App icon (Finder)
├── Package.swift               # SPM with GRDB dependency
├── build-app.sh                # .app bundle builder
└── install.sh                  # Auto-launch installer
```

## Technical Details

- **Polling interval:** 0.5 seconds (checks `NSPasteboard.changeCount`)
- **History window:** Stores entries from the last 5 days in the popover, auto-deletes after 30 days
- **Database location:** `~/Library/Application Support/ClipStack/history.db`
- **Image storage:** `~/Library/Application Support/ClipStack/images/`
- **Database permissions:** Owner-only (`600`), directory permissions: owner-only (`700`)
- **Password detection:** Uses `IsSecureEventInputEnabled()` and blocks known password manager bundle IDs

## Building from Source

```bash
swift build -c release
./build-app.sh
open Copycat.app
```

## License

MIT
