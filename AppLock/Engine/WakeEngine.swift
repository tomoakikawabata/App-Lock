import Foundation

/// 起床記録で得た報酬のまとめ(お祝い画面用)。
struct WakeReward: Identifiable {
    let id = UUID()
    let wakeMinutes: Int
    let goalMinutes: Int
    let logCoins: Int
    let goalBonus: Int
    let streakBonus: Int
    let earnedXP: Int
    let newStreak: Int
    let leveledUpTo: Int?
    let evolvedTo: PetStage?
    let newBadges: [Badge]

    var goalAchieved: Bool { wakeMinutes <= goalMinutes }
    var totalCoins: Int { logCoins + goalBonus + streakBonus }
}

/// 起床時間トラッカーのロジック。報酬はロック機能と同じコイン・XP・相棒に合流する。
extension GameEngine {
    static let wakeLogCoins = 5
    static let wakeGoalBonus = 10
    static let wakeStreakBonusPerDay = 2
    static let wakeLogXP = 5
    static let wakeGoalXP = 10

    /// 「いま起きた!」ボタン。現在時刻を今日の起床時間として記録する。
    func logWakeNow(now: Date = Date()) {
        let comps = Calendar.current.dateComponents([.hour, .minute], from: now)
        recordWake(minutes: (comps.hour ?? 0) * 60 + (comps.minute ?? 0), for: now, now: now)
    }

    /// 指定日の起床時間を記録・修正する。
    /// 報酬とストリークが付くのは「今日の分を今日はじめて記録したとき」だけ。
    /// 過去日の追記(スプシからの移行)や修正では報酬は発生しない。
    func recordWake(minutes: Int, for date: Date, now: Date = Date()) {
        let clamped = max(0, min(minutes, 24 * 60 - 1))
        state.wakeTimeByDay[SharedStore.dayKey(for: date)] = clamped

        let calendar = Calendar.current
        let today = calendar.startOfDay(for: now)
        let isTodayEntry = calendar.isDate(date, inSameDayAs: now)
        let alreadyRewardedToday = state.lastWakeLogDay.map { calendar.startOfDay(for: $0) == today } ?? false

        guard isTodayEntry, !alreadyRewardedToday else {
            SharedStore.save(state)
            return
        }

        let levelBefore = state.level
        let stageBefore = state.petStage

        // ストリーク更新(昨日も記録していれば継続)
        if let last = state.lastWakeLogDay.map({ calendar.startOfDay(for: $0) }),
           let dayAfterLast = calendar.date(byAdding: .day, value: 1, to: last),
           today == dayAfterLast {
            state.wakeStreakCount += 1
        } else {
            state.wakeStreakCount = 1
        }
        state.lastWakeLogDay = today
        state.bestWakeStreak = max(state.bestWakeStreak, state.wakeStreakCount)

        // 報酬計算: 記録ボーナス + 目標達成ボーナス + ストリークボーナス
        let achieved = clamped <= state.wakeGoalMinutes
        let logCoins = Self.wakeLogCoins
        let goalBonus = achieved ? Self.wakeGoalBonus : 0
        let streakBonus = state.wakeStreakCount * Self.wakeStreakBonusPerDay
        let xp = Self.wakeLogXP + (achieved ? Self.wakeGoalXP : 0)

        state.coins += logCoins + goalBonus + streakBonus
        state.xp += xp

        // バッジ判定
        let newBadges = BadgeCatalog.newlyEarned(for: state)
        for badge in newBadges {
            state.earnedBadgeIDs.insert(badge.id)
        }

        SharedStore.save(state)

        pendingWakeReward = WakeReward(
            wakeMinutes: clamped,
            goalMinutes: state.wakeGoalMinutes,
            logCoins: logCoins,
            goalBonus: goalBonus,
            streakBonus: streakBonus,
            earnedXP: xp,
            newStreak: state.wakeStreakCount,
            leveledUpTo: state.level > levelBefore ? state.level : nil,
            evolvedTo: state.petStage != stageBefore ? state.petStage : nil,
            newBadges: newBadges
        )
    }

    func deleteWakeEntry(for date: Date) {
        state.wakeTimeByDay.removeValue(forKey: SharedStore.dayKey(for: date))
        SharedStore.save(state)
    }

    func updateWakeGoal(minutes: Int) {
        state.wakeGoalMinutes = max(0, min(minutes, 24 * 60 - 1))
        SharedStore.save(state)
    }
}
