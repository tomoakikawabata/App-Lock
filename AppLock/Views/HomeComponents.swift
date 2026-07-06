import SwiftUI

// MARK: - 相棒カード

struct PetCard: View {
    @EnvironmentObject private var game: GameEngine
    @State private var bounce = false

    var body: some View {
        VStack(spacing: 12) {
            Text(game.state.petStage.emoji)
                .font(.system(size: 88))
                .scaleEffect(bounce ? 1.06 : 1.0)
                .animation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true), value: bounce)
                .onAppear { bounce = true }

            Text("\(game.state.petName)(\(game.state.petStage.title))")
                .font(.headline)

            VStack(spacing: 4) {
                ProgressView(value: game.state.levelProgress)
                    .progressViewStyle(.linear)
                HStack {
                    Text("Lv.\(game.state.level)")
                    Spacer()
                    if let next = PetStage.nextStage(afterLevel: game.state.level) {
                        Text("Lv.\(next.minLevel)で \(next.emoji) に進化")
                    } else {
                        Text("最終進化!")
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                Text("つぎのレベルまで あとXP \(game.state.xpToNextLevel)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Text(moodMessage)
                .font(.subheadline)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Capsule().fill(Color.accentColor.opacity(0.15)))
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 24).fill(Color(uiColor: .secondarySystemBackground)))
    }

    private var moodMessage: String {
        if game.activeSession != nil {
            return "いっしょに集中中…!📵"
        }
        let today = game.state.minutesToday()
        if today >= game.state.dailyGoalMinutes {
            return "今日の目標クリア!えらすぎる!🎉"
        } else if today > 0 {
            return "いい調子!あと\(game.state.dailyGoalMinutes - today)分で目標達成!"
        }
        return "今日もいっしょにがんばろう!"
    }
}

// MARK: - ステータスチップ

struct StatChip: View {
    let emoji: String
    let value: String
    let label: String

    var body: some View {
        VStack(spacing: 4) {
            Text(emoji).font(.title3)
            Text(value).font(.headline).monospacedDigit()
            Text(label).font(.caption2).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: 16).fill(Color(uiColor: .secondarySystemBackground)))
    }
}

// MARK: - 今日の目標カード

struct DailyGoalCard: View {
    @EnvironmentObject private var game: GameEngine

    var body: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .stroke(Color(uiColor: .tertiarySystemFill), lineWidth: 10)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(Color.accentColor, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text("\(Int(progress * 100))%")
                    .font(.caption).bold().monospacedDigit()
            }
            .frame(width: 64, height: 64)

            VStack(alignment: .leading, spacing: 4) {
                Text("今日の集中")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text("\(game.state.minutesToday())分 / \(game.state.dailyGoalMinutes)分")
                    .font(.headline)
            }
            Spacer()
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 20).fill(Color(uiColor: .secondarySystemBackground)))
    }

    private var progress: Double {
        guard game.state.dailyGoalMinutes > 0 else { return 0 }
        return min(1.0, Double(game.state.minutesToday()) / Double(game.state.dailyGoalMinutes))
    }
}

// MARK: - スクリーンタイム許可カード

struct AuthorizationCard: View {
    @EnvironmentObject private var game: GameEngine

    var body: some View {
        VStack(spacing: 12) {
            Text("🔐").font(.system(size: 40))
            Text("スクリーンタイムの許可が必要です")
                .font(.headline)
            Text("アプリをロックするために、スクリーンタイムへのアクセスを許可してください。")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button {
                Task { await game.requestAuthorization() }
            } label: {
                Text("許可する").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(20)
        .background(RoundedRectangle(cornerRadius: 20).fill(Color(uiColor: .secondarySystemBackground)))
    }
}

// MARK: - ロック開始ボタン

struct StartLockButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: "lock.fill")
                Text("アプリをロックして集中する").fontWeight(.bold)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
    }
}
