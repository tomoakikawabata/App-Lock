import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var game: GameEngine
    @Environment(\.dismiss) private var dismiss
    @State private var petName: String = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("目標") {
                    Picker(
                        "1日の目標",
                        selection: Binding(
                            get: { game.state.dailyGoalMinutes },
                            set: { game.updateDailyGoal($0) }
                        )
                    ) {
                        ForEach([30, 45, 60, 90, 120, 180], id: \.self) { minutes in
                            Text(goalLabel(minutes)).tag(minutes)
                        }
                    }
                    DatePicker(
                        "起床目標時刻",
                        selection: wakeGoalBinding,
                        displayedComponents: .hourAndMinute
                    )
                }

                Section("相棒") {
                    TextField("なまえ", text: $petName)
                        .onSubmit { game.updatePetName(petName) }
                    LabeledContent(
                        "いまのすがた",
                        value: "\(game.state.petStage.emoji) \(game.state.petStage.title)"
                    )
                }

                Section("スクリーンタイム") {
                    LabeledContent("許可の状態", value: game.isAuthorized ? "許可済み" : "未許可")
                    if !game.isAuthorized {
                        Button("許可をリクエスト") {
                            Task { await game.requestAuthorization() }
                        }
                    }
                }

                Section {
                } footer: {
                    Text("このアプリは自分で設定・解除できる自己管理用のロックです。緊急時はいつでも解除できます(そのかわり報酬はもらえません)。")
                }
            }
            .navigationTitle("設定")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完了") {
                        game.updatePetName(petName)
                        dismiss()
                    }
                }
            }
            .onAppear { petName = game.state.petName }
        }
    }

    private var wakeGoalBinding: Binding<Date> {
        Binding(
            get: {
                let goal = game.state.wakeGoalMinutes
                return Calendar.current.date(bySettingHour: goal / 60, minute: goal % 60, second: 0, of: Date()) ?? Date()
            },
            set: { date in
                let comps = Calendar.current.dateComponents([.hour, .minute], from: date)
                game.updateWakeGoal(minutes: (comps.hour ?? 7) * 60 + (comps.minute ?? 0))
            }
        )
    }

    private func goalLabel(_ minutes: Int) -> String {
        if minutes < 60 { return "\(minutes)分" }
        let h = minutes / 60
        let m = minutes % 60
        return m == 0 ? "\(h)時間" : "\(h)時間\(m)分"
    }
}
