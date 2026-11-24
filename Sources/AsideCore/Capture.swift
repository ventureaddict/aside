import Foundation

public struct Capture: Codable, Identifiable, Equatable, Sendable {
    public var id: UUID
    public var createdAt: Date
    public var source: String
    public var imageName: String
    public var title: String
    public var note: String
    public var archived: Bool
    public init(id: UUID = UUID(), createdAt: Date = Date(), source: String, imageName: String, title: String = "", note: String = "", archived: Bool = false) {
        self.id = id; self.createdAt = createdAt; self.source = source; self.imageName = imageName
        self.title = title; self.note = note; self.archived = archived
    }
    public var displayTitle: String {
        if !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return title }
        let firstLine = note.trimmingCharacters(in: .whitespacesAndNewlines).components(separatedBy: .newlines).first ?? ""
        return firstLine.isEmpty ? "Screenshot" : String(firstLine.prefix(80))
    }
    public var markdown: String {
        "# \(displayTitle)\n\nCaptured: \(createdAt.formatted(.iso8601))\nSource: \(source)\n\n\(note)\n\n![Screenshot](screenshot.png)\n"
    }
}

public struct LibraryDisk: Sendable {
    public let root: URL
    public init(root: URL) { self.root = root }
    public var images: URL { root.appendingPathComponent("Images", isDirectory: true) }
    public func prepare() throws { try FileManager.default.createDirectory(at: images, withIntermediateDirectories: true) }
    public func load() throws -> [Capture] {
        let url = root.appendingPathComponent("library.json")
        guard FileManager.default.fileExists(atPath: url.path) else { return [] }
        return try JSONDecoder().decode([Capture].self, from: Data(contentsOf: url))
    }
    public func save(_ captures: [Capture]) throws {
        try prepare()
        let encoder = JSONEncoder(); encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(captures).write(to: root.appendingPathComponent("library.json"), options: .atomic)
    }
    public func export(_ capture: Capture, to folder: URL) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
        do {
            try FileManager.default.copyItem(at: images.appendingPathComponent(capture.imageName), to: folder.appendingPathComponent("screenshot.png"))
            try capture.markdown.write(to: folder.appendingPathComponent("context.md"), atomically: true, encoding: .utf8)
        } catch {
            try? FileManager.default.removeItem(at: folder)
            throw error
        }
    }
}
