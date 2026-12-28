import Foundation
import SwiftUI
import UniformTypeIdentifiers

struct GardenModLevel: Codable, Identifiable {
    let id: String
    let title: String
    let game: String
    let zone: String
    let acts: [String]
}

struct GardenModManifest: Codable, Identifiable {
    let id: String
    let name: String
    let version: String
    let engine: String
    let kind: String
    let levels: [GardenModLevel]?
    let launchTarget: String?
}

struct InstalledGardenMod: Identifiable {
    let manifest: GardenModManifest
    let folderURL: URL
    var id: String { manifest.id }
    var name: String { manifest.name }
    var version: String { manifest.version }
    var engine: String { manifest.engine }
    var kind: String { manifest.kind }
    var levels: [GardenModLevel] { manifest.levels ?? [] }
}

@MainActor
final class GardenModCatalog: ObservableObject {
    @Published private(set) var mods: [InstalledGardenMod] = []
    @Published private(set) var enabledIDs: Set<String> = []
    @Published var errorMessage: String?

    private let fileManager = FileManager.default
    private let defaultsKey = "EmeraldGarden.EnabledModIDs"

    var enabledMods: [InstalledGardenMod] { mods.filter { enabledIDs.contains($0.id) } }

    init() {
        enabledIDs = Set(UserDefaults.standard.stringArray(forKey: defaultsKey) ?? [])
        refresh()
    }

    private var modsDirectory: URL {
        let support = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return support.appendingPathComponent("EmeraldGarden/Mods", isDirectory: true)
    }

    func refresh() {
        do {
            try fileManager.createDirectory(at: modsDirectory, withIntermediateDirectories: true)
            let folders = try fileManager.contentsOfDirectory(at: modsDirectory, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles])
            var found: [InstalledGardenMod] = []
            for folder in folders {
                let manifestURL = folder.appendingPathComponent("manifest.json")
                guard let data = try? Data(contentsOf: manifestURL),
                      let manifest = try? JSONDecoder().decode(GardenModManifest.self, from: data),
                      Self.validIdentifier(manifest.id),
                      folder.lastPathComponent == manifest.id,
                      !manifest.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                      !manifest.version.isEmpty,
                      !manifest.engine.isEmpty,
                      ["level-pack", "campaign", "standalone", "cosmetic"].contains(manifest.kind) else { continue }
                found.append(InstalledGardenMod(manifest: manifest, folderURL: folder))
            }
            mods = found.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
            enabledIDs.formIntersection(Set(mods.map(\.id)))
            persistEnabled()
        } catch {
            errorMessage = "Could not scan the Mods folder: \(error.localizedDescription)"
        }
    }

    func installMod(from source: URL) throws {
        let access = source.startAccessingSecurityScopedResource()
        defer { if access { source.stopAccessingSecurityScopedResource() } }
        let manifestURL = source.appendingPathComponent("manifest.json")
        let data = try Data(contentsOf: manifestURL)
        let manifest = try JSONDecoder().decode(GardenModManifest.self, from: data)
        guard Self.validIdentifier(manifest.id),
              !manifest.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              !manifest.version.isEmpty,
              !manifest.engine.isEmpty,
              ["level-pack", "campaign", "standalone", "cosmetic"].contains(manifest.kind) else {
            throw ModInstallError.invalidManifest
        }
        if let levels = manifest.levels {
            guard levels.allSatisfy({ Self.validIdentifier($0.id) && !$0.title.isEmpty && !$0.game.isEmpty && !$0.zone.isEmpty && !$0.acts.isEmpty }) else {
                throw ModInstallError.invalidManifest
            }
            let ids = levels.map(\.id)
            guard Set(ids).count == ids.count else { throw ModInstallError.duplicateLevelIDs }
        }
        try fileManager.createDirectory(at: modsDirectory, withIntermediateDirectories: true)
        let destination = modsDirectory.appendingPathComponent(manifest.id, isDirectory: true)
        guard !fileManager.fileExists(atPath: destination.path) else { throw ModInstallError.alreadyInstalled }
        try fileManager.copyItem(at: source, to: destination)
        enabledIDs.insert(manifest.id)
        persistEnabled()
        refresh()
    }

    func setEnabled(_ enabled: Bool, for mod: InstalledGardenMod) {
        if enabled { enabledIDs.insert(mod.id) } else { enabledIDs.remove(mod.id) }
        persistEnabled()
    }

    func remove(_ mod: InstalledGardenMod) throws {
        try fileManager.removeItem(at: mod.folderURL)
        enabledIDs.remove(mod.id)
        persistEnabled()
        refresh()
    }

    private func persistEnabled() {
        UserDefaults.standard.set(Array(enabledIDs), forKey: defaultsKey)
    }

    private static func validIdentifier(_ value: String) -> Bool {
        guard !value.isEmpty, value.count <= 64 else { return false }
        return value.range(of: "^[A-Za-z0-9][A-Za-z0-9._-]*$", options: .regularExpression) != nil
    }
}

enum ModInstallError: LocalizedError {
    case invalidManifest
    case alreadyInstalled
    case duplicateLevelIDs

    var errorDescription: String? {
        switch self {
        case .invalidManifest: return "The mod's manifest.json is invalid or uses unsupported metadata."
        case .alreadyInstalled: return "A mod with this ID is already installed. Remove it before installing an update."
        case .duplicateLevelIDs: return "The mod manifest contains duplicate level IDs."
        }
    }
}


struct GardenRegisteredLevel: Identifiable {
    let mod: InstalledGardenMod
    let level: GardenModLevel
    var id: String { "\(mod.id)::\(level.id)" }
}

struct ModHubView: View {
    @ObservedObject var catalog: GardenModCatalog
    @Binding var importing: Bool
    @State private var removalTarget: InstalledGardenMod?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("ONE LIBRARY. THREE ENGINES.").font(.system(size: 15, weight: .black))
                        Text("Install a mod folder containing manifest.json. Emerald Garden reads its metadata and registers level packs or campaign launch entries automatically.")
                            .font(.system(size: 12)).foregroundStyle(.secondary)
                        Button { importing = true } label: {
                            Label("INSTALL MOD FOLDER", systemImage: "plus")
                                .font(.system(size: 12, weight: .black))
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.green)
                    }.padding(.vertical, 6)
                }
                Section("INSTALLED MODS • \(catalog.mods.count)") {
                    if catalog.mods.isEmpty {
                        ContentUnavailableView("No mods installed", systemImage: "puzzlepiece.extension", description: Text("Choose a mod folder to install your first compatible mod."))
                    }
                    ForEach(catalog.mods) { mod in
                        VStack(alignment: .leading, spacing: 7) {
                            HStack(alignment: .top) {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(mod.name).font(.system(size: 14, weight: .bold))
                                    Text("\(mod.engine) • v\(mod.version) • \(mod.kind)").font(.system(size: 10)).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Toggle("Enabled", isOn: Binding(get: { catalog.enabledIDs.contains(mod.id) }, set: { catalog.setEnabled($0, for: mod) }))
                                    .labelsHidden()
                                    .tint(.green)
                            }
                            if !mod.levels.isEmpty {
                                Label("\(mod.levels.count) level entr\(mod.levels.count == 1 ? "y" : "ies") registered", systemImage: "square.grid.2x2")
                                    .font(.system(size: 10, weight: .semibold)).foregroundStyle(.green)
                            }
                            if mod.kind == "campaign" || mod.kind == "standalone" {
                                Label("Launcher entry registered • engine adapter required to boot", systemImage: "play.rectangle")
                                    .font(.system(size: 10)).foregroundStyle(.orange)
                            }
                            HStack {
                                Text("ID: \(mod.id)").font(.system(size: 9, design: .monospaced)).foregroundStyle(.tertiary)
                                Spacer()
                                Button("Remove", role: .destructive) { removalTarget = mod }
                                    .font(.system(size: 10, weight: .semibold))
                            }
                        }.padding(.vertical, 4)
                    }
                }
                Section("ENGINE SUPPORT") {
                    engineRow("Sonic 1 Forever", detail: "Retro Engine v4 • adapter not connected", status: "SOURCE ADDED")
                    engineRow("Sonic 2 Absolute", detail: "RSDKv4 mod API • adapter not connected", status: "PLANNED")
                    engineRow("Sonic 3 A.I.R.", detail: "Oxygen Engine mod manager • adapter not connected", status: "PLANNED")
                }
                Section("MOD FORMAT") {
                    Text("This first catalog layer reads Emerald Garden's manifest.json. Native engine archives, load order, dependencies, conflict checks and runtime activation require per-engine adapters; they are not falsely treated as interchangeable.")
                        .font(.system(size: 11)).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Emerald Garden • Mod Hub")
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Done") { dismiss() } } }
            .confirmationDialog("Remove this mod?", isPresented: Binding(get: { removalTarget != nil }, set: { if !$0 { removalTarget = nil } }), titleVisibility: .visible) {
                Button("Remove Mod", role: .destructive) {
                    if let target = removalTarget { try? catalog.remove(target) }
                    removalTarget = nil
                }
                Button("Cancel", role: .cancel) { removalTarget = nil }
            } message: { Text("Its installed files and registered entries will be removed. Original game files are untouched.") }
        }
        .preferredColorScheme(.dark)
    }

    @Environment(\.dismiss) private var dismiss

    private func engineRow(_ name: String, detail: String, status: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack { Text(name).font(.system(size: 12, weight: .bold)); Spacer(); Text(status).font(.system(size: 8, weight: .black)).foregroundStyle(.secondary) }
            Text(detail).font(.system(size: 10)).foregroundStyle(.secondary)
        }
    }
}
