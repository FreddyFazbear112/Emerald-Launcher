import SwiftUI
import UniformTypeIdentifiers

struct HandheldView: View {
    @EnvironmentObject private var library: GameLibrary
    @State private var tab = 0
    @State private var importing = false
    @State private var showLevels = false
    @State private var showInventory = false
    @StateObject private var journal = EmeraldJournal()
    @State private var selectedROM: GameROM?
    @StateObject private var modCatalog = GardenModCatalog()
    @State private var showModHub = false
    @State private var importingMod = false
    @State private var modMessage: String?

    private let orange = Color(red: 1, green: 0.67, blue: 0.12)
    private let deepGreen = Color(red: 0.04, green: 0.39, blue: 0.22)

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.04, green: 0.43, blue: 0.24), Color(red: 0.02, green: 0.25, blue: 0.16)], startPoint: .topLeading, endPoint: .bottomTrailing).ignoresSafeArea()
            GeometryReader { geo in
                ZStack {
                    Circle().stroke(.black.opacity(0.10), lineWidth: 24).frame(width: geo.size.width * 1.1).offset(x: -geo.size.width * 0.25, y: -geo.size.height * 0.2)
                    Circle().stroke(.white.opacity(0.045), lineWidth: 55).frame(width: geo.size.width * 1.4).offset(x: geo.size.width * 0.45, y: geo.size.height * 0.4)
                }.clipped().ignoresSafeArea()
            }
            VStack(spacing: 12) {
                Spacer(minLength: 4)
                consoleBody
                HStack(spacing: 8) {
                    footerButton("GAMES", icon: "gamecontroller.fill", active: tab == 0) { tab = 0 }
                    footerButton("GARDEN", icon: "leaf.fill", active: tab == 1) { tab = 1 }
                    footerButton("LIBRARY", icon: "square.grid.2x2.fill", active: tab == 2) { tab = 2 }
                }.padding(.horizontal, 22)
                Spacer(minLength: 4)
            }.padding(.horizontal, 12)
        }
        .sheet(item: $selectedROM) { game in EmulatorPlayerView(game: game) }
        .sheet(isPresented: $showLevels) { levelPicker }
        .sheet(isPresented: $showInventory) { EmeraldInventoryView(journal: journal) }
        .sheet(isPresented: $showModHub) { ModHubView(catalog: modCatalog, importing: $importingMod) }
        .fileImporter(isPresented: $importingMod, allowedContentTypes: [.folder], allowsMultipleSelection: false) { result in
            do { if let folder = try result.get().first { try modCatalog.installMod(from: folder) } }
            catch { modMessage = error.localizedDescription }
        }
        .alert("Mod Hub", isPresented: Binding(get: { modMessage != nil }, set: { if !$0 { modMessage = nil } })) {
            Button("OK", role: .cancel) { modMessage = nil }
        } message: { Text(modMessage ?? "") }
        .fileImporter(isPresented: $importing, allowedContentTypes: GameLibrary.romContentTypes, allowsMultipleSelection: false) { result in
            do { if let url = try result.get().first { try library.importROM(url) } }
            catch { library.importError = error.localizedDescription }
        }
        .alert("Import failed", isPresented: Binding(get: { library.importError != nil }, set: { if !$0 { library.importError = nil } })) {
            Button("OK", role: .cancel) { library.importError = nil }
        } message: { Text(library.importError ?? "") }
        .preferredColorScheme(.dark)
    }

    private func footerButton(_ title: String, icon: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.system(size: 9, weight: .black))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .foregroundStyle(active ? .black : .white)
                .background(active ? Color.white : Color.black.opacity(0.20), in: Capsule())
                .overlay(Capsule().stroke(.white.opacity(active ? 0.8 : 0.22), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
    private var consoleBody: some View {
        VStack(spacing: 0) {
            topScreen
                .padding(8)
                .background(Color(red: 0.10, green: 0.10, blue: 0.11), in: RoundedRectangle(cornerRadius: 20))
                .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.white.opacity(0.6), lineWidth: 3))
                .rotationEffect(.degrees(-2))
                .padding(.horizontal, 22)
                .padding(.bottom, -2)
            Capsule().fill(LinearGradient(colors: [.white, Color(white: 0.67), .white], startPoint: .top, endPoint: .bottom))
                .frame(height: 22).overlay(Capsule().stroke(.black.opacity(0.18), lineWidth: 1))
            bottomDeck
                .padding(14)
                .background(LinearGradient(colors: [Color(white: 0.93), Color(white: 0.72)], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 24))
                .overlay(RoundedRectangle(cornerRadius: 24).stroke(.black.opacity(0.22), lineWidth: 2))
                .shadow(color: .black.opacity(0.25), radius: 16, y: 12)
                .padding(.horizontal, 10)
        }
    }

    private var topScreen: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 1, green: 0.76, blue: 0.22), orange], startPoint: .topLeading, endPoint: .bottomTrailing)
            if tab == 2 {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("GAME LIBRARY").font(.system(size: 10, weight: .black)).tracking(1)
                        Spacer()
                        Button { importing = true } label: {
                            Label("IMPORT GAME", systemImage: "plus").font(.system(size: 8, weight: .black))
                                .padding(6).background(.black.opacity(0.75), in: Capsule())
                        }.buttonStyle(.plain)
                    }
                    if library.games.isEmpty {
                        Spacer()
                        Text("NO GAMES YET").font(.system(size: 12, weight: .black))
                        Text("Import your own Genesis game or Sonic Adventure 2: Battle disc image.").font(.system(size: 8, weight: .medium))
                        Spacer()
                    } else {
                        ScrollView {
                            VStack(spacing: 5) {
                                ForEach(library.games) { game in
                                    HStack(spacing: 8) {
                                        Image(systemName: game.gameSystem == .gameCube ? "leaf.fill" : (game.gameSystem == .sonic1Forever ? "sparkles.tv" : "gamecontroller.fill"))
                                            .font(.system(size: 14))
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(game.title).font(.system(size: 9, weight: .black)).lineLimit(1)
                                            Text(game.gameSystem.displayName).font(.system(size: 7, weight: .heavy)).opacity(0.9)
                                            Text(game.filename).font(.system(size: 7, weight: .medium)).opacity(0.65).lineLimit(1)
                                        }
                                        Spacer()
                                        if game.gameSystem == .genesis {
                                            Button { selectedROM = game } label: {
                                                Image(systemName: "play.fill").font(.system(size: 9)).padding(8)
                                                    .background(.green, in: Circle())
                                            }.buttonStyle(.plain)
                                        } else if game.gameSystem == .sonic1Forever {
                                            Text("RSDK DATA").font(.system(size: 6, weight: .black))
                                                .padding(6).background(.purple.opacity(0.85), in: Capsule())
                                        } else {
                                            Text("CHAO GARDEN").font(.system(size: 6, weight: .black))
                                                .padding(6).background(.blue.opacity(0.8), in: Capsule())
                                        }
                                    }.foregroundStyle(.white).padding(7).background(.black.opacity(0.72), in: RoundedRectangle(cornerRadius: 7))
                                }
                            }
                        }
                    }
                    Text("USER-IMPORTED GAME FILES ONLY").font(.system(size: 7, weight: .bold)).opacity(0.65)
                }.foregroundStyle(.white).padding(10)
            } else if tab == 1 {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("CHAO GARDEN").font(.system(size: 11, weight: .black)).tracking(1)
                        Spacer()
                        Image(systemName: "leaf.fill").font(.system(size: 18))
                    }
                    Text("POWERED BY SONIC ADVENTURE 2: BATTLE")
                        .font(.system(size: 7, weight: .heavy)).opacity(0.82)
                    Spacer(minLength: 2)
                    if let gardenDisc = library.games.first(where: { $0.gameSystem == .gameCube }) {
                        Text("SA2: BATTLE DISC IMPORTED").font(.system(size: 9, weight: .black))
                        Text(gardenDisc.filename).font(.system(size: 7, weight: .medium)).lineLimit(1)
                        Text("DOLPHIN CORE LINKED • GAME BOOT BRIDGE IN PROGRESS")
                            .font(.system(size: 6, weight: .bold)).opacity(0.78)
                    } else {
                        Text("YOUR CHAO WORLD STARTS WITH SA2: BATTLE")
                            .font(.system(size: 9, weight: .black))
                        Text("Import your own Sonic Adventure 2: Battle (USA) GameCube disc image in Library.")
                            .font(.system(size: 8, weight: .medium))
                        Button { tab = 2; importing = true } label: {
                            Label("IMPORT SA2: BATTLE", systemImage: "plus")
                                .font(.system(size: 8, weight: .black))
                                .padding(.horizontal, 10).padding(.vertical, 7)
                                .background(.black.opacity(0.78), in: Capsule())
                        }.buttonStyle(.plain)
                    }
                    Spacer(minLength: 2)
                }.foregroundStyle(.white).padding(12)
            } else {
                GeometryReader { g in
                    ForEach(0..<7) { i in
                        Rectangle().fill(.white.opacity(0.08)).frame(width: 25).rotationEffect(.degrees(-22)).offset(x: CGFloat(i) * g.size.width / 6, y: 0)
                    }
                    Circle().stroke(.black.opacity(0.06), lineWidth: 24).frame(width: 180).offset(x: g.size.width * 0.52, y: 35)
                }.clipped()
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("EMERALD GARDEN").font(.system(size: 9, weight: .black)).tracking(1).foregroundStyle(.white)
                        Spacer()
                        Label("\(journal.ringTotal)", systemImage: "circle.fill").font(.system(size: 8, weight: .bold, design: .monospaced))
                        Label("\(journal.save.emblems)", systemImage: "rosette").font(.system(size: 8, weight: .bold, design: .monospaced))
                        Button { showInventory = true } label: {
                            Image(systemName: "backpack.fill").font(.system(size: 10, weight: .black))
                                .padding(5).background(.white.opacity(0.14), in: Circle())
                        }.buttonStyle(.plain)
                    }.padding(6).background(.black.opacity(0.82))
                    HStack(alignment: .center) {
                        Button { showLevels = true } label: {
                            HStack(spacing: 7) {
                                Image(systemName: "shuffle").font(.system(size: 12, weight: .black)).padding(7).background(Color.red)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("RANDOM LEVEL").font(.system(size: 9, weight: .black))
                                    Text("Pick from 51 levels or choose one").font(.system(size: 7, weight: .medium))
                                }
                                Spacer()
                            }.foregroundStyle(.white).background(.black.opacity(0.75))
                        }.buttonStyle(.plain)
                        Spacer(minLength: 2)
                        Image(systemName: "leaf.circle.fill").symbolRenderingMode(.palette).foregroundStyle(.white, .green)
                            .font(.system(size: 67)).shadow(color: .black.opacity(0.2), radius: 4, y: 2)
                    }
                    HStack(spacing: 6) {
                        Button { showLevels = true } label: { Label("LEVELS", systemImage: "square.grid.2x2.fill") }
                        Button { showModHub = true } label: { Label("MOD HUB", systemImage: "puzzlepiece.extension.fill") }
                    }.font(.system(size: 8, weight: .black)).buttonStyle(.borderedProminent).tint(.black.opacity(0.78))
                }.foregroundStyle(.white).padding(10)
            }
        }.aspectRatio(1.78, contentMode: .fit).clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var bottomDeck: some View {
        VStack(spacing: 8) {
            HStack(alignment: .center) {
                dpad
                Spacer()
                ZStack {
                    RoundedRectangle(cornerRadius: 9).fill(Color(red: 0.12, green: 0.42, blue: 0.28)).frame(width: 142, height: 74)
                    VStack(spacing: 5) {
                        Text(tab == 0 ? "EMERALD HILL" : "CHAO WORLD").font(.system(size: 8, weight: .black)).foregroundStyle(.white)
                        HStack(spacing: 4) {
                            Circle().fill(.cyan).frame(width: 22, height: 22)
                            Text(tab == 0 ? "TAP RANDOM LEVEL" : "VISIT YOUR CHAO").font(.system(size: 7, weight: .heavy)).foregroundStyle(.white)
                        }
                        Text("TOUCH SCREEN").font(.system(size: 6, weight: .bold)).foregroundStyle(.white.opacity(0.55))
                    }
                }
                Spacer()
                faceButtons
            }
            HStack {
                Capsule().fill(.black.opacity(0.55)).frame(width: 26, height: 4)
                Spacer()
                Circle().fill(.black.opacity(0.6)).frame(width: 10, height: 10)
                Spacer()
                Capsule().fill(.black.opacity(0.55)).frame(width: 26, height: 4)
            }.padding(.horizontal, 22)
        }
    }

    private var dpad: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 4).fill(Color(white: 0.25)).frame(width: 23, height: 67)
            RoundedRectangle(cornerRadius: 4).fill(Color(white: 0.25)).frame(width: 67, height: 23)
            Image(systemName: "arrowtriangle.up.fill").font(.system(size: 7)).foregroundStyle(.black).offset(y: -15)
            Image(systemName: "arrowtriangle.down.fill").font(.system(size: 7)).foregroundStyle(.black).offset(y: 15)
            Image(systemName: "arrowtriangle.left.fill").font(.system(size: 7)).foregroundStyle(.black).offset(x: -15)
            Image(systemName: "arrowtriangle.right.fill").font(.system(size: 7)).foregroundStyle(.black).offset(x: 15)
        }.frame(width: 70, height: 70)
    }

    private var faceButtons: some View {
        VStack(spacing: 5) {
            HStack(spacing: 5) { face("X", .blue); face("Y", .green) }
            HStack(spacing: 5) { face("A", .red); face("B", .orange) }
        }
    }
    private func face(_ title: String, _ color: Color) -> some View {
        Text(title).font(.system(size: 9, weight: .black)).foregroundStyle(.white)
            .frame(width: 24, height: 24).background(color, in: Circle()).overlay(Circle().stroke(.black.opacity(0.3), lineWidth: 1))
            .shadow(color: .black.opacity(0.2), radius: 2, y: 2)
    }

    private var levelPicker: some View {
        NavigationStack {
            List {
                Section("YOUR GAME LIBRARY") {
                    if library.games.isEmpty {
                        ContentUnavailableView(
                            "No games imported",
                            systemImage: "gamecontroller",
                            description: Text("Import your own Genesis ROMs, Sonic 1 Forever Data.rsdk, or Sonic Adventure 2: Battle (USA) disc image from the Library tab.")
                        )
                    } else {
                        ForEach(library.games.filter { $0.gameSystem == .genesis }) { game in
                            Button {
                                showLevels = false
                                selectedROM = game
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: "gamecontroller.fill").foregroundStyle(.green)
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(game.title).font(.system(size: 13, weight: .bold))
                                        Text("Open original game in emulator").font(.system(size: 11)).foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right").foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
                Section("SONIC 1 FOREVER • RETRO ENGINE v4") {
                    let foreverData = library.games.filter { $0.gameSystem == .sonic1Forever }
                    if foreverData.isEmpty {
                        Text("Import your legally obtained Data.rsdk file from the Library tab. A Genesis ROM is not a substitute.")
                            .font(.system(size: 11)).foregroundStyle(.secondary)
                    } else {
                        ForEach(foreverData) { game in
                            HStack(spacing: 12) {
                                Image(systemName: "sparkles.tv").foregroundStyle(.purple)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(game.title).font(.system(size: 13, weight: .bold))
                                    Text("Data.rsdk • user-provided game data").font(.system(size: 10)).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text("RUNTIME INTEGRATION PENDING")
                                    .font(.system(size: 7, weight: .black)).foregroundStyle(.orange)
                            }
                        }
                    }
                }
                Section("CHAO GARDEN DISC") {
                    ForEach(library.games.filter { $0.gameSystem == .gameCube }) { game in
                        HStack(spacing: 12) {
                            Image(systemName: "leaf.fill").foregroundStyle(.cyan)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(game.title).font(.system(size: 13, weight: .bold))
                                Text("Sonic Adventure 2: Battle • GameCube").font(.system(size: 11)).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text("DOLPHIN").font(.system(size: 8, weight: .black)).foregroundStyle(.secondary)
                        }
                    }
                    if library.games.allSatisfy({ $0.gameSystem != .gameCube }) {
                        Text("Import your own SA2: Battle (USA) disc image in Library to add the Chao Garden game source.")
                            .font(.system(size: 11)).foregroundStyle(.secondary)
                    }
                }
                Section("MODDED LEVELS • AUTOMATICALLY REGISTERED") {
                    let levels = modCatalog.enabledMods.flatMap { mod in mod.levels.map { GardenRegisteredLevel(mod: mod, level: $0) } }
                    let sourceGames = Array(Set(levels.map { $0.level.game })).sorted()
                    if levels.isEmpty {
                        Text("Install a compatible level mod in MOD HUB. Its manifest adds levels under their source game, with acts nested inside each level.")
                            .font(.system(size: 12)).foregroundStyle(.secondary)
                    } else {
                        ForEach(sourceGames, id: \\.self) { sourceGame in
                            DisclosureGroup {
                                ForEach(levels.filter { $0.level.game == sourceGame }) { item in
                                    DisclosureGroup {
                                        ForEach(item.level.acts, id: \\.self) { act in
                                            let actID = "\(item.mod.id)::\(item.level.id)::\(act)"
                                            let isSelected = journal.save.selectedActID == actID
                                            let isCleared = journal.save.clearedActIDs.contains(actID)
                                            Button {
                                                journal.select(gameID: item.level.game, levelID: item.level.id, actID: actID)
                                            } label: {
                                                HStack(spacing: 8) {
                                                    Image(systemName: isCleared ? "checkmark.circle.fill" : (isSelected ? "record.circle" : "circle"))
                                                        .foregroundStyle(isCleared ? Color.green : (isSelected ? Color.cyan : Color.secondary))
                                                    Text(act).font(.system(size: 11, weight: isSelected ? .bold : .medium))
                                                    Spacer()
                                                    if isSelected { Text("SELECTED").font(.system(size: 7, weight: .black)).foregroundStyle(.cyan) }
                                                }
                                            }.buttonStyle(.plain)
                                        }
                                    } label: {
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(item.level.title).font(.system(size: 12, weight: .bold))
                                            Text("\(item.level.acts.count) acts • \(item.mod.engine.uppercased())")
                                                .font(.system(size: 9)).foregroundStyle(.secondary)
                                            Text("Provided by \(item.mod.name)").font(.system(size: 8)).foregroundStyle(.tertiary)
                                        }
                                    }
                                }
                            } label: {
                                Label(sourceGame.uppercased(), systemImage: "gamecontroller.fill")
                                    .font(.system(size: 11, weight: .black))
                            }
                        }
                    }
                }
                Section("PROGRESSION JOURNAL") {
                    HStack {
                        Label("Acts cleared", systemImage: "flag.checkered")
                        Spacer()
                        Text("\(journal.save.clearedActIDs.count)").font(.system(.body, design: .monospaced).weight(.bold))
                    }
                    HStack {
                        Label("Levels completed", systemImage: "checkmark.seal")
                        Spacer()
                        Text("\(journal.save.completedLevelIDs.count)").font(.system(.body, design: .monospaced).weight(.bold))
                    }
                    Text("Level completion and act completion are stored separately. Your carried items, checkpoint state, rings and rewards are saved in the Emerald Journal.")
                        .font(.system(size: 10)).foregroundStyle(.secondary)
                    Button { showInventory = true } label: {
                        Label("OPEN EMERALD INVENTORY", systemImage: "backpack.fill")
                            .font(.system(size: 11, weight: .black))
                    }
                }
                Section("DIRECT ENGINE LAUNCHERS") {
                    ForEach(modCatalog.enabledMods.filter { $0.kind == "campaign" || $0.kind == "standalone" }) { mod in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack { Text(mod.name).font(.system(size: 13, weight: .bold)); Spacer(); Text("RUNTIME ADAPTER PENDING").font(.system(size: 8, weight: .black)).foregroundStyle(.orange) }
                            Text("\(mod.engine) • v\(mod.version)").font(.system(size: 10)).foregroundStyle(.secondary)
                        }
                    }
                    if modCatalog.enabledMods.allSatisfy({ $0.kind != "campaign" && $0.kind != "standalone" }) {
                        Text("Campaign and standalone mods can add their own launch buttons here.").font(.system(size: 11)).foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Choose a Game")
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Done") { showLevels = false } } }
        }
    }
}
