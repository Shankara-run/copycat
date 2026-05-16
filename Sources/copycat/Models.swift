import Foundation
import GRDB

struct ClipboardEntry: Identifiable, Codable, FetchableRecord, PersistableRecord {
    var id: Int64?
    var content: String
    var type: String
    var timestamp: Date
    var sourceApp: String?
    var destApp: String?
    var imagePath: String?

    static let databaseTableName = "clipboard_entries"
}
