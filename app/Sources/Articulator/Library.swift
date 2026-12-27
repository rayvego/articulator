import Combine
import Foundation
import GRDB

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
        return String(start.prefix(80).prefix { !$0.isNewline }).trimmingCharacters(in: .whitespaces)
    }

    func write(_ db: Database) throws {
        try db.execute(sql: "UPDATE note SET body = ?, title = ? WHERE id = ?", arguments: [body, title, id])
        guard db.changesCount == 1 else { throw CocoaError(.fileNoSuchFile) }
    }
}

@MainActor
final class Library: ObservableObject {
    let database: DatabaseQueue
    @Published private(set) var notes: [NoteSummary]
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

    init(database: DatabaseQueue, preferences: UserDefaults) throws {
        self.database = database
        self.preferences = preferences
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
        try migrations.migrate(database)
        let (list, names, last) = try database.read { db in
            (try NoteSummary.fetchAll(db, sql: "SELECT id, title, folder FROM note ORDER BY id DESC"),
             try String.fetchAll(db, sql: "SELECT name FROM folder ORDER BY name"),
             try Int64.fetchOne(db, sql: "SELECT selected FROM session"))
        }
        guard let last, list.contains(where: { $0.id == last }) else { throw CocoaError(.fileReadCorruptFile) }
        notes = list
        folders = names
        selected = last
    }

    func open(_ id: Int64) throws -> String {
        let body = try database.write { db in
            guard let body = try String.fetchOne(db, sql: "SELECT body FROM note WHERE id = ?", arguments: [id])
                else { throw CocoaError(.fileNoSuchFile) }
            try db.execute(sql: "UPDATE session SET selected = ?", arguments: [id])
            return body
        }
        selected = id
        return body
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
