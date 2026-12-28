import SwiftUI

struct GameView: View {
    let act: Act?
    @State private var items: [Slot] = []
    @State private var rings: Int = 0
    @State private var time: String = "0:00"
    @State private var showingOptions = false
    
    var body: some View {
        ZStack {
            Color.black
                .ignoresSafeArea()
            
            VStack {
                // Game would render here via emulator
                Color.blue
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .overlay(
                        Text("Game Emulator")
                            .font(.largeTitle)
                            .foregroundColor(.white)
                    )
                
                // Item slots
                if !items.isEmpty {
                    itemSlots
                }
            }
            
            // Options button
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    Button(action: { showingOptions = true }) {
                        Image(systemName: "ellipsis.circle")
                            .font(.system(size: 32))
                            .foregroundColor(.white)
                            .padding()
                    }
                }
            }
        }
        .sheet(isPresented: $showingOptions) {
            GameOptionsView(
                items: items,
                rings: rings,
                time: time,
                onDismiss: { showingOptions = false }
            )
        }
    }
    
    private var itemSlots: some View {
        HStack(spacing: 8) {
            ForEach(Array(items.enumerated()), id: \.offset) { index, slot in
                ItemSlotView(slot: slot, index: index)
            }
        }
        .padding()
        .background(Color.black.opacity(0.8))
        .cornerRadius(12)
        .padding()
    }
}

struct ItemSlotView: View {
    let slot: Slot
    let index: Int
    
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8)
                .fill(slot.banked ? Color.green.opacity(0.3) : Color.gray.opacity(0.3))
                .stroke(slot.locked ? Color.orange : Color.clear, lineWidth: 2)
                .frame(width: 50, height: 50)
            
            VStack(spacing: 2) {
                Image(systemName: slot.item.type == .animal ? "pawprint.fill" : "diamond.fill")
                    .font(.system(size: 20))
                    .foregroundColor(slot.item.type == .animal ? .brown : .purple)
                
                Text(slot.item.name.prefix(3))
                    .font(.caption2)
                    .foregroundColor(.white)
            }
        }
    }
}

struct GameOptionsView: View {
    let items: [Slot]
    let rings: Int
    let time: String
    let onDismiss: () -> Void
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Rings")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("\(rings)")
                            .font(.title2)
                            .fontWeight(.bold)
                    }
                    
                    Spacer()
                    
                    VStack(alignment: .trailing, spacing: 4) {
                        Text("Time")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(time)
                            .font(.title2)
                            .fontWeight(.bold)
                    }
                }
                .padding()
                .background(Color(UIColor.secondarySystemBackground))
                .cornerRadius(12)
                
                Divider()
                
                Text("Items: \(items.count)")
                    .font(.headline)
                
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 60))], spacing: 12) {
                    ForEach(Array(items.enumerated()), id: \.offset) { index, slot in
                        ItemSlotView(slot: slot, index: index)
                    }
                }
                
                Divider()
                
                VStack(spacing: 12) {
                    Text("Cheats")
                        .font(.headline)
                    
                    Toggle("Invincible Sonic", isOn: .constant(false))
                        .disabled(true)
                }
                
                Spacer()
                
                Button("Resume") {
                    onDismiss()
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
            .navigationTitle("Options")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

#Preview {
    GameView(act: nil)
}
