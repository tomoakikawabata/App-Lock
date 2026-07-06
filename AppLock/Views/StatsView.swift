import SwiftUI
import Charts

/// 直近1週間のグラフと累計記録。
struct StatsView: View {
    @EnvironmentObject private var game: GameEngine

    private struct DayStat: Identifiable {
        let id: String
        let label: String
        let minutes: Int
    }

    private var last7Days: [DayStat] {
        let calendar = Calendar.current
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ja_JP")
        formatter.dateFormat = "E"
        return (0..<7).reversed().compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: -offset, to: Date()) else { return nil }
            let key = SharedStore.dayKey(for: date)
            return DayStat(
                id: key,
                label: formatter.string(from: date),
                minutes: game.state.minutesByDay[key] ?? 0
            )
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section("この1週間") {
                    Chart(last7Days) { day in
                        BarMark(
                            x: .value("曜日", day.label),
                            y: .value("分", day.minutes)
                        )
                        .foregroundStyle(Color.accentColor.gradient)
                        .cornerRadius(4)
                    }
                    .frame(height: 180)
                    .padding(.vertical, 8)
                }
                Section("これまでの記録") {
                    statRow("⏱️", "累計集中時間", totalTimeText)
                    statRow("✅", "完了したロック", "\(game.state.sessionsCompleted)回")
                    statRow("🔥", "いまの連続日数", "\(game.state.currentStreak())日")
                    statRow("🏆", "最長連続日数", "\(game.state.bestStreak)日")
                    statRow("🪙", "コイン", "\(game.state.coins)")
                    statRow("⭐️", "レベル", "Lv.\(game.state.level)")
                }
            }
            .navigationTitle("きろく")
        }
    }

    private var totalTimeText: String {
        let m = game.state.totalFocusMinutes
        return m >= 60 ? "\(m / 60)時間\(m % 60)分" : "\(m)分"
    }

    private func statRow(_ emoji: String, _ title: String, _ value: String) -> some View {
        HStack {
            Text(emoji)
            Text(title)
            Spacer()
            Text(value).foregroundStyle(.secondary).monospacedDigit()
        }
    }
}
