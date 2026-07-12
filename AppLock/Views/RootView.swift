import SwiftUI

struct RootView: View {
    @EnvironmentObject private var game: GameEngine
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        TabView {
            HomeView()
                .tabItem { Label("ホーム", systemImage: "house.fill") }
            WakeView()
                .tabItem { Label("あさ", systemImage: "sunrise.fill") }
            StatsView()
                .tabItem { Label("きろく", systemImage: "chart.bar.fill") }
            BadgesView()
                .tabItem { Label("バッジ", systemImage: "rosette") }
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                game.refreshAuthorization()
                game.reconcile()
            }
        }
        .sheet(item: $game.pendingReward) { reward in
            CelebrationView(reward: reward)
        }
        .sheet(item: $game.pendingWakeReward) { reward in
            WakeCelebrationView(reward: reward)
        }
        .task {
            game.refreshAuthorization()
            game.reconcile()
        }
    }
}
