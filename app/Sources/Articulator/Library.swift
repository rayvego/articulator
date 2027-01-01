import Combine
import Foundation
import GRDB

let inlineItalics = try! NSRegularExpression(
    pattern: #"(?<![\p{L}\p{N}_])_([^\s_](?:[^\r\n_]*[^\s_])?)_(?![\p{L}\p{N}_])"#)

private func displayTitle(_ title: String) -> String {
    inlineItalics.stringByReplacingMatches(in: title, range: NSRange(location: 0, length: title.utf16.count),
                                         withTemplate: "$1")
}

struct NoteSummary: Identifiable, FetchableRecord, Decodable, Sendable {
    let id: Int64
    var title: String
    var folder: String?
}

struct Draft: Sendable {
    let id: Int64
    let body: String
    var title: String {
        let start = body.drop(while: \.isWhitespace)
        guard !start.isEmpty else { return "New Note" }
        return displayTitle(String(start.prefix(80).prefix { !$0.isNewline }).trimmingCharacters(in: .whitespaces))
    }

    func write(_ db: Database) throws {
        try db.execute(sql: """
            UPDATE note SET body = :body, title = :title,
                updated_at = CASE WHEN body IS NOT :body THEN strftime('%Y-%m-%dT%H:%M:%fZ', 'now')
                                  ELSE updated_at END
            WHERE id = :id AND trashed = 0
            """, arguments: ["body": body, "title": title, "id": id])
        guard db.changesCount == 1 else { throw CocoaError(.fileNoSuchFile) }
    }
}

@MainActor
final class Library: ObservableObject {
    let database: DatabaseQueue
    @Published private(set) var notes: [NoteSummary]
    @Published private(set) var trash: [NoteSummary]
    @Published private(set) var folders: [String]
    @Published private(set) var selected: Int64

    var current: NoteSummary { notes.first { $0.id == selected }! }
    let preferences: UserDefaults

    static func launch() throws -> Library {
        let env = ProcessInfo.processInfo.environment
        let verifying = CommandLine.arguments.contains("--verify")
        let testID = env["ARTICULATOR_TEST_LIBRARY"].flatMap(UUID.init(uuidString:))
        let directory: URL
        let preferences: UserDefaults
        if verifying || testID != nil {
            let name = "Articulator-" + (testID ?? UUID()).uuidString
            directory = URL.temporaryDirectory.appending(path: name)
            preferences = UserDefaults(suiteName: name)!
        } else {
            directory = URL.applicationSupportDirectory.appending(path: "Articulator")
            preferences = .standard
        }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let queue = try DatabaseQueue(path: directory.appending(path: "Notes.sqlite").path)
        return try Library(database: queue, preferences: preferences)
    }

    static func migrations(newLibrary: Bool) -> DatabaseMigrator {
        var migrations = DatabaseMigrator()
        migrations.registerMigration("notes") { db in
            try db.execute(sql: """
                CREATE TABLE folder(name TEXT PRIMARY KEY COLLATE NOCASE NOT NULL);
                CREATE TABLE note(
                    id INTEGER PRIMARY KEY, title TEXT NOT NULL DEFAULT 'New Note',
                    body TEXT NOT NULL DEFAULT '', folder TEXT REFERENCES folder(name)
                );
                INSERT INTO note DEFAULT VALUES;
                CREATE TABLE session(id INTEGER PRIMARY KEY CHECK(id = 1), selected INTEGER NOT NULL REFERENCES note(id));
                INSERT INTO session VALUES (1, last_insert_rowid());
                """)
        }
        migrations.registerMigration("trash") { db in
            try db.execute(sql: "ALTER TABLE note ADD COLUMN trashed INTEGER NOT NULL DEFAULT 0")
        }
        migrations.registerMigration("noteTimestamps") { db in
            try db.execute(sql: """
                ALTER TABLE note ADD COLUMN created_at TEXT;
                ALTER TABLE note ADD COLUMN updated_at TEXT;
                CREATE TRIGGER timestamp_new_note AFTER INSERT ON note
                BEGIN
                    UPDATE note SET created_at = strftime('%Y-%m-%dT%H:%M:%fZ', 'now'),
                                    updated_at = strftime('%Y-%m-%dT%H:%M:%fZ', 'now')
                    WHERE id = NEW.id;
                END;
                """)
            // Only the initial blank note created during this launch has a known date.
            if newLibrary {
                try db.execute(sql: """
                    UPDATE note SET created_at = strftime('%Y-%m-%dT%H:%M:%fZ', 'now'),
                                    updated_at = strftime('%Y-%m-%dT%H:%M:%fZ', 'now')
                    WHERE id = 1
                    """)
            }
        }
        return migrations
    }

    init(database: DatabaseQueue, preferences: UserDefaults) throws {
        self.database = database
        self.preferences = preferences
        let newLibrary = try database.read { try !$0.tableExists("note") }
        try Self.migrations(newLibrary: newLibrary).migrate(database)
        let (list, removed, names, last) = try database.read { db in
            (try NoteSummary.fetchAll(db, sql: "SELECT id, title, folder FROM note WHERE trashed = 0 ORDER BY id DESC"),
             try NoteSummary.fetchAll(db, sql: "SELECT id, title, folder FROM note WHERE trashed = 1 ORDER BY id DESC"),
             try String.fetchAll(db, sql: "SELECT name FROM folder ORDER BY name"),
             try Int64.fetchOne(db, sql: "SELECT selected FROM session"))
        }
        guard let last, list.contains(where: { $0.id == last }) else { throw CocoaError(.fileReadCorruptFile) }
        func summary(_ note: NoteSummary) -> NoteSummary {
            NoteSummary(id: note.id, title: displayTitle(note.title), folder: note.folder)
        }
        notes = list.map(summary)
        trash = removed.map(summary)
        folders = names
        selected = last
    }

    func open(_ id: Int64) throws -> String {
        let body = try database.write { db in
            guard let body = try String.fetchOne(db, sql: "SELECT body FROM note WHERE id = ? AND trashed = 0", arguments: [id])
                else { throw CocoaError(.fileNoSuchFile) }
            try db.execute(sql: "UPDATE session SET selected = ?", arguments: [id])
            return body
        }
        selected = id
        return body
    }

    func blankNote(in folder: String?) throws -> Int64? {
        try database.read { db in
            let candidates = try Row.fetchCursor(db, sql: """
                SELECT id, body FROM note
                WHERE trashed = 0 AND folder IS ? AND title = 'New Note'
                ORDER BY id DESC
                """, arguments: [folder])
            while let row = try candidates.next() {
                // A writer can also use “New Note” as an actual first line.
                let body: String = row["body"]
                if body.allSatisfy(\.isWhitespace) { return row["id"] }
            }
            return nil
        }
    }

    func create(in folder: String?) throws {
        let id = try database.write { db in
            try db.execute(sql: "INSERT INTO note(folder) VALUES (?)", arguments: [folder])
            let id = db.lastInsertedRowID
            try db.execute(sql: "UPDATE session SET selected = ?", arguments: [id])
            return id
        }
        notes.insert(NoteSummary(id: id, title: "New Note", folder: folder), at: 0)
        selected = id
    }

    func move(_ id: Int64, to folder: String?) throws {
        guard let i = notes.firstIndex(where: { $0.id == id }) else { return }
        try database.write { db in
            try db.execute(sql: "UPDATE note SET folder = ? WHERE id = ?", arguments: [folder, id])
        }
        notes[i].folder = folder
    }

    func discard(_ id: Int64) throws -> String? {
        guard let note = notes.first(where: { $0.id == id }) else { return nil }
        let switching = id == selected
        let next = notes.first { $0.id != id && $0.folder == note.folder } ?? notes.first { $0.id != id }
        let replacement: (NoteSummary, String)? = try database.write { db in
            try db.execute(sql: "UPDATE note SET trashed = 1 WHERE id = ? AND trashed = 0", arguments: [id])
            guard db.changesCount == 1 else { throw CocoaError(.fileNoSuchFile) }
            guard switching else { return nil }
            let target: NoteSummary
            if let next {
                target = next
            } else {
                try db.execute(sql: "INSERT INTO note DEFAULT VALUES")
                target = NoteSummary(id: db.lastInsertedRowID, title: "New Note", folder: nil)
            }
            guard let body = try String.fetchOne(db, sql: "SELECT body FROM note WHERE id = ? AND trashed = 0", arguments: [target.id])
                else { throw CocoaError(.fileNoSuchFile) }
            try db.execute(sql: "UPDATE session SET selected = ?", arguments: [target.id])
            return (target, body)
        }
        if let (target, _) = replacement {
            if next == nil { notes.append(target) }
            selected = target.id
        }
        notes.removeAll { $0.id == id }
        trash.insert(note, at: 0)
        return replacement?.1
    }

    func restore(_ id: Int64) throws -> String {
        guard let note = trash.first(where: { $0.id == id }) else { throw CocoaError(.fileNoSuchFile) }
        let body = try database.write { db in
            guard let body = try String.fetchOne(db, sql: "SELECT body FROM note WHERE id = ? AND trashed = 1", arguments: [id])
                else { throw CocoaError(.fileNoSuchFile) }
            try db.execute(sql: "UPDATE note SET trashed = 0 WHERE id = ?", arguments: [id])
            try db.execute(sql: "UPDATE session SET selected = ?", arguments: [id])
            return body
        }
        trash.removeAll { $0.id == id }
        notes.insert(note, at: 0)
        selected = id
        return body
    }

    func erase(_ id: Int64) throws {
        try database.write { db in
            try db.execute(sql: "DELETE FROM note WHERE id = ? AND trashed = 1", arguments: [id])
        }
        trash.removeAll { $0.id == id }
    }

    func emptyTrash() throws {
        try database.write { db in
            try db.execute(sql: "DELETE FROM note WHERE trashed = 1")
        }
        trash.removeAll()
    }

    func deleteFolder(_ name: String) throws {
        try database.write { db in
            try db.execute(sql: "UPDATE note SET folder = NULL WHERE folder = ?", arguments: [name])
            try db.execute(sql: "DELETE FROM folder WHERE name = ?", arguments: [name])
        }
        for i in notes.indices where notes[i].folder == name { notes[i].folder = nil }
        for i in trash.indices where trash[i].folder == name { trash[i].folder = nil }
        folders.removeAll { $0 == name }
    }

    func saved(_ draft: Draft) {
        if let i = notes.firstIndex(where: { $0.id == draft.id }), notes[i].title != draft.title {
            notes[i].title = draft.title
        }
    }

    func addFolder(_ name: String) throws {
        try database.write { db in
            try db.execute(sql: "INSERT INTO folder VALUES (?)", arguments: [name])
        }
        folders.append(name)
        folders.sort { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
    }
}
