import Combine
import Foundation
import GRDB

struct NoteSummary: Identifiable, FetchableRecord, Decodable, Sendable {
    let id: Int64
    var title: String
    var folder: String?
}

@MainActor
final class Library: ObservableObject {
    let database: DatabaseQueue
    @Published private(set) var notes: [NoteSummary]
    @Published private(set) var folders: [String]
    @Published private(set) var selected: Int64

    init(database: DatabaseQueue) throws { fatalError("Load sidebar and last note") }
    func open(_ id: Int64) throws -> String { fatalError("Select and load note") }
    func create(in folder: String?) throws { fatalError("Create and select note") }
    func move(_ id: Int64, to folder: String?) throws { fatalError("Move note") }
    func addFolder(_ name: String) throws { fatalError("Create folder") }
}
