import SwiftUI
import CoreGraphics
import UIKit

struct EmulatorPlayerView: View {
    let game: GameROM
    @Environment(\.dismiss) private var dismiss
    @State private var started = false
    @State private var error: String?

    var body: some View {
        VStack(spacing: 18) {
            HStack {
                Button("DONE") { dismiss() }.font(.system(size: 12, weight: .black))
                Spacer()
                Text(game.title.uppercased()).font(.system(size: 13, weight: .black)).lineLimit(1)
                Spacer()
                Circle().fill(started ? .green : .orange).frame(width: 8, height: 8)
            }.padding(.horizontal)
            if started {
                EmulatorFrameView()
                    .aspectRatio(4/3, contentMode: .fit)
                    .background(.black)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .padding(.horizontal)
                HStack(spacing: 24) {
                    VStack(spacing: 12) {
                        control("arrowtriangle.up.fill", .up)
                        HStack(spacing: 16) { control("arrowtriangle.left.fill", .left); control("arrowtriangle.right.fill", .right) }
                        control("arrowtriangle.down.fill", .down)
                    }
                    Spacer()
                    HStack(spacing: 12) { control("A", .a); control("B", .b) }
                }.padding(.horizontal, 28)
                HStack { control("START", .start); control("MODE", .mode) }.padding(.bottom, 20)
            } else if let error {
                ContentUnavailableView("Unable to start game", systemImage: "exclamationmark.triangle", description: Text(error))
            } else {
                ProgressView("Starting emulator…").task {
                    started = sonic_emulator_start(game.fileURL.path)
                    if !started { error = "This ROM could not be loaded by the embedded Mega Drive core." }
                }
            }
        }
        .background(Color(red: 0.025, green: 0.035, blue: 0.06).ignoresSafeArea())
        .preferredColorScheme(.dark)
        .onDisappear { sonic_emulator_shutdown() }
    }

    private enum Pad: UInt32 { case up = 4, down = 5, left = 6, right = 7, a = 8, b = 0, start = 3, mode = 2 }
    private func control(_ title: String, _ pad: Pad) -> some View {
        Button {} label: {
            Text(title).font(.system(size: 12, weight: .black)).foregroundStyle(.white)
                .frame(width: title.count > 1 ? 64 : 48, height: 48)
                .background(.white.opacity(0.16), in: Circle())
        }
        .simultaneousGesture(DragGesture(minimumDistance: 0).onChanged { _ in sonic_emulator_set_button(pad.rawValue, true) }.onEnded { _ in sonic_emulator_set_button(pad.rawValue, false) })
    }
}

private struct EmulatorFrameView: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: false)) { _ in
            let _ = sonic_emulator_run_frame()
            if let image = currentImage() {
                Image(uiImage: image).resizable().interpolation(.none).scaledToFit()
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
