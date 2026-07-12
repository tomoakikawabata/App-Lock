import Foundation

/// ゲーミフィケーションの進行状態。App Group 経由でExtensionからも読める。
struct GameState: Codable {
    var coins: Int = 0
    var xp: Int = 0
    var streakCount: Int = 0
    var bestStreak: Int = 0
    var lastCompletionDay: Date?
    var totalFocusMinutes: Int = 0
    var sessionsCompleted: Int = 0
    var sessionsCancelled: Int = 0
    var earnedBadgeIDs: Set<String> = []
    var dailyGoalMinutes: Int = 60
    /// "yyyy-MM-dd" -> その日の集中分数
    var minutesByDay: [String: Int] = [:]
    var petName: String = "ロックン"

    // MARK: - 起床記録

    /// "yyyy-MM-dd" -> 起きた時刻(0時からの分数)。
    /// スプレッドシートの代わりになる記録なので、集中記録と違い自動では削除しない。
    var wakeTimeByDay: [String: Int] = [:]
    /// 起床目標時刻(0時からの分数)。デフォルトは 7:00。
    var wakeGoalMinutes: Int = 7 * 60
    var wakeStreakCount: Int = 0
    var bestWakeStreak: Int = 0
    /// 「今日の分」を記録した最後の日。報酬の二重付与防止とストリーク判定に使う。
    var lastWakeLogDay: Date?

    init() {}

    /// 後からフィールドを追加しても保存済みJSONを読み続けられるよう、
    /// すべて decodeIfPresent + デフォルト値で復元する。
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        coins = try c.decodeIfPresent(Int.self, forKey: .coins) ?? 0
        xp = try c.decodeIfPresent(Int.self, forKey: .xp) ?? 0
        streakCount = try c.decodeIfPresent(Int.self, forKey: .streakCount) ?? 0
        bestStreak = try c.decodeIfPresent(Int.self, forKey: .bestStreak) ?? 0
        lastCompletionDay = try c.decodeIfPresent(Date.self, forKey: .lastCompletionDay)
        totalFocusMinutes = try c.decodeIfPresent(Int.self, forKey: .totalFocusMinutes) ?? 0
        sessionsCompleted = try c.decodeIfPresent(Int.self, forKey: .sessionsCompleted) ?? 0
        sessionsCancelled = try c.decodeIfPresent(Int.self, forKey: .sessionsCancelled) ?? 0
        earnedBadgeIDs = try c.decodeIfPresent(Set<String>.self, forKey: .earnedBadgeIDs) ?? []
        dailyGoalMinutes = try c.decodeIfPresent(Int.self, forKey: .dailyGoalMinutes) ?? 60
        minutesByDay = try c.decodeIfPresent([String: Int].self, forKey: .minutesByDay) ?? [:]
        petName = try c.decodeIfPresent(String.self, forKey: .petName) ?? "ロックン"
        wakeTimeByDay = try c.decodeIfPresent([String: Int].self, forKey: .wakeTimeByDay) ?? [:]
        wakeGoalMinutes = try c.decodeIfPresent(Int.self, forKey: .wakeGoalMinutes) ?? 7 * 60
        wakeStreakCount = try c.decodeIfPresent(Int.self, forKey: .wakeStreakCount) ?? 0
        bestWakeStreak = try c.decodeIfPresent(Int.self, forKey: .bestWakeStreak) ?? 0
        lastWakeLogDay = try c.decodeIfPresent(Date.self, forKey: .lastWakeLogDay)
    }

    private enum CodingKeys: String, CodingKey {
        case coins, xp, streakCount, bestStreak, lastCompletionDay, totalFocusMinutes
        case sessionsCompleted, sessionsCancelled, earnedBadgeIDs, dailyGoalMinutes
        case minutesByDay, petName
        case wakeTimeByDay, wakeGoalMinutes, wakeStreakCount, bestWakeStreak, lastWakeLogDay
    }

    // MARK: - レベル

    var level: Int { Self.level(forXP: xp) }

    /// レベル n に到達するのに必要な累計XP。XPは集中1分 = 1XP。
    /// Lv2まで60XP、Lv3まで180XP…と少しずつ間隔が広がる曲線。
    static func requiredXP(forLevel level: Int) -> Int {
        30 * level * (level - 1)
    }

    static func level(forXP xp: Int) -> Int {
        var level = 1
        while requiredXP(forLevel: level + 1) <= xp {
            level += 1
        }
        return level
    }

    /// 次のレベルまでの進捗 (0.0〜1.0)
    var levelProgress: Double {
        let current = Self.requiredXP(forLevel: level)
        let next = Self.requiredXP(forLevel: level + 1)
        guard next > current else { return 0 }
        return Double(xp - current) / Double(next - current)
    }

    var xpToNextLevel: Int {
        max(0, Self.requiredXP(forLevel: level + 1) - xp)
    }

    var petStage: PetStage { PetStage.stage(forLevel: level) }

    // MARK: - ストリーク

    /// 表示用の現在ストリーク。
    /// 最後の完了が昨日より前ならストリークは途切れているので 0 を返す。
    func currentStreak(asOf date: Date = Date(), calendar: Calendar = .current) -> Int {
        guard let last = lastCompletionDay else { return 0 }
        let today = calendar.startOfDay(for: date)
        guard let yesterday = calendar.date(byAdding: .day, value: -1, to: today) else { return 0 }
        let lastDay = calendar.startOfDay(for: last)
        return (lastDay == today || lastDay == yesterday) ? streakCount : 0
    }

    func minutesToday(asOf date: Date = Date()) -> Int {
        minutesByDay[SharedStore.dayKey(for: date)] ?? 0
    }

    // MARK: - 起床記録のヘルパー

    /// 0時からの分数を "6:45" のような表示にする。
    static func timeText(_ minutes: Int) -> String {
        String(format: "%d:%02d", minutes / 60, minutes % 60)
    }

    func wakeMinutesToday(asOf date: Date = Date()) -> Int? {
        wakeTimeByDay[SharedStore.dayKey(for: date)]
    }

    /// 表示用の起床記録ストリーク。最後の記録が昨日より前なら 0。
    func currentWakeStreak(asOf date: Date = Date(), calendar: Calendar = .current) -> Int {
        guard let last = lastWakeLogDay else { return 0 }
        let today = calendar.startOfDay(for: date)
        guard let yesterday = calendar.date(byAdding: .day, value: -1, to: today) else { return 0 }
        let lastDay = calendar.startOfDay(for: last)
        return (lastDay == today || lastDay == yesterday) ? wakeStreakCount : 0
    }

    /// 目標時刻までに起きられた日数(現在の目標で全記録を評価)。
    var wakeGoalAchievedDays: Int {
        wakeTimeByDay.values.filter { $0 <= wakeGoalMinutes }.count
    }
}
