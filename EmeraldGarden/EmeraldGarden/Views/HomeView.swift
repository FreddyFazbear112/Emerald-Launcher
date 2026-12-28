import SwiftUI

enum Page {
    case home
    case levels
    case files
    case settings
    case credits
}

struct HomeView: View {
    @EnvironmentObject var appManager: AppManager
    @State private var currentPage: Page = .home
    @State private var showingFilePicker = false
    
    var body: some View {
        ZStack {
            Color(UIColor.systemBackground)
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                header
                
                if currentPage == .home {
                    homeContent
                } else if currentPage == .levels {
                    levelsContent
                } else if currentPage == .files {
                    filesContent
                } else if currentPage == .settings {
                    settingsContent
                }
            }
            .onAppear {
                // Sync with app manager
            }
            }
        }
        .sheet(isPresented: $showingFilePicker) {
            DocumentPicker { url in
                appManager.addGame(from: url)
            }
        }
    }
    
    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("EMERALD")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundColor(.primary)
                Text("GARDEN")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundColor(.green)
            }
            
            Spacer()
            
            HStack(spacing: 16) {
                ringEmblemDisplay
            }
        }
        .padding()
        .background(Color(UIColor.secondarySystemBackground))
    }
    
    private var ringEmblemDisplay: some View {
        HStack(spacing: 12) {
            VStack(alignment: .trailing, spacing: 2) {
                Text("\(appManager.rings)")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.yellow)
                Text("\(appManager.emblems)")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.green)
            }
            Image(systemName: "gamecontroller.fill")
                .font(.system(size: 24))
                .foregroundColor(.green)
        }
    }
    
    private var homeContent: some View {
        VStack(spacing: 20) {
            Spacer()
            
            VStack(spacing: 16) {
                mainMenuButton(
                    icon: "shuffle",
                    title: "Random Level",
                    subtitle: appManager.games.isEmpty ? "Add a game first" : "Play a random level",
                    color: .red,
                    enabled: !appManager.games.isEmpty
                ) {
                    appManager.startRandomLevel()
                }
                
                mainMenuButton(
                    icon: "list.bullet",
                    title: "Level Select",
                    subtitle: appManager.games.isEmpty ? "Add a game first" : "Choose a specific level",
                    color: .blue,
                    enabled: !appManager.games.isEmpty
                ) {
                    currentPage = .levels
                }
                
                mainMenuButton(
                    icon: "leaf.fill",
                    title: "Chao Garden",
                    subtitle: appManager.hasDisc ? "Visit your chao" : "Add SA2B disc first",
                    color: .green,
                    enabled: appManager.hasDisc
                ) {
                    appManager.openGarden()
                }
                
                mainMenuButton(
                    icon: "gearshape.fill",
                    title: "Files and Settings",
                    subtitle: "Your games, the picture and the sound",
                    color: .purple,
                    enabled: true
                ) {
                    currentPage = .files
                }
            }
            .padding(.horizontal, 24)
            
            Spacer()
            
            socialLinks
        }
    }
    
    private func mainMenuButton(icon: String, title: String, subtitle: String, color: Color, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 16) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(color)
                        .frame(width: 60, height: 50)
                    
                    Image(systemName: icon)
                        .font(.system(size: 28))
                        .foregroundColor(.white)
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.primary)
                    
                    Text(subtitle)
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                }
                
                Spacer()
            }
            .padding()
            .background(Color(UIColor.secondarySystemBackground))
            .cornerRadius(12)
            .opacity(enabled ? 1.0 : 0.6)
        }
        .disabled(!enabled)
    }
    
    private var levelsContent: some View {
        VStack {
            HStack {
                Button("Back") {
                    currentPage = .home
                }
                .padding()
                
                Spacer()
                
                Text("Level Select")
                    .font(.title2)
                    .fontWeight(.bold)
                
                Spacer()
            }
            .padding()
            
            if appManager.games.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "gamecontroller")
                        .font(.system(size: 60))
                        .foregroundColor(.secondary)
                    
                    Text("No games added")
                        .font(.title3)
                        .foregroundColor(.secondary)
                    
                    Text("Add a Sonic game file to see levels here")
                        .font(.body)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
            } else {
                ScrollView {
                    VStack(spacing: 12) {
                        ForEach(appManager.games) { game in
                            GameCard(game: game)
                        }
                    }
                    .padding()
                }
            }
        }
    }
    
    private var filesContent: some View {
        ScrollView {
            VStack(spacing: 20) {
                filesSection(
                    title: "Sonic Games",
                    subtitle: "\(appManager.games.count) added",
                    buttonTitle: "Add Game File",
                    color: .green
                ) {
                    showingFilePicker = true
                }
                
                filesSection(
                    title: "SA2B Disc",
                    subtitle: appManager.hasDisc ? "Selected" : "Not selected",
                    buttonTitle: "Choose Disc",
                    color: .green
                ) {
                    showingFilePicker = true
                }
                
                filesSection(
                    title: "SA2B Save",
                    subtitle: "Optional",
                    buttonTitle: "Choose Save",
                    color: .green
                ) {
                    showingFilePicker = true
                }
                
                Button("Back to Home") {
                    currentPage = .home
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
        }
    }
    
    private func filesSection(title: String, subtitle: String, buttonTitle: String, color: Color, action: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(title)
                    .font(.title3)
                    .fontWeight(.bold)
                    .foregroundColor(color)
                
                Spacer()
                
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            Button(action: action) {
                Text(buttonTitle)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
        }
        .padding()
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(12)
    }
    
    private var settingsContent: some View {
        VStack {
            HStack {
                Button("Back") {
                    currentPage = .files
                }
                .padding()
                
                Spacer()
                
                Text("Settings")
                    .font(.title2)
                    .fontWeight(.bold)
                
                Spacer()
            }
            .padding()
            
            Text("Settings coming soon")
                .foregroundColor(.secondary)
        }
    }
    
    private var socialLinks: some View {
        HStack(spacing: 20) {
            LinkButton(icon: "play.rectangle.fill", title: "YouTube")
            LinkButton(icon: "bubble.left.fill", title: "Discord")
            LinkButton(icon: "heart.fill", title: "Patreon")
        }
        .padding(.bottom, 20)
    }
}

struct GameCard: View {
    let game: Game
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(game.profile.title)
                    .font(.headline)
                Text(game.rom.version)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            Image(systemName: "checkmark.circle.fill")
                .foregroundColor(.green)
        }
        .padding()
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(8)
    }
}

struct LinkButton: View {
    let icon: String
    let title: String
    
    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 24))
            Text(title)
                .font(.caption)
        }
        .foregroundColor(.secondary)
    }
}

struct DocumentPicker: UIViewControllerRepresentable {
    let onPick: (URL) -> Void
    
    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.item], asCopy: true)
        picker.delegate = context.coordinator
        return picker
    }
    
    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(onPick: onPick)
    }
    
    class Coordinator: NSObject, UIDocumentPickerDelegate {
        let onPick: (URL) -> Void
        
        init(onPick: @escaping (URL) -> Void) {
            self.onPick = onPick
        }
        
        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            if let url = urls.first {
                onPick(url)
            }
        }
    }
}

#Preview {
    HomeView()
}
