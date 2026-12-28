import Foundation

struct Act: Identifiable, Codable {
    let id: String
    let name: String
    let zone: Int
    let act: Int
    let next: Int
    let enemyCount: Int
    let startX: Int
    let endX: Int
    let checkpoints: [Int]
    let color: String
    let random: Bool
    let enemiesHaveIds: Bool
    let carrier: Int
    let firstCheckpoint: Int
    let joins: Int
    
    var zoneName: String {
        name.components(separatedBy: " Act ").first ?? name
    }
    
    var actName: String {
        let parts = name.components(separatedBy: " Act ")
        guard parts.count > 1 else { return "Act 1" }
        return "Act \(parts.last ?? "1")"
    }
    
    func progress(x: Int, inNext: Bool = false) -> Float {
        let adjustedX = x + (inNext ? joins : 0)
        let value = Float(adjustedX - startX) / Float(endX - startX)
        return value.clamped(to: 0...1)
    }
    
    func passed(number: Int) -> Int {
        let result = number - firstCheckpoint + 1
        return max(0, result)
    }
}

struct Profile: Codable {
    let id: String
    let game: String
    let title: String
    let headerVersion: String
    let gameMode: String
    let levelMode: String
    let titleCardFlag: String
    let specialStageMode: String
    let endingMode: String
    let zone: String
    let act: String
    let shownAct: String
    let restart: String
    let frameCounter: String
    let paused: String
    let fadesFirst: Bool
    let lives: String
    let lastCheckpoint: String
    let rings: String
    let timerMinute: String
    let timerSecond: String
    let scrollLock: String
    let startLives: Int
    let acts: [Act]
    let firstAct: Act
    
    func before(_ act: Act) -> Act? {
        guard let index = acts.firstIndex(where: { $0.id == act.id }) else { return nil }
        return acts.indices.contains(index - 1) ? acts[index - 1] : nil
    }
    
    func open(_ act: Act, cleared: Set<String>) -> Bool {
        return cleared.contains(act.key) || (!act.random && before(act)?.key ?? "" in cleared)
    }
    
    static let ending = -1
}

struct Game {
    let profile: Profile
    let rom: Rom
    let fileURL: URL
    
    init(profile: Profile, rom: Rom, fileURL: URL) {
        self.profile = profile
        self.rom = rom
        self.fileURL = fileURL
    }
}

extension Float {
    func clamped(to range: ClosedRange<Float>) -> Float {
        return max(range.lowerBound, min(self, range.upperBound))
    }
}
