import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "gamecontroller.fill")
                .font(.system(size: 60))
                .foregroundColor(.green)
            
            Text("Emerald Garden")
                .font(.largeTitle)
                .fontWeight(.bold)
            
            Text("Classic Sonic, with a garden to come home to.")
                .font(.body)
                .multilineTextAlignment(.center)
                .padding()
            
            VStack(spacing: 12) {
                Button(action: {}) {
                    Label("Random Level", systemImage: "shuffle")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                
                Button(action: {}) {
                    Label("Level Select", systemImage: "list.bullet")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                
                Button(action: {}) {
                    Label("Chao Garden", systemImage: "leaf.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
            .padding()
            
            Text("iOS Port - Proof of Concept")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
    }
}

#Preview {
    ContentView()
}
