import Foundation
import Combine

class AppManager: ObservableObject {
    @Published var games: [Game] = []
    @Published var rings: Int = 0
    @Published var emblems: Int = 0
    @Published var hasDisc: Bool = false
    @Published var currentView: ViewType = .home
    
    private let journal: Journal
    private let fileManager = FileManager.default
    
    enum ViewType {
        case home
        case game
        case garden
        case settings
    }
    
    init() {
        let documentsURL = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let journalURL = documentsURL.appendingPathComponent("journal.json")
        self.journal = Journal(fileURL: journalURL)
        
        loadState()
    }
    
    private func loadState() {
        rings = journal.rings
        emblems = journal.emblems
        // Load games from documents directory
        loadGames()
    }
    
    private func loadGames() {
        let documentsURL = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let gamesURL = documentsURL.appendingPathComponent("games")
        
        guard let gameFiles = try? fileManager.contentsOfDirectory(at: gamesURL, includingPropertiesForKeys: nil) else {
            return
        }
        
        var loadedGames: [Game] = []
        for fileURL in gameFiles where fileURL.pathExtension == "md" || fileURL.pathExtension == "gen" || fileURL.pathExtension == "bin" {
            do {
                let rom = try Rom.read(from: fileURL)
                // Would need to load profile from JSON
                // For now, create a placeholder
                let profile = Profile(
                    id: "placeholder",
                    game: "sonic1",
                    title: rom.title,
                    headerVersion: rom.version,
                    gameMode: "0x00",
                    levelMode: "0x00",
                    titleCardFlag: "0x00",
                    specialStageMode: "0x00",
                    endingMode: "0x00",
                    zone: "0x00",
                    act: "0x00",
                    shownAct: "0x00",
                    restart: "0x00",
                    frameCounter: "0x00",
                    paused: "0x00",
                    fadesFirst: false,
                    lives: "0x00",
                    lastCheckpoint: "0x00",
                    rings: "0x00",
                    timerMinute: "0x00",
                    timerSecond: "0x00",
                    scrollLock: "0x00",
                    startLives: 3,
                    acts: [],
                    firstAct: Act(
                        id: "sonic1:0:1",
                        name: "Green Hill Act 1",
                        zone: 0,
                        act: 1,
                        next: 0,
                        enemyCount: 10,
                        startX: 0,
                        endX: 1000,
                        checkpoints: [100, 500],
                        color: "#2E9E4F"
                    )
                )
                let game = Game(profile: profile, rom: rom, fileURL: fileURL)
                loadedGames.append(game)
            } catch {
                print("Failed to load ROM: \(error)")
            }
        }
        
        self.games = loadedGames
    }
    
    func addGame(from url: URL) {
        do {
            let rom = try Rom.read(from: url)
            let documentsURL = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
            let gamesURL = documentsURL.appendingPathComponent("games")
            
            try? fileManager.createDirectory(at: gamesURL, withIntermediateDirectories: true)
            
            let destinationURL = gamesURL.appendingPathComponent("game-\(rom.sha1).md")
            try rom.bytes.write(to: destinationURL)
            
            loadGames()
        } catch {
            print("Failed to add game: \(error)")
        }
    }
    
    func startRandomLevel() {
        guard !games.isEmpty else { return }
        currentView = .game
    }
    
    func startLevel(_ act: Act) {
        currentView = .game
    }
    
    func openGarden() {
        currentView = .garden
    }
    
    func returnToHome() {
        currentView = .home
    }
}
