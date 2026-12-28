import SwiftUI

struct EmulatorPlayerView: View {
    let game: GameROM
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var emulator = EmulatorRuntime()

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                LinearGradient(colors: [Color(red: 0.035, green: 0.16, blue: 0.10), Color(red: 0.015, green: 0.055, blue: 0.04)], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 10) {
                        header
                        console
                    }
                    .frame(maxWidth: 520)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: geometry.size.height, alignment: .center)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                }
            }
        }
        .task { emulator.start(romPath: game.fileURL.path) }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active {
                emulator.saveMemory()
                emulator.setPaused(true)
            }
        }
        .onDisappear { emulator.stop() }
        .preferredColorScheme(.dark)
    }

    private var header: some View {
        HStack {
            Button { dismiss() } label: {
                Label("HOME", systemImage: "chevron.left")
                    .font(.system(size: 11, weight: .black))
            }
            Spacer()
            Text("EMERALD GARDEN")
                .font(.system(size: 12, weight: .black)).tracking(1.2)
            Spacer()
            Circle().fill(emulator.isStarted ? .green : .orange).frame(width: 8, height: 8)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
    }

    private var console: some View {
        VStack(spacing: 0) {
            ZStack {
                RoundedRectangle(cornerRadius: 19).fill(Color(white: 0.12))
                RoundedRectangle(cornerRadius: 14).fill(.black).padding(7)
                if let image = emulator.image {
                    Image(uiImage: image)
                        .resizable()
                        .interpolation(.none)
                        .scaledToFit()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(.black)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .padding(12)
                        .overlay {
                            if emulator.isPaused {
                                Label("PAUSED", systemImage: "pause.fill")
                                    .font(.system(size: 12, weight: .black))
                                    .padding(.horizontal, 14).padding(.vertical, 9)
                                    .background(.black.opacity(0.78), in: Capsule())
                                    .foregroundStyle(.white)
                            }
                        }
                } else if let error = emulator.errorMessage {
                    VStack(spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill").font(.system(size: 24))
                        Text("GAME COULD NOT START").font(.system(size: 11, weight: .black))
                        Text(error).font(.system(size: 9)).multilineTextAlignment(.center)
                    }
                    .foregroundStyle(.white).padding(24)
                } else {
                    VStack(spacing: 10) {
                        ProgressView().tint(.green)
                        Text("STARTING ORIGINAL GAME…").font(.system(size: 9, weight: .black))
                    }.foregroundStyle(.white)
                }
            }
            .aspectRatio(1.42, contentMode: .fit)
            .overlay(RoundedRectangle(cornerRadius: 19).stroke(.white.opacity(0.55), lineWidth: 3))
            .shadow(color: .black.opacity(0.35), radius: 16, y: 10)

            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(game.title.uppercased()).font(.system(size: 12, weight: .black))
                    Text("LIBRETRO • MEGA DRIVE / GENESIS").font(.system(size: 7, weight: .bold)).foregroundStyle(.black.opacity(0.55))
                }
                Spacer()
                Button {
                    emulator.setPaused(!emulator.isPaused)
                } label: {
                    Label(emulator.isPaused ? "RESUME" : "PAUSE", systemImage: emulator.isPaused ? "play.fill" : "pause.fill")
                        .font(.system(size: 8, weight: .black))
                        .padding(.horizontal, 11).frame(height: 32)
                        .background(.black.opacity(0.12), in: Capsule())
                }
                .buttonStyle(.plain)
                .disabled(!emulator.isStarted)
            }
            .foregroundStyle(.black)
            .padding(.horizontal, 9).padding(.top, 12)

            Spacer(minLength: 8)
            HStack(alignment: .center) {
                dpad
                Spacer(minLength: 12)
                HStack(spacing: 12) {
                    control("B", 0, .orange)
                    control("A", 8, .red)
                }
            }
            .padding(.horizontal, 20).padding(.top, 12)

            HStack(spacing: 18) {
                control("SELECT", 2, .gray, wide: true)
                control("START", 3, .gray, wide: true)
            }
            .padding(.top, 13).padding(.bottom, 15)
        }
        .padding(14)
        .background(
            LinearGradient(colors: [Color(white: 0.96), Color(white: 0.70)], startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 28)
        )
        .overlay(RoundedRectangle(cornerRadius: 28).stroke(.black.opacity(0.25), lineWidth: 2))
        .shadow(color: .black.opacity(0.28), radius: 22, y: 14)
    }

    private var dpad: some View {
        VStack(spacing: 0) {
            control("▲", 4, .black)
            HStack(spacing: 0) {
                control("◀", 6, .black)
                control("▼", 5, .black)
                control("▶", 7, .black)
            }
        }
    }

    private func control(_ title: String, _ id: UInt32, _ color: Color, wide: Bool = false) -> some View {
        Text(title)
            .font(.system(size: wide ? 8 : 13, weight: .black))
            .foregroundStyle(.white)
            .frame(width: wide ? 66 : 43, height: 43)
            .background(color, in: Capsule())
            .overlay(Capsule().stroke(.white.opacity(0.28), lineWidth: 1))
            .shadow(color: .black.opacity(0.25), radius: 3, y: 2)
            .contentShape(Capsule())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in emulator.setButton(id, pressed: true) }
                    .onEnded { _ in emulator.setButton(id, pressed: false) }
            )
            .opacity(emulator.isStarted ? 1 : 0.55)
    }
}
