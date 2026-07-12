import SwiftUI

/// 起床記録時のお祝い画面。報酬の内訳・レベルアップ・進化・新バッジを見せる。
struct WakeCelebrationView: View {
    @EnvironmentObject private var game: GameEngine
    @Environment(\.dismiss) private var dismiss
    let reward: WakeReward
    @State private var appeared = false

    var body: some View {
        VStack(spacing: 20) {
            Spacer()

            Text(reward.goalAchieved ? "🌅" : "☀️")
                .font(.system(size: 96))
                .scaleEffect(appeared ? 1 : 0.3)
                .animation(.spring(response: 0.5, dampingFraction: 0.55), value: appeared)

            Text(reward.goalAchieved ? "目標達成!えらい!🎉" : "おはよう!記録できたよ ☀️")
                .font(.title2.bold())
            Text("きょうは \(GameState.timeText(reward.wakeMinutes)) 起き(目標 \(GameState.timeText(reward.goalMinutes)))")
                .foregroundStyle(.secondary)

            VStack(spacing: 10) {
                rewardRow("🌅 記録ボーナス", "+\(reward.logCoins)")
                if reward.goalBonus > 0 {
                    rewardRow("🎯 目標達成ボーナス", "+\(reward.goalBonus)")
                }
                rewardRow("🔥 連続\(reward.newStreak)日ボーナス", "+\(reward.streakBonus)")
                Divider()
                rewardRow("⭐️ XP", "+\(reward.earnedXP)")
            }
            .padding(16)
            .background(RoundedRectangle(cornerRadius: 20).fill(Color(uiColor: .secondarySystemBackground)))

            if let level = reward.leveledUpTo {
                Label("レベルアップ! Lv.\(level)", systemImage: "arrow.up.circle.fill")
                    .font(.headline)
                    .foregroundStyle(Color.accentColor)
            }

            if let stage = reward.evolvedTo {
                Text("\(game.state.petName)が \(stage.emoji) \(stage.title) に進化した!")
                    .font(.headline)
                    .multilineTextAlignment(.center)
            }

            if !reward.newBadges.isEmpty {
                VStack(spacing: 6) {
                    Text("新しいバッジ!").font(.headline)
                    ForEach(reward.newBadges) { badge in
                        Text("\(badge.emoji) \(badge.title)")
                    }
                }
            }

            Spacer()

            Button {
                dismiss()
            } label: {
                Text("うけとる!")
                    .fontWeight(.bold)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .padding(24)
        .onAppear { appeared = true }
    }

    private func rewardRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value).bold().monospacedDigit()
        }
    }
}
