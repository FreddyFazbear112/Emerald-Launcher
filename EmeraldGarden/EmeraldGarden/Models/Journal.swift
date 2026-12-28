import Foundation

struct CardMark: Codable {
    let garden: String
    let main: String
}

class Journal {
    private let fileURL: URL
    private let maxRings: Int
    private let maxEmblems: Int
    
    init(fileURL: URL, maxRings: Int = 99_999, maxEmblems: Int = 250) {
        self.fileURL = fileURL
        self.maxRings = maxRings
        self.maxEmblems = maxEmblems
    }
    
    private struct State: Codable {
        var pending: [Item] = []
        var rings: Int = 0
        var attempts: [String: Snapshot] = [:]
        var visit: Visit? = nil
        var lastCleared: String? = nil
        var special: [Item] = []
        var emblems: Int = 0
        var bank: Int = 0
        var recent: [String] = []
        var cleared: Set<String> = []
        var knockedOut: Set<String> = []
    }
    
    private struct Visit: Codable {
        let count: Int
        let rings: Int
        let card: CardMark
        let special: [Item]
    }
    
    var pending: [Item] {
        read().pending
    }
    
    var rings: Int {
        read().rings
    }
    
    var ringTotal: Int {
        let state = read()
        return min(maxRings, state.bank + state.rings)
    }
    
    var special: [Item] {
        read().special
    }
    
    var emblems: Int {
        read().emblems
    }
    
    var visiting: Bool {
        read().visit != nil
    }
    
    var lastCleared: String? {
        read().lastCleared
    }
    
    var cleared: Set<String> {
        read().cleared
    }
    
    var knockedOut: Set<String> {
        read().knockedOut
    }
    
    var recent: [String] {
        read().recent
    }
    
    private func read() -> State {
        guard let data = try? Data(contentsOf: fileURL),
              let state = try? JSONDecoder().decode(State.self, from: data) else {
            return State()
        }
        return state
    }
    
    private func write(_ state: State) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .prettyPrinted
        guard let data = try? encoder.encode(state) else { return }
        try? data.write(to: fileURL)
    }
    
    func newRound(acts: [String]) {
        var state = read()
        state.knockedOut.subtract(acts)
        write(state)
    }
    
    func levelStarted(act: String) {
        var state = read()
        state.recent.removeAll { $0 == act }
        state.recent.append(act)
        if state.recent.count > 30 {
            state.recent = Array(state.recent.suffix(30))
        }
        write(state)
    }
    
    func levelSkipped(act: String) {
        var state = read()
        state.recent.removeAll { $0 == act }
        write(state)
    }
    
    func attempt(act: String) -> Snapshot {
        return read().attempts[act] ?? .empty
    }
    
    func saveAttempt(act: String, snapshot: Snapshot) {
        var state = read()
        state.attempts[act] = snapshot
        write(state)
    }
    
    func actCleared(act: String, items: [Item], rings: Int, won: Item? = nil) {
        var state = read()
        state.pending.append(contentsOf: items)
        state.rings = min(maxRings, state.rings + rings)
        state.attempts.removeValue(forKey: act)
        state.lastCleared = act
        state.cleared.insert(act)
        state.knockedOut.insert(act)
        if let won = won {
            state.special.append(won)
        }
        state.emblems = min(maxEmblems, state.emblems + 1)
        write(state)
    }
    
    func ringsHandedOver(rings: Int, card: CardMark) {
        var state = read()
        state.visit = Visit(count: 0, rings: min(rings, state.rings), card: card, special: [])
        write(state)
    }
    
    func itemsHandedOver(count: Int, card: CardMark, special: [Item] = []) {
        var state = read()
        guard let visit = state.visit else { return }
        let itemsToTake = min(count, state.pending.count)
        state.visit = Visit(
            count: itemsToTake,
            rings: visit.rings,
            card: CardMark(garden: card.garden, main: visit.card.main),
            special: special
        )
        write(state)
    }
    
    func visitEnded(card: CardMark, left: Int = 0, total: Int? = nil) {
        var state = read()
        guard let visit = state.visit else { return }
        
        let gardenSaved = card.garden != visit.card.garden
        let itemsDelivered = gardenSaved ? max(0, visit.count - left) : 0
        
        let mainSaved = card.main != visit.card.main
        let ringsDelivered = mainSaved ? visit.rings : 0
        
        if gardenSaved {
            state.special = state.special.filter { !visit.special.contains($0) }
        }
        
        state.pending = Array(state.pending.drop(itemsDelivered))
        state.rings -= ringsDelivered
        state.visit = nil
        
        if mainSaved, let total = total {
            state.bank = min(maxRings, total)
        } else if mainSaved {
            state.bank = min(maxRings, state.bank + ringsDelivered)
        }
        
        write(state)
    }
}
