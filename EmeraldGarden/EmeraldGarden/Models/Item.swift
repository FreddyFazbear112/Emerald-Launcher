import Foundation

enum ItemType: String, Codable {
    case animal
    case crystal
    case fruit
    case seed
    case hat
    case egg
}

struct Item: Codable, Equatable {
    let type: ItemType
    let name: String
    
    var description: String {
        "\(type.rawValue):\(name)"
    }
    
    init(type: ItemType, name: String) {
        self.type = type
        self.name = name
    }
    
    init?(from string: String) {
        let parts = string.split(separator: ":", maxSplits: 1)
        guard parts.count == 2,
              let type = ItemType(rawValue: String(parts[0])) else {
            return nil
        }
        self.type = type
        self.name = String(parts[1])
    }
}
