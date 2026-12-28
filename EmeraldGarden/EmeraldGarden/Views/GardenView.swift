import SwiftUI

struct GardenView: View {
    @State private var chaoList: ChaoList = ChaoList()
    @State private var currentChaoIndex: Int = 0
    @State private var showingNameEditor = false
    
    var body: some View {
        ZStack {
            Color.green
                .ignoresSafeArea()
                .overlay(
                    Text("Garden Emulator")
                        .font(.largeTitle)
                        .foregroundColor(.white)
                )
            
            // Chao stats overlay
            if let currentChao = chaoList.all.indices.contains(currentChaoIndex) ? chaoList.all[currentChaoIndex] : nil {
                chaoStatsOverlay(chao: currentChao)
            }
        }
        .sheet(isPresented: $showingNameEditor) {
            if let chao = chaoList.all.indices.contains(currentChaoIndex) ? chaoList.all[currentChaoIndex] : nil {
                NameEditorView(chao: chao) { newName in
                    // Update chao name
                    showingNameEditor = false
                }
            }
        }
    }
    
    private func chaoStatsOverlay(chao: Chao) -> some View {
        VStack {
            Spacer()
            
            VStack(spacing: 16) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(chao.name)
                            .font(.title2)
                            .fontWeight(.bold)
                        
                        Button("Rename") {
                            showingNameEditor = true
                        }
                        .font(.caption)
                    }
                    
                    Spacer()
                    
                    if let life = chao.life {
                        VStack(alignment: .trailing, spacing: 4) {
                            Text(life.stage.rawValue.capitalized)
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text("\(life.years) years")
                                .font(.headline)
                        }
                    }
                }
                .padding()
                .background(Color.black.opacity(0.8))
                .cornerRadius(12)
                
                // Stats
                VStack(spacing: 8) {
                    StatRow(stat: "Swim", value: chao.stats[.swim])
                    StatRow(stat: "Fly", value: chao.stats[.fly])
                    StatRow(stat: "Run", value: chao.stats[.run])
                    StatRow(stat: "Power", value: chao.stats[.power])
                    StatRow(stat: "Stamina", value: chao.stats[.stamina])
                }
                .padding()
                .background(Color.black.opacity(0.8))
                .cornerRadius(12)
                
                // Navigation
                HStack(spacing: 20) {
                    Button(action: { previousChao() }) {
                        Image(systemName: "chevron.left.circle.fill")
                            .font(.system(size: 32))
                    }
                    
                    Text("\(currentChaoIndex + 1) / \(chaoList.all.count)")
                        .font(.headline)
                    
                    Button(action: { nextChao() }) {
                        Image(systemName: "chevron.right.circle.fill")
                            .font(.system(size: 32))
                    }
                }
                .padding()
                .background(Color.black.opacity(0.8))
                .cornerRadius(12)
            }
            .padding()
        }
    }
    
    private func nextChao() {
        guard !chaoList.all.isEmpty else { return }
        currentChaoIndex = (currentChaoIndex + 1) % chaoList.all.count
    }
    
    private func previousChao() {
        guard !chaoList.all.isEmpty else { return }
        currentChaoIndex = (currentChaoIndex - 1 + chaoList.all.count) % chaoList.all.count
    }
}

struct StatRow: View {
    let stat: String
    let value: StatValue?
    
    var body: some View {
        HStack {
            Text(stat)
                .font(.body)
                .foregroundColor(.white)
                .frame(width: 80, alignment: .leading)
            
            if let value = value {
                HStack(spacing: 8) {
                    Text("L\(value.level)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    ProgressView(value: Float(value.progress), total: 100)
                        .frame(width: 100)
                    
                    Text(value.letter)
                        .font(.headline)
                        .foregroundColor(.yellow)
                }
            }
            
            Spacer()
        }
    }
}

struct NameEditorView: View {
    let chao: Chao
    let onSave: (String) -> Void
    
    @State private var newName: String
    @Environment(\.dismiss) private var dismiss
    
    init(chao: Chao, onSave: @escaping (String) -> Void) {
        self.chao = chao
        self.onSave = onSave
        self._newName = State(initialValue: chao.name)
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                Text("Rename Chao")
                    .font(.title2)
                    .fontWeight(.bold)
                
                TextField("Name", text: $newName)
                    .textFieldStyle(.roundedBorder)
                    .textInputAutocapitalization(.never)
                    .disableAutocorrection(true)
                    .maxLength(7)
                
                Text("Maximum 7 characters")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Spacer()
                
                HStack(spacing: 12) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .buttonStyle(.bordered)
                    
                    Button("Save") {
                        onSave(newName)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(newName.isEmpty || newName.count > 7)
                }
            }
            .padding()
            .navigationTitle("Rename")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

extension View {
    func maxLength(_ length: Int) -> some View {
        self.modifier(MaxLengthModifier(length: length))
    }
}

struct MaxLengthModifier: ViewModifier {
    let length: Int
    
    func body(content: Content) -> some View {
        content
            .onReceive(NotificationCenter.default.publisher(for: UITextField.textDidChangeNotification)) { _ in
                // This would need UIKit interop for proper implementation
            }
    }
}

#Preview {
    GardenView()
}
