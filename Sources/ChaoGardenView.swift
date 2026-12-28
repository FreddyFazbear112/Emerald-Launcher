import SwiftUI

struct ChaoGardenView: View {
    @AppStorage("chao.happiness") private var happiness = 62.0
    @AppStorage("chao.stamina") private var stamina = 48.0
    @AppStorage("chao.intelligence") private var intelligence = 25.0
    @AppStorage("chao.rings") private var rings = 120
    @State private var message = "Your Chao is waiting for you."
    var body: some View {
        ScrollView { VStack(spacing: 16) {
            ZStack {
                LinearGradient(colors: [Color(red: 0.12, green: 0.48, blue: 0.43), Color(red: 0.08, green: 0.22, blue: 0.25)], startPoint: .top, endPoint: .bottom)
                GardenBackdrop()
                VStack { HStack { Label("EMERALD GARDEN", systemImage: "leaf.fill").font(.system(size: 10, weight: .black)).tracking(1); Spacer(); Text("RINGS \(rings)").font(.system(size: 10, weight: .bold, design: .monospaced)) }.padding(14); Spacer(); ChaoCreature(happy: happiness).frame(width: 120, height: 135); Text(message).font(.system(size: 11, weight: .semibold)).padding(9).background(.black.opacity(0.35), in: Capsule()).padding(.bottom, 12) }.foregroundStyle(.white)
            }.frame(height: 270).clipShape(RoundedRectangle(cornerRadius: 22))
            VStack(alignment: .leading, spacing: 14) { Text("CHAO STATUS").font(.system(size: 15, weight: .black)); stat("HAPPINESS", happiness, .pink); stat("STAMINA", stamina, .green); stat("INTELLIGENCE", intelligence, .cyan) }.padding(16).background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 18))
            HStack(spacing: 10) { action("PET", "hand.raised.fill") { happiness = min(100, happiness + 8); message = "Your Chao loves the attention!" }; action("FEED", "carrot.fill") { if rings >= 10 { rings -= 10; stamina = min(100, stamina + 12); happiness = min(100, happiness + 3); message = "A tasty snack! Your Chao feels stronger." } else { message = "You need 10 rings to feed your Chao." } }; action("TRAIN", "figure.run") { stamina = min(100, stamina + 4); intelligence = min(100, intelligence + 7); happiness = max(0, happiness - 2); message = "Training complete. Stats improved!" } }
        } }
    }
    private func stat(_ title: String, _ value: Double, _ color: Color) -> some View { VStack(spacing: 6) { HStack { Text(title).font(.system(size: 9, weight: .heavy)).tracking(1); Spacer(); Text("\(Int(value)) / 100").font(.system(size: 10, weight: .bold, design: .monospaced)) }; GeometryReader { p in ZStack(alignment: .leading) { Capsule().fill(.white.opacity(0.1)); Capsule().fill(color).frame(width: p.size.width * value / 100) } }.frame(height: 7) } }
    private func action(_ title: String, _ icon: String, _ run: @escaping () -> Void) -> some View { Button(action: run) { VStack(spacing: 8) { Image(systemName: icon).font(.system(size: 17)); Text(title).font(.system(size: 9, weight: .black)).tracking(1) }.foregroundStyle(.white).frame(maxWidth: .infinity).padding(.vertical, 15).background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14)) }.buttonStyle(.plain) }
}
private struct ChaoCreature: View {
    let happy: Double
    var body: some View { ZStack { Ellipse().fill(.black.opacity(0.2)).frame(width: 72, height: 15).offset(y: 49); Ellipse().fill(Color(red: 0.42, green: 0.83, blue: 1)).frame(width: 78, height: 83).offset(y: 13); Circle().fill(Color(red: 0.35, green: 0.77, blue: 1)).frame(width: 24, height: 24).offset(y: -35); Capsule().fill(.white).frame(width: 9, height: 15).offset(x: -12, y: 7); Capsule().fill(.white).frame(width: 9, height: 15).offset(x: 12, y: 7); Circle().fill(.black).frame(width: 4, height: 8).offset(x: -12, y: 9); Circle().fill(.black).frame(width: 4, height: 8).offset(x: 12, y: 9); if happy > 75 { Image(systemName: "sparkles").foregroundStyle(.yellow).offset(x: 44, y: -45) } }.shadow(color: .black.opacity(0.15), radius: 8, y: 5) }
}
private struct GardenBackdrop: View { var body: some View { GeometryReader { p in ZStack { Circle().fill(.white.opacity(0.12)).frame(width: 90).offset(x: p.size.width * 0.3, y: -65); ForEach(0..<5) { i in Ellipse().fill(Color(red: 0.15, green: 0.36, blue: 0.31)).frame(width: 150, height: 55).offset(x: CGFloat(i - 2) * 90, y: 72 + CGFloat(i % 2) * 16) }; Rectangle().fill(Color(red: 0.22, green: 0.55, blue: 0.31)).frame(height: 75).frame(maxHeight: .infinity, alignment: .bottom) }.clipped() } } }
