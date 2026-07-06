import SwiftUI
import FamilyControls

struct HomeView: View {
    @EnvironmentObject private var game: GameEngine
    @State private var showSetup = false
    @State private var showSettings = false
    @State private var showCancelAlert = false

    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    PetCard()

                    HStack(spacing: 12) {
                        StatChip(emoji: "🔥", value: "\(game.state.currentStreak())", label: "連続日数")
                        StatChip(emoji: "🪙", value: "\(game.state.coins)", label: "コイン")
                        StatChip(emoji: "⭐️", value: "Lv.\(game.state.level)", label: "レベル")
                    }

                    DailyGoalCard()

                    if !game.isAuthorized {
                        AuthorizationCard()
                    } else if let session = game.activeSession {
                        ActiveLockCard(session: session, showCancelAlert: $showCancelAlert)
                    } else {
                        StartLockButton { showSetup = true }
                    }
                }
                .padding()
            }
            .background(
                LinearGradient(
                    colors: [Color.accentColor.opacity(0.12), Color(uiColor: .systemBackground)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
            )
            .navigationTitle("アプリロック")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                }
            }
            .sheet(isPresented: $showSetup) { LockSetupView() }
            .sheet(isPresented: $showSettings) { SettingsView() }
            .alert("ロックを解除しますか?", isPresented: $showCancelAlert) {
                Button("ロックを続ける", role: .cancel) {}
                Button("解除する(報酬なし)", role: .destructive) { game.cancelLock() }
            } message: {
                Text("いま解除すると、このセッションのコインとXPはもらえません。\(game.state.petName)はちょっとさみしそう…")
            }
            .onReceive(timer) { _ in
                if game.activeSession != nil {
                    game.reconcile()
                }
            }
        }
    }
}
