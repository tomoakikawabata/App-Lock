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
}
