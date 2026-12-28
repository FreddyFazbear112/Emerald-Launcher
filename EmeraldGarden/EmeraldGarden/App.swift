import SwiftUI

@main
struct EmeraldGardenApp: App {
    @StateObject private var appManager = AppManager()
    
    var body: some Scene {
        WindowGroup {
            MainView()
                .environmentObject(appManager)
        }
    }
}

struct MainView: View {
    @EnvironmentObject var appManager: AppManager
    
    var body: some View {
        switch appManager.currentView {
        case .home:
            HomeView()
        case .game:
            GameView(act: nil)
        case .garden:
            GardenView()
        case .settings:
            Text("Settings")
        }
    }
}
