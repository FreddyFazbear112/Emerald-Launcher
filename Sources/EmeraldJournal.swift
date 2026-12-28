import Foundation
import SwiftUI

enum EmeraldItemKind: String, Codable, CaseIterable, Identifiable {
    case animal, crystal, fruit, seed, hat, egg
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    var symbol: String {
        switch self {
        case .animal: return "pawprint.fill"
        case .crystal: return "diamond.fill"
        case .fruit: return "carrot.fill"
        case .seed: return "leaf.fill"
        case .hat: return "hat.widebrim.fill"
        case .egg: return "oval.fill"
        }
    }
}

struct EmeraldLootItem: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var kind: EmeraldItemKind
    var name: String
    var sourceActID: String?
}

struct EmeraldActSnapshot: Codable {
    var items: [EmeraldLootItem] = []
    var defeatedEnemyIDs: Set<Int> = []
    var lockedItemIDs: Set<UUID> = []
}

struct EmeraldJournalSave: Codable {
    var carriedItems: [EmeraldLootItem] = []
    var checkpoint: EmeraldActSnapshot = EmeraldActSnapshot()
    var pendingGardenItems: [EmeraldLootItem] = []
    var specialRewards: [EmeraldLootItem] = []
    var rings: Int = 0
    var bankedRings: Int = 0
    var emblems: Int = 0
    var clearedActIDs: Set<String> = []
    var knockedOutActIDs: Set<String> = []
    var completedLevelIDs: Set<String> = []
    var recentActIDs: [String] = []
    var selectedGameID: String?
    var selectedLevelID: String?
    var selectedActID: String?
    var activeActID: String?
    var actSnapshots: [String: EmeraldActSnapshot] = [:]
}

@MainActor
final class EmeraldJournal: ObservableObject {
    static let carriedCapacity = 10
    @Published private(set) var save: EmeraldJournalSave
    @Published var message: String?

    private let fileURL: URL

    init() {
        let root = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let folder = root.appendingPathComponent("EmeraldGarden", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        fileURL = folder.appendingPathComponent("journal.json")
        if let data = try? Data(contentsOf: fileURL),
           let restored = try? JSONDecoder().decode(EmeraldJournalSave.self, from: data) {
            save = restored
        } else {
            save = EmeraldJournalSave()
        }
    }

    var ringTotal: Int { min(9_999_999, save.bankedRings + save.rings) }

    func beginAct(_ id: String) {
        save.activeActID = id
        save.recentActIDs = Array((save.recentActIDs.filter { $0 != id } + [id]).suffix(30))
        save.carriedItems = save.actSnapshots[id]?.items ?? []
        save.checkpoint = save.actSnapshots[id] ?? EmeraldActSnapshot()
        persist()
    }

    func rollEnemyDrop() -> EmeraldLootItem {
        let animals = ["penguin", "seal", "otter", "rabbit", "cheetah", "warthog", "bear", "tiger", "gorilla", "peacock", "parrot", "condor", "skunk", "sheep", "raccoon"]
        let rareAnimals = ["half fish", "skeleton dog", "bat", "dragon", "unicorn", "phoenix"]
        let crystals = ["green", "yellow", "purple", "red"]
        if Bool.random() {
            let name = Int.random(in: 0..<100) < 5 ? rareAnimals.randomElement()! : animals.randomElement()!
            return EmeraldLootItem(kind: .animal, name: name)
        }
        return EmeraldLootItem(kind: .crystal, name: "\(crystals.randomElement()!) drive")
    }

    func rollSpecialReward() -> EmeraldLootItem {
        let roll = Int.random(in: 0..<100)
        let kind: EmeraldItemKind = roll < 75 ? .fruit : (roll < 85 ? .seed : (roll < 95 ? .hat : .egg))
        let rarityRoll = Int.random(in: 0..<100)
        let rarity = rarityRoll < (kind == .egg ? 70 : 60) ? 0
            : rarityRoll < (kind == .egg ? 92 : 88) ? 1
            : rarityRoll < (kind == .egg ? 99 : 98) ? 2 : 3
        let pools: [EmeraldItemKind: [[String]]] = [
            .fruit: [
                ["round fruit", "square fruit", "triangle fruit"],
                ["hero fruit", "dark fruit", "chao fruit"],
                ["heart fruit", "mushroom"],
                ["alternate mushroom"]
            ],
            .seed: [
                ["tasty seed", "round seed", "square seed", "triangle seed"],
                ["hero seed", "dark seed"],
                ["strong seed"],
                []
            ],
            .hat: [
                ["apple", "cardboard box", "pan"],
                ["paper bag", "empty can", "stump"],
                ["flower pot", "bucket", "watermelon", "red beanie"],
                ["blue beanie", "black and white beanie"]
            ],
            .egg: [
                ["white egg", "red egg", "yellow egg", "blue egg", "sky blue egg", "pink egg", "orange egg"],
                ["brown egg", "purple egg", "green egg", "grey egg", "lime green egg", "black egg"],
                ["shiny white egg", "shiny red egg", "shiny yellow egg", "shiny blue egg", "shiny sky blue egg", "shiny pink egg", "shiny orange egg", "shiny brown egg", "shiny purple egg", "shiny green egg", "shiny grey egg"],
                ["shiny lime green egg", "shiny black egg", "silver egg", "gold egg", "ruby egg", "sapphire egg", "emerald egg", "amethyst egg"]
            ]
        ]
        let available = pools[kind]![rarity]
        let safePool = available.isEmpty ? pools[kind]!.flatMap { $0 } : available
        return EmeraldLootItem(kind: kind, name: safePool.randomElement()!)
    }

    @discardableResult
    func addEnemyDrop(_ item: EmeraldLootItem, enemyID: Int) -> Bool {
        guard let actID = save.activeActID else { return false }
        var snapshot = save.actSnapshots[actID] ?? save.checkpoint
        guard !snapshot.defeatedEnemyIDs.contains(enemyID) else { return false }
        snapshot.defeatedEnemyIDs.insert(enemyID)
        if save.carriedItems.count < Self.carriedCapacity {
            save.carriedItems.append(item)
        } else if let replace = save.carriedItems.lastIndex(where: { !snapshot.lockedItemIDs.contains($0.id) }) {
            save.carriedItems[replace] = item
        } else {
            message = "All ten inventory slots are locked."
        }
        snapshot.items = save.carriedItems
        save.actSnapshots[actID] = snapshot
        persist()
        return true
    }

    func toggleLock(_ item: EmeraldLootItem) {
        guard let index = save.carriedItems.firstIndex(where: { $0.id == item.id }) else { return }
        let id = item.id
        if save.checkpoint.lockedItemIDs.contains(id) {
            save.checkpoint.lockedItemIDs.remove(id)
        } else {
            save.checkpoint.lockedItemIDs.insert(id)
        }
        if let actID = save.activeActID {
            var snapshot = save.actSnapshots[actID] ?? EmeraldActSnapshot()
            snapshot.lockedItemIDs = save.checkpoint.lockedItemIDs
            snapshot.items = save.carriedItems
            save.actSnapshots[actID] = snapshot
        }
        persist()
    }

    func checkpointReached(defeatedEnemyIDs: Set<Int>? = nil) {
        let current = save.activeActID.flatMap { save.actSnapshots[$0] } ?? save.checkpoint
        save.checkpoint = EmeraldActSnapshot(
            items: save.carriedItems,
            defeatedEnemyIDs: defeatedEnemyIDs ?? current.defeatedEnemyIDs,
            lockedItemIDs: current.lockedItemIDs
        )
        if let actID = save.activeActID { save.actSnapshots[actID] = save.checkpoint }
        message = "Checkpoint secured. Your carried items are safe."
        persist()
    }

    func playerDied() {
        save.carriedItems = save.checkpoint.items
        if let actID = save.activeActID {
            save.actSnapshots[actID] = save.checkpoint
        }
        message = "You lost the items collected after your last checkpoint."
        persist()
    }

    func completeAct(_ id: String, ringsEarned: Int, reward: EmeraldLootItem? = nil) {
        save.pendingGardenItems.append(contentsOf: save.carriedItems)
        save.rings = min(99_999, save.rings + max(0, ringsEarned))
        save.emblems = min(250, save.emblems + 1)
        save.clearedActIDs.insert(id)
        save.knockedOutActIDs.insert(id)
        if let reward { save.specialRewards.append(reward) }
        save.actSnapshots.removeValue(forKey: id)
        save.carriedItems = []
        save.checkpoint = EmeraldActSnapshot()
        save.activeActID = nil
        message = "Act cleared! Your items and rings have been added to the journal."
        persist()
    }

    func clearAct(_ id: String, ringsEarned: Int) {
        completeAct(id, ringsEarned: ringsEarned, reward: rollSpecialReward())
    }

    func chooseRandomLevel(gameID: String, levelIDs: [String]) -> String? {
        guard !levelIDs.isEmpty else { return nil }
        let choice = levelIDs.randomElement()!
        save.selectedGameID = gameID
        save.selectedLevelID = choice
        save.selectedActID = nil
        persist()
        return choice
    }

    func chooseRandomAct(gameID: String, levelID: String, actIDs: [String]) -> String? {
        guard !actIDs.isEmpty else { return nil }
        var remaining = actIDs.filter { !save.knockedOutActIDs.contains($0) }
        if remaining.isEmpty {
            save.knockedOutActIDs.subtract(actIDs)
            remaining = actIDs
        }
        let recent = Set(save.recentActIDs.suffix(5))
        let candidates = remaining.filter { !recent.contains($0) }
        let choice = (candidates.isEmpty ? remaining : candidates).randomElement() ?? actIDs.randomElement()!
        save.selectedGameID = gameID
        save.selectedLevelID = levelID
        save.selectedActID = choice
        persist()
        return choice
    }

    func markLevelCompleted(_ id: String) {
        save.completedLevelIDs.insert(id)
        persist()
    }

    func newRandomRound(actIDs: [String]) {
        save.knockedOutActIDs.subtract(actIDs)
        persist()
    }

    func select(gameID: String, levelID: String, actID: String) {
        save.selectedGameID = gameID
        save.selectedLevelID = levelID
        save.selectedActID = actID
        persist()
    }

    func consumePendingItem(_ id: UUID) {
        guard let index = save.pendingGardenItems.firstIndex(where: { $0.id == id }) else { return }
        save.pendingGardenItems.remove(at: index)
        persist()
    }

    func claimRingsForGarden() -> Int {
        let amount = save.rings
        save.bankedRings = min(9_999_999, save.bankedRings + amount)
        save.rings = 0
        persist()
        return amount
    }

    func persist() {
        guard let data = try? JSONEncoder().encode(save) else { return }
        do {
            try data.write(to: fileURL, options: .atomic)
        } catch {
            message = "Could not save Emerald Garden progress: \(error.localizedDescription)"
        }
        objectWillChange.send()
    }
}

struct EmeraldInventoryView: View {
    @ObservedObject var journal: EmeraldJournal
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack {
                        inventoryMetric("RINGS", value: String(journal.ringTotal), symbol: "circle.fill", color: .yellow)
                        Spacer()
                        inventoryMetric("EMBLEMS", value: String(journal.save.emblems), symbol: "rosette", color: .cyan)
                        Spacer()
                        inventoryMetric("CARRIED", value: "\(journal.save.carriedItems.count)/10", symbol: "backpack.fill", color: .green)
                    }.padding(.vertical, 4)
                }
                Section("IN-LEVEL INVENTORY • 10 SLOTS") {
                    if journal.save.carriedItems.isEmpty {
                        Text("Defeat enemies in a level to collect animals and coloured drives. Checkpoints secure the items you have collected.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    ForEach(journal.save.carriedItems) { item in
                        HStack(spacing: 10) {
                            Image(systemName: item.kind.symbol).foregroundStyle(item.kind == .crystal ? Color.cyan : Color.green).frame(width: 24)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.name).font(.system(size: 13, weight: .semibold))
                                Text(item.kind.title.uppercased()).font(.system(size: 9, weight: .bold)).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button {
                                journal.toggleLock(item)
                            } label: {
                                Image(systemName: journal.save.checkpoint.lockedItemIDs.contains(item.id) ? "lock.fill" : "lock.open")
                                    .foregroundStyle(journal.save.checkpoint.lockedItemIDs.contains(item.id) ? Color.orange : Color.secondary)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Toggle item lock")
                        }
                    }
                }
                Section("WAITING FOR THE GARDEN") {
                    if journal.save.pendingGardenItems.isEmpty {
                        Text("Items from completed acts will appear here until delivered to Chao Garden.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    ForEach(journal.save.pendingGardenItems) { item in
                        Label(item.name, systemImage: item.kind.symbol)
                    }
                }
                Section("SPECIAL REWARDS") {
                    if journal.save.specialRewards.isEmpty {
                        Text("Special items are earned from the reward machine after clearing an act.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    ForEach(journal.save.specialRewards) { item in
                        Label(item.name, systemImage: item.kind.symbol)
                    }
                }
            }
            .navigationTitle("Emerald Inventory")
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("DONE") { dismiss() } } }
        }
        .preferredColorScheme(.dark)
    }

    private func inventoryMetric(_ title: String, value: String, symbol: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Label(title, systemImage: symbol).font(.system(size: 8, weight: .black)).foregroundStyle(.secondary)
            Text(value).font(.system(size: 18, weight: .black, design: .rounded)).foregroundStyle(color)
        }
    }
}
