import Foundation
import SwiftUI

struct GardenItem: Identifiable, Codable, Equatable {
    var id: String
    var name: String
    var quantity: Int
    var kind: Kind

    enum Kind: String, Codable, Equatable {
        case fruit, seed, toy, animal
    }

    static let starterItems: [GardenItem] = [
        GardenItem(id: "garden-fruit", name: "Garden Fruit", quantity: 5, kind: .fruit),
        GardenItem(id: "power-seed", name: "Power Seed", quantity: 2, kind: .seed),
        GardenItem(id: "rubber-ball", name: "Rubber Ball", quantity: 1, kind: .toy)
    ]
}

struct ChaoStats: Codable {
    var swim = 12.0
    var fly = 8.0
    var run = 18.0
    var power = 10.0
    var stamina = 48.0
    var happiness = 62.0
    var health = 100.0
}

struct GardenSave: Codable {
    var name = "Maria"
    var stats = ChaoStats()
    var rings = 120
    var experience = 0
    var ageDays = 1
    var inventory = GardenItem.starterItems
    var lastDailyReward = ""
    var lastCareDate = Date()
    var careStreak = 0

    var level: Int { max(1, experience / 100 + 1) }
    var stage: String { ageDays < 3 ? "BABY" : ageDays < 12 ? "CHILD" : "TEEN" }
}

@MainActor
final class GardenProgress: ObservableObject {
    @Published private(set) var save: GardenSave
    @Published var message = "Maria is waiting to play!"
    @Published var lastAction: String?

    private let storageKey = "emerald-garden.save.v1"

    init() {
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let restored = try? JSONDecoder().decode(GardenSave.self, from: data) {
            save = restored
        } else {
            save = GardenSave()
        }
        applyElapsedTime()
    }

    var stats: ChaoStats { save.stats }

    func pet() {
        save.stats.happiness = capped(save.stats.happiness + 8)
        save.experience += 5
        message = "Maria leans into your hand. She feels loved!"
        finishCare("PET")
    }

    func feedFruit() {
        guard consume("garden-fruit") else { message = "You're out of Garden Fruit."; return }
        save.stats.stamina = capped(save.stats.stamina + 7)
        save.stats.happiness = capped(save.stats.happiness + 5)
        save.stats.health = capped(save.stats.health + 3)
        save.experience += 8
        message = "Maria happily eats the Garden Fruit."
        finishCare("FEED")
    }

    func train(_ skill: TrainingSkill) {
        guard save.stats.stamina >= 8 else { message = "Maria is too tired. Let her rest first."; return }
        save.stats.stamina -= 8
        save.stats.happiness = max(0, save.stats.happiness - 2)
        switch skill {
        case .swim: save.stats.swim = capped(save.stats.swim + 6)
        case .fly: save.stats.fly = capped(save.stats.fly + 6)
        case .run: save.stats.run = capped(save.stats.run + 6)
        case .power: save.stats.power = capped(save.stats.power + 6)
        }
        save.experience += 12
        message = "Training complete: Maria improved her \(skill.rawValue) skill."
        finishCare("TRAIN")
    }

    func play() {
        guard consume("rubber-ball") else { message = "Maria wants a toy. Find one in the garden."; return }
        save.stats.happiness = capped(save.stats.happiness + 12)
        save.stats.stamina = max(0, save.stats.stamina - 4)
        save.experience += 10
        message = "Maria chases the ball around the garden!"
        finishCare("PLAY")
    }

    func rest() {
        save.stats.stamina = capped(save.stats.stamina + 18)
        save.stats.health = capped(save.stats.health + 5)
        message = "Maria takes a peaceful rest beneath the trees."
        finishCare("REST")
    }

    func collectRings(_ amount: Int = 15) {
        save.rings += amount
        message = "You found \(amount) rings in the garden!"
        persist()
    }

    func claimDailyReward() {
        let day = Calendar.current.startOfDay(for: Date()).formatted(.iso8601.year().month().day())
        guard save.lastDailyReward != day else { message = "Today's garden gift has already been claimed."; return }
        save.lastDailyReward = day
        save.rings += 50
        addItem(id: "garden-fruit", name: "Garden Fruit", kind: .fruit)
        message = "Daily garden gift: 50 rings and a Garden Fruit!"
        persist()
    }

    func usePowerSeed() {
        guard consume("power-seed") else { message = "You don't have a Power Seed."; return }
        save.stats.power = capped(save.stats.power + 12)
        save.experience += 15
        message = "The Power Seed gave Maria a boost!"
        persist()
    }

    private func finishCare(_ action: String) {
        save.lastCareDate = Date()
        lastAction = action
        persist()
    }

    private func applyElapsedTime() {
        let elapsed = Calendar.current.dateComponents([.day], from: save.lastCareDate, to: Date()).day ?? 0
        guard elapsed > 0 else { return }
        save.ageDays += elapsed
        save.stats.happiness = max(0, save.stats.happiness - Double(elapsed * 3))
        save.stats.stamina = max(0, save.stats.stamina - Double(elapsed * 2))
        save.stats.health = max(0, save.stats.health - Double(elapsed))
        save.lastCareDate = Date()
        persist()
    }

    private func consume(_ id: String) -> Bool {
        guard let index = save.inventory.firstIndex(where: { $0.id == id && $0.quantity > 0 }) else { return false }
        save.inventory[index].quantity -= 1
        return true
    }

    private func addItem(id: String, name: String, kind: GardenItem.Kind) {
        if let index = save.inventory.firstIndex(where: { $0.id == id }) {
            save.inventory[index].quantity += 1
        } else {
            save.inventory.append(GardenItem(id: id, name: name, quantity: 1, kind: kind))
        }
    }

    private func capped(_ value: Double) -> Double { min(100, max(0, value)) }

    private func persist() {
        if let data = try? JSONEncoder().encode(save) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
        objectWillChange.send()
    }
}

enum TrainingSkill: String, CaseIterable, Identifiable {
    case swim = "Swim"
    case fly = "Fly"
    case run = "Run"
    case power = "Power"
    var id: String { rawValue }
    var symbol: String {
        switch self {
        case .swim: return "water.waves"
        case .fly: return "wind"
        case .run: return "figure.run"
        case .power: return "dumbbell.fill"
        }
    }
}
