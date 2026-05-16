import Foundation
import GRDB

final class DatabaseManager {
    private var dbWriter: DatabaseWriter?
    private let dbURL: URL
    private let imagesDir: URL

    init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let appDir = appSupport.appendingPathComponent("ClipStack")
        try? FileManager.default.createDirectory(at: appDir, withIntermediateDirectories: true)
        try? FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: appDir.path)
        dbURL = appDir.appendingPathComponent("history.db")
        imagesDir = appDir.appendingPathComponent("images")
        try? FileManager.default.createDirectory(at: imagesDir, withIntermediateDirectories: true)
        try? FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: imagesDir.path)
    }

    func setup() {
        guard let dbQueue = try? DatabaseQueue(path: dbURL.path) else { return }
        dbWriter = dbQueue

        try? dbQueue.write { db in
            try db.create(table: "clipboard_entries", ifNotExists: true) { t in
                t.autoIncrementedPrimaryKey("id")
                t.column("content", .text).notNull()
                t.column("type", .text).notNull().defaults(to: "text")
                t.column("timestamp", .datetime).notNull()
                t.column("source_app", .text)
                t.column("dest_app", .text)
            }

            let version = try? Int.fetchOne(db, sql: "PRAGMA user_version") ?? 0
            if version ?? 0 < 1 {
                try db.execute(sql: "ALTER TABLE clipboard_entries ADD COLUMN image_path TEXT")
                try db.execute(sql: "PRAGMA user_version = 1")
            }
        }

        lockDatabaseFile()
        deleteEntriesOlderThan30Days()
    }

    private func lockDatabaseFile() {
        try? FileManager.default.setAttributes(
            [.posixPermissions: 0o600], ofItemAtPath: dbURL.path)
    }

    func saveEntry(content: String, type: String, sourceApp: String?, imagePath: String? = nil) {
        guard let dbWriter = dbWriter else { return }
        let entry = ClipboardEntry(
            content: content,
            type: type,
            timestamp: Date(),
            sourceApp: sourceApp,
            imagePath: imagePath
        )
        try? dbWriter.write { db in
            try entry.insert(db)
        }
    }

    func saveImageData(_ data: Data, sourceApp: String?) {
        let filename = "\(UUID().uuidString).png"
        let fileURL = imagesDir.appendingPathComponent(filename)
        guard let _ = try? data.write(to: fileURL) else { return }
        saveEntry(content: "Image", type: "image", sourceApp: sourceApp, imagePath: fileURL.path)
    }

    func fetchEntries(search: String? = nil) -> [ClipboardEntry] {
        guard let dbWriter = dbWriter else { return [] }
        let cutoff = Calendar.current.date(byAdding: .day, value: -5, to: Date())!

        return (try? dbWriter.read { db in
            var request = ClipboardEntry
                .filter(Column("timestamp") >= cutoff)
                .order(Column("timestamp").desc)
                .limit(100)

            if let search = search, !search.isEmpty {
                request = request.filter(Column("content").like("%\(search)%"))
            }

            return try request.fetchAll(db)
        }) ?? []
    }

    func updateDestApp(for entry: ClipboardEntry, destApp: String) {
        guard let dbWriter = dbWriter, let id = entry.id else { return }
        try? dbWriter.write { db in
            try db.execute(
                sql: "UPDATE clipboard_entries SET dest_app = ? WHERE id = ?",
                arguments: [destApp, id]
            )
        }
    }

    private func deleteEntriesOlderThan30Days() {
        guard let dbWriter = dbWriter else { return }
        let cutoff = Calendar.current.date(byAdding: .day, value: -30, to: Date())!
        let _ = try? dbWriter.write { db in
            let old = try ClipboardEntry
                .filter(Column("timestamp") < cutoff)
                .fetchAll(db)
            for entry in old {
                if let path = entry.imagePath {
                    try? FileManager.default.removeItem(atPath: path)
                }
            }
            try ClipboardEntry
                .filter(Column("timestamp") < cutoff)
                .deleteAll(db)
        }
    }
}
