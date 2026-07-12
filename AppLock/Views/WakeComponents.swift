import SwiftUI

// MARK: - 今日の起床カード

struct TodayWakeCard: View {
    @EnvironmentObject private var game: GameEngine
    let onEdit: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            if let minutes = game.state.wakeMinutesToday() {
                Text(minutes <= game.state.wakeGoalMinutes ? "🌅" : "☀️")
                    .font(.system(size: 56))
                Text("きょうは \(GameState.timeText(minutes)) に起きました")
                    .font(.headline)
                Text(comparisonMessage(minutes))
                    .font(.subheadline)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Color.orange.opacity(0.15)))
                Button("記録を修正する") { onEdit() }
                    .font(.footnote)
            } else {
                Text("🛌").font(.system(size: 56))
                Text("おはようございます!")
                    .font(.headline)
                Text("起きた時間を記録しよう(目標 \(GameState.timeText(game.state.wakeGoalMinutes)))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Button {
                    game.logWakeNow()
                } label: {
                    HStack {
                        Image(systemName: "sunrise.fill")
                        Text("いま起きた!").fontWeight(.bold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .tint(.orange)
                Button("時間を選んで記録する") { onEdit() }
                    .font(.footnote)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 24).fill(Color(uiColor: .secondarySystemBackground)))
    }

    private func comparisonMessage(_ minutes: Int) -> String {
        let diff = game.state.wakeGoalMinutes - minutes
        if diff > 0 {
            return "目標より\(diff)分はやい!\(game.state.petName)もびっくり!🎉"
        } else if diff == 0 {
            return "目標ぴったり!すごい!🎯"
        }
        return "目標より\(-diff)分ゆっくりでした。明日もいっしょにがんばろう 💪"
    }
}

// MARK: - 起床時間の記録・修正シート

struct WakeEntryEditorView: View {
    @EnvironmentObject private var game: GameEngine
    @Environment(\.dismiss) private var dismiss
    let date: Date
    @State private var time = Date()

    private var existingMinutes: Int? {
        game.state.wakeTimeByDay[SharedStore.dayKey(for: date)]
    }

    private var dateLabel: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ja_JP")
        formatter.dateFormat = "M月d日(E)"
        return formatter.string(from: date)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    LabeledContent("日付", value: dateLabel)
                    DatePicker("起きた時間", selection: $time, displayedComponents: .hourAndMinute)
                } footer: {
                    if !Calendar.current.isDateInToday(date) {
                        Text("過去の日の追記・修正です。記録は残りますが、報酬は今日の分の記録にだけ付きます。")
                    }
                }

                if existingMinutes != nil {
                    Section {
                        Button("この日の記録を削除", role: .destructive) {
                            game.deleteWakeEntry(for: date)
                            dismiss()
                        }
                    }
                }
            }
            .navigationTitle("起床時間を記録")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("キャンセル") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        let comps = Calendar.current.dateComponents([.hour, .minute], from: time)
                        game.recordWake(minutes: (comps.hour ?? 0) * 60 + (comps.minute ?? 0), for: date)
                        dismiss()
                    }
                }
            }
            .onAppear {
                let calendar = Calendar.current
                if let minutes = existingMinutes {
                    time = calendar.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: date) ?? date
                } else if calendar.isDateInToday(date) {
                    time = Date()
                } else {
                    let goal = game.state.wakeGoalMinutes
                    time = calendar.date(bySettingHour: goal / 60, minute: goal % 60, second: 0, of: date) ?? date
                }
            }
        }
    }
}

// MARK: - 目標時刻の設定シート

struct WakeGoalEditorView: View {
    @EnvironmentObject private var game: GameEngine
    @Environment(\.dismiss) private var dismiss
    @State private var time = Date()

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DatePicker("起床目標時刻", selection: $time, displayedComponents: .hourAndMinute)
                } footer: {
                    Text("目標時刻までに起きて記録すると、ボーナスコイン🪙\(GameEngine.wakeGoalBonus)とXPがもらえます。遅くなってもペナルティはありません。")
                }
            }
            .navigationTitle("起床目標")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("キャンセル") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        let comps = Calendar.current.dateComponents([.hour, .minute], from: time)
                        game.updateWakeGoal(minutes: (comps.hour ?? 7) * 60 + (comps.minute ?? 0))
                        dismiss()
                    }
                }
            }
            .onAppear {
                let goal = game.state.wakeGoalMinutes
                time = Calendar.current.date(bySettingHour: goal / 60, minute: goal % 60, second: 0, of: Date()) ?? Date()
            }
        }
    }
}
