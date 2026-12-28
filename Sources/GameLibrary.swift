import Foundation
import SwiftUI
import UniformTypeIdentifiers

struct GameROM: Identifiable, Codable {
    var id = UUID()
    let title: String
    let filename: String
    let fileURL: URL
}

@MainActor final class GameLibrary: ObservableObject {
    @Published private(set) var games: [GameROM] = []
    @Published var importError: String?
    static let acceptedExtensions = ["bin", "gen", "md", "smd"]
    static let romContentTypes: [UTType] = acceptedExtensions.compactMap { UTType(filenameExtension: $0) }
    init() { load() }
    func importROM(_ source: URL) throws {
        let access = source.startAccessingSecurityScopedResource()
        defer { if access { source.stopAccessingSecurityScopedResource() } }
        guard Self.acceptedExtensions.contains(source.pathExtension.lowercased()) else { throw ImportIssue.format }
        let root = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let folder = root.appendingPathComponent("ImportedGames", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let attributes = try FileManager.default.attributesOfItem(atPath: source.path)
        guard let fileSize = attributes[.size] as? NSNumber, fileSize.intValue > 0 else { throw ImportIssue.empty }
        guard fileSize.intValue <= 128 * 1024 * 1024 else { throw ImportIssue.tooLarge }
        let target = folder.appendingPathComponent(source.lastPathComponent)
        guard !FileManager.default.fileExists(atPath: target.path) else { throw ImportIssue.duplicate }
        try FileManager.default.copyItem(at: source, to: target)
        games.insert(GameROM(title: source.deletingPathExtension().lastPathComponent, filename: source.lastPathComponent, fileURL: target), at: 0)
        save()
    }
    private var index: URL { FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("library.json") }
    private func load() { guard let data = try? Data(contentsOf: index), let value = try? JSONDecoder().decode([GameROM].self, from: data) else { return }; games = value.filter { FileManager.default.fileExists(atPath: $0.fileURL.path) } }
    private func save() { if let data = try? JSONEncoder().encode(games) { try? data.write(to: index, options: .atomic) } }
}
enum ImportIssue: LocalizedError {
    case format, duplicate, empty, tooLarge
    var errorDescription: String? { switch self {
    case .format: return "Choose a Sega Genesis ROM (.bin, .gen, .md or .smd)."
    case .duplicate: return "That ROM is already imported."
    case .empty: return "That ROM file is empty or could not be read."
    case .tooLarge: return "That ROM is larger than the 128 MB import limit."
    } }
}
