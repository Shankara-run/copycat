import SwiftUI
import Combine

final class PopoverManager: ObservableObject {
    var close: (() -> Void)?
}

struct ContentView: View {
    let databaseManager: DatabaseManager
    let clipboardMonitor: ClipboardMonitor
    @ObservedObject var popoverManager: PopoverManager

    @State private var searchText = ""
    @State private var entries: [ClipboardEntry] = []

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
                    .imageScale(.small)
                TextField("Search clipboard", text: $searchText)
                    .textFieldStyle(.plain)
            }
            .padding(8)
            .background(Color(.controlBackgroundColor))
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(Color.secondary.opacity(0.2), lineWidth: 1)
            )
            .padding(8)

            Divider()

            if entries.isEmpty {
                Spacer()
                VStack(spacing: 10) {
                    Image(systemName: "doc.on.clipboard")
                        .font(.title)
                        .foregroundColor(.secondary)
                    Text(searchText.isEmpty ? "No clipboard history" : "No results found")
                        .foregroundColor(.secondary)
                }
                Spacer()
            } else {
                List(entries) { entry in
                    Button(action: {
                        copyEntry(entry)
                    }) {
                        EntryRow(entry: entry)
                    }
                    .buttonStyle(.plain)
                }
                .listStyle(.plain)
            }

            Divider()

            HStack {
                Spacer()
                Button("Quit") {
                    NSApplication.shared.terminate(nil)
                }
                .buttonStyle(.plain)
                .foregroundColor(.secondary)
                .font(.caption)
                .padding(.trailing, 12)
                .padding(.vertical, 6)
            }
        }
        .frame(width: 320, height: 480)
        .onAppear(perform: reloadEntries)
        .onChange(of: searchText) { _ in
            reloadEntries()
        }
        .onReceive(NotificationCenter.default.publisher(for: .newClipboardEntry)) { _ in
            reloadEntries()
        }
    }

    private func reloadEntries() {
        entries = databaseManager.fetchEntries(search: searchText.isEmpty ? nil : searchText)
    }

    private func copyEntry(_ entry: ClipboardEntry) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()

        if entry.type == "image", let path = entry.imagePath {
            if let image = NSImage(contentsOfFile: path) {
                pasteboard.writeObjects([image])
            }
        } else {
            pasteboard.setString(entry.content, forType: .string)
        }

        clipboardMonitor.markSelfCopy()

        if let destApp = NSWorkspace.shared.frontmostApplication?.localizedName {
            databaseManager.updateDestApp(for: entry, destApp: destApp)
        }

        popoverManager.close?()
    }
}

struct EntryRow: View {
    let entry: ClipboardEntry

    var body: some View {
        HStack(spacing: 10) {
            if entry.type == "image" {
                if let path = entry.imagePath, let nsImage = NSImage(contentsOfFile: path) {
                    Image(nsImage: nsImage)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: 40, height: 40)
                        .clipped()
                        .cornerRadius(4)
                } else {
                    Image(systemName: "photo")
                        .frame(width: 40, height: 40)
                        .foregroundColor(.secondary)
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                if entry.type == "image" {
                    Text("Image")
                        .font(.body)
                        .foregroundColor(.primary)
                } else {
                    Text(entry.content)
                        .lineLimit(2)
                        .font(.body)
                        .foregroundColor(.primary)
                        .multilineTextAlignment(.leading)
                }

                Text(relativeTimestamp(from: entry.timestamp))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 6)
        .padding(.horizontal, 4)
    }

    private func relativeTimestamp(from date: Date) -> String {
        let now = Date()
        let diff = now.timeIntervalSince(date)

        switch diff {
        case ..<60:
            return "Just now"
        case ..<3600:
            return "\(Int(diff / 60)) min ago"
        case ..<86400:
            let hours = Int(diff / 3600)
            return "\(hours) hour\(hours == 1 ? "" : "s") ago"
        case ..<172800:
            return "Yesterday"
        default:
            let days = Int(diff / 86400)
            if days <= 5 {
                return "\(days) days ago"
            }
            let formatter = DateFormatter()
            formatter.dateStyle = .medium
            formatter.timeStyle = .none
            return formatter.string(from: date)
        }
    }
}
