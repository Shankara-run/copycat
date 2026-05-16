import Cocoa
import Carbon

extension Notification.Name {
    static let newClipboardEntry = Notification.Name("newClipboardEntry")
}

final class ClipboardMonitor {
    private let databaseManager: DatabaseManager
    private var lastChangeCount: Int
    private var timer: Timer?
    private var isSelfCopy = false

    private let passwordManagerBundleIDs: Set<String> = [
        "com.agilebits.onepassword",
        "com.agilebits.onepassword7",
        "com.bitwarden.desktop",
        "com.lastpass.LastPass",
        "com.dashlane.dashlane",
        "com.keepass.keepass",
        "com.keepass.keepassx",
        "com.keepass.keepassxc",
        "com.apple.keychainaccess",
        "com.stickypassword.Sticky-Password",
        "com.stickypassword.stickypassword",
        "com.nordpass.NordPass",
        "com.protonmail.protonpass",
    ]

    init(databaseManager: DatabaseManager) {
        self.databaseManager = databaseManager
        self.lastChangeCount = NSPasteboard.general.changeCount
    }

    func start() {
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            self?.checkClipboard()
        }
    }

    func markSelfCopy() {
        isSelfCopy = true
    }

    private func shouldSkip() -> Bool {
        if IsSecureEventInputEnabled() {
            return true
        }
        if let bundleID = NSWorkspace.shared.frontmostApplication?.bundleIdentifier,
           passwordManagerBundleIDs.contains(bundleID) {
            return true
        }
        return false
    }

    private func checkClipboard() {
        let pasteboard = NSPasteboard.general

        guard pasteboard.changeCount != lastChangeCount else { return }
        lastChangeCount = pasteboard.changeCount

        if isSelfCopy {
            isSelfCopy = false
            return
        }

        if shouldSkip() {
            return
        }

        guard let item = pasteboard.pasteboardItems?.first else { return }

        let sourceApp = NSWorkspace.shared.frontmostApplication?.localizedName

        if let tiffData = item.data(forType: .tiff) {
            let image = NSImage(data: tiffData)
            if let pngData = image?.pngRepresentation() {
                databaseManager.saveImageData(pngData, sourceApp: sourceApp)
                NotificationCenter.default.post(name: .newClipboardEntry, object: nil)
                return
            }
        }

        if let pngData = item.data(forType: .png) {
            databaseManager.saveImageData(pngData, sourceApp: sourceApp)
            NotificationCenter.default.post(name: .newClipboardEntry, object: nil)
            return
        }

        let content: String?
        if let string = item.string(forType: .string) {
            content = string
        } else if let rtfData = item.data(forType: .rtf),
                  let attributed = try? NSAttributedString(data: rtfData, options: [:], documentAttributes: nil) {
            content = attributed.string
        } else if let rtfdData = item.data(forType: .rtfd),
                  let attributed = try? NSAttributedString(data: rtfdData, options: [:], documentAttributes: nil) {
            content = attributed.string
        } else {
            content = nil
        }

        guard let string = content, !string.isEmpty else { return }

        let type: String
        if let url = URL(string: string), url.scheme != nil, url.host != nil {
            type = "url"
        } else {
            type = "text"
        }

        databaseManager.saveEntry(content: string, type: type, sourceApp: sourceApp)
        NotificationCenter.default.post(name: .newClipboardEntry, object: nil)
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }
}

private extension NSImage {
    func pngRepresentation() -> Data? {
        guard let cgImage = cgImage(forProposedRect: nil, context: nil, hints: nil) else { return nil }
        let bitmap = NSBitmapImageRep(cgImage: cgImage)
        return bitmap.representation(using: .png, properties: [:])
    }
}
