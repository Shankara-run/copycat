import Cocoa
import SwiftUI

class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var popover: NSPopover!
    private var clipboardMonitor: ClipboardMonitor!
    private var databaseManager: DatabaseManager!
    private var popoverManager: PopoverManager!

    func applicationDidFinishLaunching(_ notification: Notification) {
        databaseManager = DatabaseManager()
        databaseManager.setup()

        clipboardMonitor = ClipboardMonitor(databaseManager: databaseManager)
        clipboardMonitor.start()

        popoverManager = PopoverManager()

        let contentView = ContentView(
            databaseManager: databaseManager,
            clipboardMonitor: clipboardMonitor,
            popoverManager: popoverManager
        )

        let hostingController = NSHostingController(rootView: contentView)

        popover = NSPopover()
        popover.contentSize = NSSize(width: 320, height: 480)
        popover.behavior = .transient
        popover.contentViewController = hostingController

        popoverManager.close = { [weak self] in
            self?.popover.performClose(nil)
        }

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.image = loadMenuBarIcon()
            button.action = #selector(togglePopover)
        }
    }

    private func loadMenuBarIcon() -> NSImage? {
        let name = "copycatlogo"
        let image: NSImage?
        if let bundled = Bundle.main.image(forResource: name) {
            image = bundled
        } else {
            let devPath = "Resources/\(name).png"
            image = FileManager.default.fileExists(atPath: devPath)
                ? NSImage(contentsOfFile: devPath)
                : nil
        }
        guard let img = image else {
            return NSImage(systemSymbolName: "doc.on.clipboard", accessibilityDescription: "Clipboard")
        }
        img.isTemplate = true
        img.size = NSSize(width: 18, height: 18)
        return img
    }

    @objc func togglePopover() {
        if popover.isShown {
            popover.performClose(nil)
        } else {
            guard let button = statusItem.button else { return }
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        }
    }
}
