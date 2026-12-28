import SwiftUI
import CoreGraphics
import CoreFoundation
import UIKit

struct EmulatorPlayerView: View {
    let game: GameROM
    @Environment(\.dismiss) private var dismiss
    @State private var started = false
    @State private var isPaused = false
    @State private var error: String?

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.035, green: 0.16, blue: 0.10), Color(red: 0.015, green: 0.055, blue: 0.04)], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    Button { dismiss() } label: { Label("HOME", systemImage: "chevron.left").font(.system(size: 11, weight: .black)) }
                    Spacer()
                    Text("EMERALD GARDEN").font(.system(size: 12, weight: .black)).tracking(1.2)
                    Spacer()
                    Circle().fill(started ? .green : .orange).frame(width: 8, height: 8)
                }.foregroundStyle(.white).padding(.horizontal, 22).padding(.vertical, 16)

                VStack(spacing: 0) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 19).fill(Color(white: 0.12))
                        RoundedRectangle(cornerRadius: 14).fill(.black).padding(7)
                        Group {
                            if started {
                                EmulatorFrameView(paused: isPaused)
                                    .aspectRatio(4/3, contentMode: .fit)
                                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                                    .background(.black)
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                                    .padding(12)
                            } else if let error {
                                ContentUnavailableView("GAME COULD NOT START", systemImage: "exclamationmark.triangle", description: Text(error)).foregroundStyle(.white)
                            } else {
                                ProgressView("STARTING ORIGINAL GAME…").tint(.green).foregroundStyle(.white)
                            }
                        }
                    }
                    .aspectRatio(1.42, contentMode: .fit)
                    .overlay(RoundedRectangle(cornerRadius: 19).stroke(.white.opacity(0.55), lineWidth: 3))
                    .shadow(color: .black.opacity(0.35), radius: 16, y: 10)

                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(game.title.uppercased()).font(.system(size: 12, weight: .black))
                            Text("ORIGINAL GAMEPLAY").font(.system(size: 8, weight: .bold)).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button {
                            isPaused.toggle()
                            sonic_emulator_set_paused(isPaused)
                        } label: {
                            Label(isPaused ? "RESUME" : "PAUSE", systemImage: isPaused ? "play.fill" : "pause.fill")
                                .font(.system(size: 8, weight: .black))
                                .padding(.horizontal, 10).frame(height: 30)
                                .background(.black.opacity(0.12), in: Capsule())
                        }.buttonStyle(.plain)
                    }.foregroundStyle(.white).padding(.horizontal, 8).padding(.top, 12)

                    Spacer(minLength: 10)
                    HStack(alignment: .center, spacing: 24) {
                        dpad
                        Spacer()
                        HStack(spacing: 12) { control("B", 0, .orange); control("A", 8, .red) }
                    }.padding(.horizontal, 24)
                    HStack(spacing: 18) {
                        control("SELECT", 2, .gray, wide: true)
                        control("START", 3, .gray, wide: true)
                    }.padding(.top, 16).padding(.bottom, 24)
                }
                .padding(18)
                .background(LinearGradient(colors: [Color(white: 0.94), Color(white: 0.72)], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 30))
                .overlay(RoundedRectangle(cornerRadius: 30).stroke(.black.opacity(0.25), lineWidth: 2))
                .shadow(color: .black.opacity(0.28), radius: 22, y: 14)
                .padding(.horizontal, 16)
                Spacer(minLength: 12)
            }
        }
        .task {
            isPaused = false
            sonic_emulator_set_paused(false)
            started = sonic_emulator_start(game.fileURL.path)
            if !started { error = "This file could not be loaded by the current Mega Drive / Genesis emulator core." }
        }
        .onDisappear { sonic_emulator_set_paused(false); sonic_emulator_shutdown() }
        .preferredColorScheme(.dark)
    }

    private var dpad: some View {
        VStack(spacing: 0) {
            control("▲", 4, .black)
            HStack(spacing: 0) { control("◀", 6, .black); control("▼", 5, .black); control("▶", 7, .black) }
        }
    }

    private func control(_ title: String, _ id: UInt32, _ color: Color, wide: Bool = false) -> some View {
        Text(title).font(.system(size: wide ? 8 : 13, weight: .black))
            .foregroundStyle(.white)
            .frame(width: wide ? 64 : 43, height: 43)
            .background(color, in: Capsule())
            .overlay(Capsule().stroke(.white.opacity(0.28), lineWidth: 1))
            .shadow(color: .black.opacity(0.25), radius: 3, y: 2)
            .gesture(DragGesture(minimumDistance: 0).onChanged { _ in sonic_emulator_set_button(id, true) }.onEnded { _ in sonic_emulator_set_button(id, false) })
    }
}

private struct EmulatorFrameView: View {
    let paused: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: paused)) { _ in
            let _ = paused ? () : sonic_emulator_run_frame()
            if let image = currentImage() {
                Image(uiImage: image).resizable().interpolation(.none).scaledToFit()
                    .overlay {
                        if paused {
                            Label("PAUSED", systemImage: "pause.fill")
                                .font(.system(size: 12, weight: .black))
                                .padding(.horizontal, 14).padding(.vertical, 9)
                                .background(.black.opacity(0.72), in: Capsule())
                                .foregroundStyle(.white)
                        }
                    }
            } else {
                Color.black
            }
        }
    }

    private func currentImage() -> UIImage? {
        let width = Int(sonic_emulator_frame_width())
        let height = Int(sonic_emulator_frame_height())
        guard width > 0, height > 0, let pointer = sonic_emulator_framebuffer() else { return nil }
        let bytes = Data(bytes: pointer, count: 512 * height * MemoryLayout<UInt32>.size)
        guard let provider = CGDataProvider(data: bytes as CFData),
              let cgImage = CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: 512 * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipFirst.rawValue), provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent) else { return nil }
        return UIImage(cgImage: cgImage)
    }
}
