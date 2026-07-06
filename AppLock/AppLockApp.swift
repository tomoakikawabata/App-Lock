import SwiftUI

@main
struct AppLockApp: App {
    @StateObject private var game = GameEngine()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(game)
        }
    }
}
