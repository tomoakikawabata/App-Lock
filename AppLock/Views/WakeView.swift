import SwiftUI
import Charts

/// 編集シートの対象日。
struct WakeEditTarget: Identifiable {
    let date: Date
    var id: String { SharedStore.dayKey(for: date) }
}

/// 起床時間トラッカーのメイン画面。
/// 今日の記録・月ごとのグラフ・サマリー・日別一覧(スプレッドシートの置き換え)をまとめる。
struct WakeView: View {
    @EnvironmentObject private var game: GameEngine
    @State private var displayedMonth = Date()
    @State private var editTarget: WakeEditTarget?
    @State private var showGoalEditor = false

    private var calendar: Calendar { .current }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    TodayWakeCard { editTarget = WakeEditTarget(date: Date()) }

                    HStack(spacing: 12) {
                        StatChip(emoji: "🌅", value: "\(game.state.currentWakeStreak())", label: "連続記録(日)")
                        StatChip(emoji: "🎯", value: monthlyRateText, label: "今月の達成率")
                        StatChip(emoji: "⏰", value: GameState.timeText(game.state.wakeGoalMinutes), label: "目標時刻")
                    }

                    monthChartCard
                    monthSummaryCard
                    monthEntriesCard
                }
                .padding()
            }
            .background(
                LinearGradient(
                    colors: [Color.orange.opacity(0.12), Color(uiColor: .systemBackground)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
            )
            .navigationTitle("あさ")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showGoalEditor = true
                    } label: {
                        Image(systemName: "alarm")
                    }
                }
            }
            .sheet(item: $editTarget) { target in
                WakeEntryEditorView(date: target.date)
                    .presentationDetents([.medium])
            }
            .sheet(isPresented: $showGoalEditor) {
                WakeGoalEditorView()
                    .presentationDetents([.medium])
            }
        }
    }

    // MARK: - 月の切り替え

    private var isCurrentMonth: Bool {
        calendar.isDate(displayedMonth, equalTo: Date(), toGranularity: .month)
    }

    private var monthTitle: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ja_JP")
        formatter.dateFormat = "yyyy年M月"
        return formatter.string(from: displayedMonth)
    }

    private func moveMonth(by value: Int) {
        if let date = calendar.date(byAdding: .month, value: value, to: displayedMonth) {
            displayedMonth = date
        }
    }

    private var monthHeader: some View {
        HStack {
            Button { moveMonth(by: -1) } label: {
                Image(systemName: "chevron.left")
            }
            Spacer()
            Text(monthTitle).font(.headline)
            Spacer()
            Button { moveMonth(by: 1) } label: {
                Image(systemName: "chevron.right")
            }
            .disabled(isCurrentMonth)
        }
        .buttonStyle(.plain)
        .foregroundStyle(Color.accentColor)
    }

    // MARK: - 月のデータ

    private struct WakeEntry: Identifiable {
        let id: String
        let date: Date
        let minutes: Int
    }

    /// 表示中の月の日付一覧(今月なら今日まで)。
    private var monthDays: [Date] {
        guard let interval = calendar.dateInterval(of: .month, for: displayedMonth) else { return [] }
        let today = calendar.startOfDay(for: Date())
        var days: [Date] = []
        var day = interval.start
        while day < interval.end, day <= today {
            days.append(day)
            day = calendar.date(byAdding: .day, value: 1, to: day) ?? interval.end
        }
        return days
    }

    private func entries(inMonthOf reference: Date) -> [WakeEntry] {
        guard let interval = calendar.dateInterval(of: .month, for: reference) else { return [] }
        var result: [WakeEntry] = []
        var day = interval.start
        while day < interval.end {
            let key = SharedStore.dayKey(for: day)
            if let minutes = game.state.wakeTimeByDay[key] {
                result.append(WakeEntry(id: key, date: day, minutes: minutes))
            }
            day = calendar.date(byAdding: .day, value: 1, to: day) ?? interval.end
        }
        return result
    }

    private var monthEntries: [WakeEntry] { entries(inMonthOf: displayedMonth) }

    private var monthlyRateText: String {
        let entries = entries(inMonthOf: Date())
        guard !entries.isEmpty else { return "—" }
        let achieved = entries.filter { $0.minutes <= game.state.wakeGoalMinutes }.count
        return "\(achieved * 100 / entries.count)%"
    }

    // MARK: - グラフ

    private var yDomain: ClosedRange<Int> {
        let values = monthEntries.map(\.minutes) + [game.state.wakeGoalMinutes]
        let low = max(0, (values.min() ?? 6 * 60) - 60)
        let high = min(24 * 60, (values.max() ?? 9 * 60) + 60)
        return low...high
    }

    private var monthChartCard: some View {
        VStack(spacing: 12) {
            monthHeader

            if monthEntries.isEmpty {
                VStack(spacing: 8) {
                    Text("📊").font(.system(size: 40))
                    Text("この月の記録はまだありません")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 32)
            } else {
                Chart {
                    RuleMark(y: .value("目標", game.state.wakeGoalMinutes))
                        .foregroundStyle(.orange.opacity(0.8))
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [5, 4]))
                        .annotation(position: .top, alignment: .leading) {
                            Text("目標 \(GameState.timeText(game.state.wakeGoalMinutes))")
                                .font(.caption2)
                                .foregroundStyle(.orange)
                        }
                    ForEach(monthEntries) { entry in
                        LineMark(
                            x: .value("日", entry.date, unit: .day),
                            y: .value("起床時間", entry.minutes)
                        )
                        .interpolationMethod(.monotone)
                        .foregroundStyle(Color.accentColor.opacity(0.6))
                        PointMark(
                            x: .value("日", entry.date, unit: .day),
                            y: .value("起床時間", entry.minutes)
                        )
                        .foregroundStyle(entry.minutes <= game.state.wakeGoalMinutes ? Color.orange : Color.accentColor)
                    }
                }
                .chartYScale(domain: yDomain)
                .chartYAxis {
                    AxisMarks { value in
                        AxisGridLine()
                        AxisValueLabel {
                            if let minutes = value.as(Int.self) {
                                Text(GameState.timeText(minutes))
                            }
                        }
                    }
                }
                .chartXAxis {
                    AxisMarks(values: .stride(by: .day, count: 5)) { _ in
                        AxisGridLine()
                        AxisValueLabel(format: .dateTime.day())
                    }
                }
                .frame(height: 200)

                HStack(spacing: 16) {
                    Label("目標達成", systemImage: "circle.fill")
                        .foregroundStyle(.orange)
                    Label("記録", systemImage: "circle.fill")
                        .foregroundStyle(Color.accentColor)
                }
                .font(.caption2)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 20).fill(Color(uiColor: .secondarySystemBackground)))
    }

    // MARK: - 月のサマリー

    private func averageMinutes(of entries: [WakeEntry]) -> Int? {
        guard !entries.isEmpty else { return nil }
        return entries.map(\.minutes).reduce(0, +) / entries.count
    }

    /// 前月の平均との比較コメント。
    private var monthComparisonText: String? {
        guard let average = averageMinutes(of: monthEntries),
              let previousMonth = calendar.date(byAdding: .month, value: -1, to: displayedMonth),
              let previousAverage = averageMinutes(of: entries(inMonthOf: previousMonth)) else {
            return nil
        }
        let diff = previousAverage - average
        if diff > 0 {
            return "先月より平均 \(diff)分 はやくなっています!🎉"
        } else if diff < 0 {
            return "先月より平均 \(-diff)分 ゆっくりめ。あせらずいこう 🍵"
        }
        return "先月と同じペースをキープ中!👏"
    }

    private var monthSummaryCard: some View {
        VStack(spacing: 10) {
            Text("この月のまとめ")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)

            summaryRow("📝", "記録した日", "\(monthEntries.count)日")
            summaryRow("📈", "平均起床時間", averageMinutes(of: monthEntries).map(GameState.timeText) ?? "—")
            summaryRow("🌅", "いちばん早起き", monthEntries.map(\.minutes).min().map(GameState.timeText) ?? "—")
            summaryRow("😴", "いちばんゆっくり", monthEntries.map(\.minutes).max().map(GameState.timeText) ?? "—")
            summaryRow("🎯", "目標達成", "\(monthEntries.filter { $0.minutes <= game.state.wakeGoalMinutes }.count)日 / \(monthEntries.count)日")

            if let comparison = monthComparisonText {
                Text(comparison)
                    .font(.subheadline)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Color.orange.opacity(0.15)))
            }
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 20).fill(Color(uiColor: .secondarySystemBackground)))
    }

    private func summaryRow(_ emoji: String, _ title: String, _ value: String) -> some View {
        HStack {
            Text(emoji)
            Text(title).font(.subheadline)
            Spacer()
            Text(value).font(.subheadline).foregroundStyle(.secondary).monospacedDigit()
        }
    }

    // MARK: - 日別一覧

    private var dayRowFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ja_JP")
        formatter.dateFormat = "M/d(E)"
        return formatter
    }

    private var monthEntriesCard: some View {
        VStack(spacing: 0) {
            Text("日別の記録")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.bottom, 8)

            let formatter = dayRowFormatter
            ForEach(monthDays.reversed(), id: \.self) { day in
                Button {
                    editTarget = WakeEditTarget(date: day)
                } label: {
                    HStack {
                        Text(formatter.string(from: day))
                            .font(.subheadline)
                            .monospacedDigit()
                        Spacer()
                        if let minutes = game.state.wakeTimeByDay[SharedStore.dayKey(for: day)] {
                            Text(GameState.timeText(minutes))
                                .font(.subheadline.bold())
                                .monospacedDigit()
                            Text(minutes <= game.state.wakeGoalMinutes ? "🎯" : "　")
                        } else {
                            Text("未記録")
                                .font(.subheadline)
                                .foregroundStyle(.tertiary)
                            Text("　")
                        }
                        Image(systemName: "chevron.right")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                    .padding(.vertical, 10)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                Divider()
            }

            Text("行をタップすると記録・修正できます(過去の分の追記に報酬は付きません)")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 8)
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 20).fill(Color(uiColor: .secondarySystemBackground)))
    }
}
