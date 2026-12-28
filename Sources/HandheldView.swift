import SwiftUI
import UniformTypeIdentifiers

struct HandheldView: View {
    @EnvironmentObject private var library: GameLibrary
    @State private var tab = 0
    @State private var importing = false
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.025, green: 0.07, blue: 0.13), .black], startPoint: .topLeading, endPoint: .bottomTrailing).ignoresSafeArea()
            VStack(spacing: 18) {
                HStack { VStack(alignment: .leading, spacing: 2) { Text("SONIC").font(.system(size: 29, weight: .black, design: .rounded)).italic(); Text("HANDHELD SYSTEM").font(.system(size: 9, weight: .bold, design: .monospaced)).tracking(3).foregroundStyle(.cyan) }; Spacer(); Image(systemName: "gamecontroller.fill").font(.title2).foregroundStyle(.cyan).padding(12).background(.white.opacity(0.08), in: Circle()) }
                HStack(spacing: 8) { tabButton("GAMES", 0); tabButton("CHAO GARDEN", 1); tabButton("EXTRAS", 2) }
                Group { if tab == 0 { games } else if tab == 1 { ChaoGardenView() } else { extras } }.frame(maxWidth: .infinity, maxHeight: .infinity)
            }.padding(.horizontal, 18).padding(.top, 12)
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.data], allowsMultipleSelection: false) { result in do { if let url = try result.get().first { try library.importROM(url) } } catch { library.importError = error.localizedDescription } }
        .alert("Import failed", isPresented: Binding(get: { library.importError != nil }, set: { if !$0 { library.importError = nil } })) { Button("OK", role: .cancel) { library.importError = nil } } message: { Text(library.importError ?? "") }
    }
    private func tabButton(_ name: String, _ index: Int) -> some View { Button { withAnimation(.snappy) { tab = index } } label: { Text(name).font(.system(size: 10, weight: .heavy)).tracking(1).foregroundStyle(tab == index ? .black : .white.opacity(0.7)).frame(maxWidth: .infinity).padding(.vertical, 12).background(tab == index ? Color.cyan : .white.opacity(0.07), in: RoundedRectangle(cornerRadius: 11)) }.buttonStyle(.plain) }
    private var games: some View {
        ScrollView { VStack(alignment: .leading, spacing: 16) {
            HStack { VStack(alignment: .leading, spacing: 4) { Text("YOUR GAME COLLECTION").font(.system(size: 17, weight: .black, design: .rounded)); Text("\(library.games.count) IMPORTED GAMES").font(.system(size: 10, design: .monospaced)).foregroundStyle(.white.opacity(0.5)) }; Spacer(); Button { importing = true } label: { Label("IMPORT", systemImage: "plus").font(.system(size: 11, weight: .black)).padding(12).background(.cyan, in: Capsule()).foregroundStyle(.black) } }
            if library.games.isEmpty { VStack(spacing: 14) { Image(systemName: "rectangle.stack.badge.plus").font(.system(size: 38)).foregroundStyle(.cyan); Text("BUILD YOUR LIBRARY").font(.system(size: 15, weight: .black)); Text("Import a Sega Genesis ROM you own. Your games stay on this device.").font(.system(size: 12)).foregroundStyle(.white.opacity(0.6)).multilineTextAlignment(.center); Button("CHOOSE A ROM") { importing = true }.font(.system(size: 12, weight: .black)).padding(13).background(.cyan, in: Capsule()).foregroundStyle(.black) }.frame(maxWidth: .infinity).padding(.vertical, 48).background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 20)) }
            ForEach(library.games, id: \.id) { game in HStack(spacing: 14) { Image(systemName: "gamecontroller.fill").font(.title).foregroundStyle(.white).frame(width: 62, height: 62).background(LinearGradient(colors: [.blue, .cyan], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 12)); VStack(alignment: .leading, spacing: 5) { Text(game.title).font(.system(size: 14, weight: .bold)); Text(game.filename).font(.system(size: 10, design: .monospaced)).foregroundStyle(.white.opacity(0.5)); Text("SEGA GENESIS").font(.system(size: 8, weight: .heavy)).tracking(1.5).foregroundStyle(.cyan) }; Spacer(); Image(systemName: "chevron.right").foregroundStyle(.white.opacity(0.4)) }.padding(12).background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16)) }
            Text("ROM files are not included. Import only games you have the right to use.").font(.system(size: 10)).foregroundStyle(.white.opacity(0.35))
        } }
    }
    private var extras: some View { VStack(spacing: 12) { Text("SYSTEM SETTINGS").font(.system(size: 17, weight: .black)); Text("Display modes, frame-rate controls, controller mapping and save states will be connected to the emulation runtime.").font(.system(size: 12)).foregroundStyle(.white.opacity(0.55)).multilineTextAlignment(.center) }.padding(24) }
}
