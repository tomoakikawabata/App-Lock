import SwiftUI
import FamilyControls

/// ロックするアプリと解除時刻を選ぶ画面。
struct LockSetupView: View {
    @EnvironmentObject private var game: GameEngine
    @Environment(\.dismiss) private var dismiss

    @State private var selection = FamilyActivitySelection()
    @State private var showPicker = false
    @State private var endDate = Date().addingTimeInterval(60 * 60)
    @State private var errorMessage: String?

    private var selectedCount: Int {
        selection.applicationTokens.count
            + selection.categoryTokens.count
            + selection.webDomainTokens.count
    }

    private var minimumEndDate: Date {
        Date().addingTimeInterval(TimeInterval(GameEngine.minimumLockMinutes * 60))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("ロックするアプリ") {
                    Button {
                        showPicker = true
                    } label: {
                        HStack {
                            Label("アプリを選ぶ", systemImage: "apps.iphone")
                            Spacer()
                            Text(selectedCount == 0 ? "未選択" : "\(selectedCount)個")
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                Section("いつまでロックする?") {
                    DatePicker(
                        "解除時刻",
                        selection: $endDate,
                        in: minimumEndDate...,
                        displayedComponents: [.date, .hourAndMinute]
                    )
                    HStack(spacing: 8) {
                        ForEach([30, 60, 120, 180], id: \.self) { minutes in
                            Button(minutes < 60 ? "+\(minutes)分" : "+\(minutes / 60)時間") {
                                endDate = Date().addingTimeInterval(TimeInterval(minutes * 60))
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                        }
                    }
                }

                Section {
                    LabeledContent("集中時間", value: durationText)
                    LabeledContent("もらえる報酬(目安)", value: "🪙\(estimatedCoins) + XP\(plannedMinutes)")
                } footer: {
                    Text("最短\(GameEngine.minimumLockMinutes)分からロックできます。時間になると自動で解除され、報酬がもらえます。")
                }

                Section {
                    Button {
                        start()
                    } label: {
                        Text("ロック開始!")
                            .fontWeight(.bold)
                            .frame(maxWidth: .infinity)
                    }
                    .disabled(selectedCount == 0)
                }
            }
            .navigationTitle("ロックを設定")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("閉じる") { dismiss() }
                }
            }
            .familyActivityPicker(isPresented: $showPicker, selection: $selection)
            .alert(
                "ロックを開始できません",
                isPresented: Binding(
                    get: { errorMessage != nil },
                    set: { if !$0 { errorMessage = nil } }
                )
            ) {
                Button("OK", role: .cancel) { errorMessage = nil }
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    private var plannedMinutes: Int {
        max(0, Int(endDate.timeIntervalSinceNow / 60))
    }

    private var durationText: String {
        let m = plannedMinutes
        return m >= 60 ? "\(m / 60)時間\(m % 60)分" : "\(m)分"
    }

    private var estimatedCoins: Int {
        plannedMinutes + GameEngine.completionBonus
    }

    private func start() {
        let end = max(endDate, minimumEndDate)
        do {
            try game.startLock(selection: selection, until: end)
            dismiss()
        } catch {
            errorMessage = "スクリーンタイムの設定に失敗しました。時間を変えて試すか、スクリーンタイムの許可を確認してください。(\(error.localizedDescription))"
        }
    }
}
