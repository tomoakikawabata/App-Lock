import Foundation

/// 実績バッジの定義。
struct Badge: Identifiable {
    let id: String
    let emoji: String
    let title: String
    let description: String
    let isEarned: (GameState) -> Bool
}

enum BadgeCatalog {
    static let all: [Badge] = [
        Badge(id: "first_lock", emoji: "🎉", title: "はじめの一歩",
              description: "初めてロックを完了する",
              isEarned: { $0.sessionsCompleted >= 1 }),
        Badge(id: "focus_60", emoji: "🌱", title: "集中の芽",
              description: "累計1時間の集中を達成",
              isEarned: { $0.totalFocusMinutes >= 60 }),
        Badge(id: "focus_600", emoji: "🌳", title: "集中の森",
              description: "累計10時間の集中を達成",
              isEarned: { $0.totalFocusMinutes >= 600 }),
        Badge(id: "focus_3000", emoji: "🏔️", title: "集中の頂",
              description: "累計50時間の集中を達成",
              isEarned: { $0.totalFocusMinutes >= 3000 }),
        Badge(id: "streak_3", emoji: "🔥", title: "三日坊主卒業",
              description: "3日連続でロックを完了",
              isEarned: { $0.bestStreak >= 3 }),
        Badge(id: "streak_7", emoji: "⚡️", title: "一週間の炎",
              description: "7日連続でロックを完了",
              isEarned: { $0.bestStreak >= 7 }),
        Badge(id: "streak_30", emoji: "👑", title: "継続の王者",
              description: "30日連続でロックを完了",
              isEarned: { $0.bestStreak >= 30 }),
        Badge(id: "sessions_10", emoji: "🔒", title: "ロック常連",
              description: "ロックを10回完了",
              isEarned: { $0.sessionsCompleted >= 10 }),
        Badge(id: "sessions_50", emoji: "💎", title: "ロックマスター",
              description: "ロックを50回完了",
              isEarned: { $0.sessionsCompleted >= 50 }),
        Badge(id: "level_5", emoji: "⭐️", title: "駆け出し冒険者",
              description: "レベル5に到達",
              isEarned: { $0.level >= 5 }),
        Badge(id: "level_10", emoji: "🌟", title: "熟練冒険者",
              description: "レベル10に到達",
              isEarned: { $0.level >= 10 }),
        Badge(id: "level_20", emoji: "✨", title: "伝説の集中家",
              description: "レベル20に到達",
              isEarned: { $0.level >= 20 }),

        // 起床記録のバッジ
        Badge(id: "wake_first", emoji: "🌅", title: "はじめての朝",
              description: "初めて起床時間を記録する",
              isEarned: { !$0.wakeTimeByDay.isEmpty }),
        Badge(id: "wake_streak_3", emoji: "🐓", title: "早起きニワトリ",
              description: "3日連続で起床時間を記録",
              isEarned: { $0.bestWakeStreak >= 3 }),
        Badge(id: "wake_streak_7", emoji: "⏰", title: "目覚ましいらず",
              description: "7日連続で起床時間を記録",
              isEarned: { $0.bestWakeStreak >= 7 }),
        Badge(id: "wake_streak_30", emoji: "🌞", title: "朝型人間",
              description: "30日連続で起床時間を記録",
              isEarned: { $0.bestWakeStreak >= 30 }),
        Badge(id: "wake_goal_10", emoji: "🌤️", title: "早起きは三文の徳",
              description: "目標時刻までに起きた日が10日に到達",
              isEarned: { $0.wakeGoalAchievedDays >= 10 }),
        Badge(id: "wake_goal_50", emoji: "🌄", title: "ご来光マスター",
              description: "目標時刻までに起きた日が50日に到達",
              isEarned: { $0.wakeGoalAchievedDays >= 50 }),
    ]

    /// まだ持っていないもののうち、条件を満たしたバッジを返す。
    static func newlyEarned(for state: GameState) -> [Badge] {
        all.filter { !state.earnedBadgeIDs.contains($0.id) && $0.isEarned(state) }
    }
}
