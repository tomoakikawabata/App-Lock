import SwiftUI

/// ロック中に表示するカウントダウンカード。
struct ActiveLockCard: View {
    let session: ActiveSession
    @Binding var showCancelAlert: Bool

    var body: some View {
        VStack(spacing: 16) {
            Label("ロック中", systemImage: "lock.fill")
                .font(.headline)
                .foregroundStyle(Color.accentColor)

            TimelineView(.periodic(from: .now, by: 1)) { context in
                ZStack {
                    Circle()
                        .stroke(Color(uiColor: .tertiarySystemFill), lineWidth: 12)
                    Circle()
                        .trim(from: 0, to: progress(at: context.date))
                        .stroke(
                            Color.accentColor,
                            style: StrokeStyle(lineWidth: 12, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                    VStack(spacing: 4) {
                        Text(remainingText(at: context.date))
                            .font(.system(size: 34, weight: .bold, design: .rounded))
                            .monospacedDigit()
                        Text("残り時間")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(width: 200, height: 200)
            }

            Text("\(endTimeText) に解除 ・ \(session.lockedItemCount)個をロック中")
                .font(.footnote)
                .foregroundStyle(.secondary)

            Text("完了で 🪙\(estimatedCoins)+ストリークボーナス と XP\(session.plannedMinutes) をゲット!")
                .font(.subheadline)
                .multilineTextAlignment(.center)

            Button(role: .destructive) {
                showCancelAlert = true
            } label: {
                Text("早めに解除する(報酬なし)")
                    .font(.footnote)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 24).fill(Color(uiColor: .secondarySystemBackground)))
    }

    private func progress(at date: Date) -> Double {
        let total = session.endDate.timeIntervalSince(session.startDate)
        guard total > 0 else { return 1 }
        let elapsed = date.timeIntervalSince(session.startDate)
        return min(1, max(0, elapsed / total))
    }

    private func remainingText(at date: Date) -> String {
        let seconds = session.remainingSeconds(asOf: date)
        let h = seconds / 3600
        let m = (seconds % 3600) / 60
        let s = seconds % 60
        if h > 0 {
            return String(format: "%d:%02d:%02d", h, m, s)
        }
        return String(format: "%02d:%02d", m, s)
    }

    private var endTimeText: String {
        session.endDate.formatted(date: .omitted, time: .shortened)
    }

    private var estimatedCoins: Int {
        session.plannedMinutes + GameEngine.completionBonus
    }
}
