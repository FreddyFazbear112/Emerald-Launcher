import SwiftUI

@main
struct SonicIOSApp: App {
    @StateObject private var library = GameLibrary()
    var body: some Scene {
        WindowGroup { HandheldView().environmentObject(library).preferredColorScheme(.dark) }
    }
}
