import Foundation

struct Slot: Codable, Equatable {
    let item: Item
    let banked: Bool
    let locked: Bool
    let serial: Int
    
    init(item: Item, banked: Bool, locked: Bool = false, serial: Int = 0) {
        self.item = item
        self.banked = banked
        self.locked = locked
        self.serial = serial
    }
}

struct Snapshot: Codable {
    let items: [Item]
    let defeated: Set<Int>
    let locked: Set<Int>
    
    init(items: [Item] = [], defeated: Set<Int> = [], locked: Set<Int> = []) {
        self.items = items
        self.defeated = defeated
        self.locked = locked
    }
    
    static let empty = Snapshot()
}

extension [Slot] {
    func nextOut(count: Int) -> Int? {
        guard count < self.count else { return nil }
        return lastIndex(where: { !$0.locked })
    }
}
