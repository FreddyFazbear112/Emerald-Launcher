import Foundation

enum ChaoStat: String, Codable {
    case swim
    case fly
    case run
    case power
    case stamina
}

struct StatValue: Codable {
    let level: Int
    let progress: Int
    let points: Int
    let grade: Int
    
    var letter: String {
        let letters = ["E", "D", "C", "B", "A", "S"]
        return letters[grade.clamped(to: 0..<letters.count)]
    }
}

enum Stages: String, Codable {
    case child
    case adult
    case forever
}

struct Life: Codable {
    let stage: Stages
    let progress: Float
    let left: Int?
    let age: Int
    let ticks: Int64
    let rebirths: Int
    let happiness: Int
    let belly: Float
    let energy: Float
    let health: Float
    let side: Float
    let form: Int
    let comesBack: Bool
    
    var years: Int {
        age / 60
    }
    
    var formName: String {
        let sides = ["Neutral", "Hero", "Dark"]
        let kinds = ["Normal", "Swim", "Fly", "Run", "Power", "Chaos"]
        let sideIndex = (form - 5) % 3
        let kindIndex = (form - 5) / 3
        return "\(sides[sideIndex]) \(kinds[kindIndex])"
    }
}

struct Chao: Identifiable, Codable {
    let id: String
    let name: String
    let egg: Bool
    let place: Int
    let stats: [ChaoStat: StatValue]
    let life: Life?
    
    init(id: String, name: String, egg: Bool, place: Int, stats: [ChaoStat: StatValue], life: Life? = nil) {
        self.id = id
        self.name = name
        self.egg = egg
        self.place = place
        self.stats = stats
        self.life = life
    }
}

struct ChaoList {
    let all: [Chao]
    let held: String?
    let known: Bool
    let area: Int
    let minutes: Float
    
    init(all: [Chao] = [], held: String? = nil, known: Bool = true, area: Int = 0, minutes: Float = 3.0) {
        self.all = all
        self.held = held
        self.known = known
        self.area = area
        self.minutes = minutes
    }
}

extension Int {
    func clamped(to range: Range<Int>) -> Int {
        return max(range.lowerBound, min(self, range.upperBound - 1))
    }
}
