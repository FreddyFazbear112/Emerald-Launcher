import Foundation
import SwiftUI
import UniformTypeIdentifiers

enum GameSystem: String, Codable {
    case genesis
    case gameCube

    var displayName: String {
        switch self {
        case .genesis: return "MEGA DRIVE / GENESIS"
        case .gameCube: return "GAMECUBE • DOLPHIN"
        }
    }

    var acceptedExtensions: Set<String> {
        switch self {
        case .genesis: return ["bin", "gen", "md", "smd"]
        case .gameCube: return ["iso", "gcm", "rvz", "gcz", "wia", "ciso"]
        }
    }

    static func forFileExtension(_ ext: String) -> GameSystem? {
        let value = ext.lowercased()
        if GameSystem.genesis.acceptedExtensions.contains(value) { return .genesis }
        if GameSystem.gameCube.acceptedExtensions.contains(value) { return .gameCube }
        return nil
    }
}

struct GameROM: Identifiable, Codable {
    var id = UUID()
    let title: String
    let filename: String
    let fileURL: URL
    var system: GameSystem? = nil

    var gameSystem: GameSystem { system ?? .genesis }
}

@MainActor final class GameLibrary: ObservableObject {
    @Published private(set) var games: [GameROM] = []
    @Published var importError: String?

    static let acceptedExtensions = GameSystem.genesis.acceptedExtensions.union(GameSystem.gameCube.acceptedExtensions)
    static let romContentTypes: [UTType] = [.data]

    init() { load() }

    func importROM(_ source: URL) throws {
        let access = source.startAccessingSecurityScopedResource()
        defer { if access { source.stopAccessingSecurityScopedResource() } }

        guard let system = GameSystem.forFileExtension(source.pathExtension) else {
            throw ImportIssue.format
        }

        let root = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let folder = root.appendingPathComponent("ImportedGames", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)

        let attributes = try FileManager.default.attributesOfItem(atPath: source.path)
        guard let fileSize = attributes[.size] as? NSNumber, fileSize.int64Value > 0 else {
            throw ImportIssue.empty
        }
        let limit: Int64 = system == .genesis ? 128 * 1024 * 1024 : 16 * 1024 * 1024 * 1024
        guard fileSize.int64Value <= limit else { throw ImportIssue.tooLarge(system) }

        let target = folder.appendingPathComponent(source.lastPathComponent)
        guard !FileManager.default.fileExists(atPath: target.path) else { throw ImportIssue.duplicate }
        try FileManager.default.copyItem(at: source, to: target)

        games.insert(
            GameROM(
                title: source.deletingPathExtension().lastPathComponent,
                filename: source.lastPathComponent,
                fileURL: target,
                system: system
            ),
            at: 0
        )
        save()
    }

    private var index: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("library.json")
    }

    private func load() {
        guard let data = try? Data(contentsOf: index),
              let value = try? JSONDecoder().decode([GameROM].self, from: data) else { return }
        games = value.filter { FileManager.default.fileExists(atPath: $0.fileURL.path) }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(games) {
            try? data.write(to: index, options: .atomic)
        }
    }
}

enum ImportIssue: LocalizedError {
    case format, duplicate, empty, tooLarge(GameSystem)

    var errorDescription: String? {
        switch self {
        case .format:
            return "Choose a Genesis ROM (.bin, .gen, .md, .smd) or GameCube image (.iso, .gcm, .rvz, .gcz, .wia, .ciso)."
        case .duplicate:
            return "That game file is already imported."
        case .empty:
            return "That game file is empty or could not be read."
        case .tooLarge(let system):
            return system == .genesis
                ? "That Genesis ROM is larger than the 128 MB import limit."
                : "That GameCube image is larger than the 16 GB import limit."
        }
    }
}
