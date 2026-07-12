import Foundation
import Combine
import FamilyControls

/// セッション完了で得た報酬のまとめ(お祝い画面用)。
struct SessionReward: Identifiable {
    let id = UUID()
    let focusMinutes: Int
    let baseCoins: Int
    let completionBonus: Int
    let streakBonus: Int
    let earnedXP: Int
    let newStreak: Int
    let leveledUpTo: Int?
    let evolvedTo: PetStage?
    let newBadges: [Badge]

    var totalCoins: Int { baseCoins + completionBonus + streakBonus }
}

/// ゲーミフィケーションの中枢。ロックの開始/終了と報酬の付与を司る。
@MainActor
final class GameEngine: ObservableObject {
    @Published var state: GameState
    @Published var activeSession: ActiveSession?
    @Published var pendingReward: SessionReward?
    @Published var pendingWakeReward: WakeReward?
    @Published var isAuthorized: Bool

    private let screenTime = ScreenTimeService.shared

    static let completionBonus = 10
    static let streakBonusPerDay = 2
    static let minimumLockMinutes = 15

    init() {
        self.state = SharedStore.loadGameState()
        self.activeSession = SharedStore.loadActiveSession()
        self.isAuthorized = ScreenTimeService.shared.isAuthorized
    }

    // MARK: - 認可

    func requestAuthorization() async {
        do {
            try await screenTime.requestAuthorization()
        } catch {
            // 拒否された場合はそのまま。状態だけ更新する。
        }
        isAuthorized = screenTime.isAuthorized
    }

    func refreshAuthorization() {
        isAuthorized = screenTime.isAuthorized
    }

    // MARK: - ロックの開始・キャンセル・完了

    func startLock(selection: FamilyActivitySelection, until endDate: Date) throws {
        let session = try ActiveSession.make(selection: selection, endDate: endDate)
        // Extension(LockMonitor / ShieldConfig)が読めるよう先に保存する
        SharedStore.save(session)
        do {
            try screenTime.startLock(session: session, selection: selection)
        } catch {
            SharedStore.clearActiveSession()
            throw error
        }
        screenTime.scheduleCompletionNotification(at: endDate, petName: state.petName)
        activeSession = session
    }

    /// 早期解除。報酬なし・ストリークにもカウントされない(コインが減ることはない)。
    func cancelLock() {
        screenTime.stopLock()
        screenTime.cancelCompletionNotification()
        SharedStore.clearActiveSession()
        activeSession = nil
        state.sessionsCancelled += 1
        persist()
    }

    /// フォアグラウンド復帰時などに呼ぶ。
    /// 終了時刻を過ぎたセッションがあれば完了処理して報酬を付与する。
    func reconcile(now: Date = Date()) {
        if activeSession == nil {
            activeSession = SharedStore.loadActiveSession()
        }
        guard let session = activeSession, now >= session.endDate else { return }
        completeSession(session)
    }

    private func completeSession(_ session: ActiveSession) {
        // 通常は LockMonitor Extension が解除済みだが、保険としてここでも解除する
        screenTime.stopLock()
        SharedStore.clearActiveSession()
        activeSession = nil

        let minutes = session.plannedMinutes
        let levelBefore = state.level
        let stageBefore = state.petStage

        // ストリーク更新(完了時刻の日付で判定)
        let calendar = Calendar.current
        let completionDay = calendar.startOfDay(for: session.endDate)
        if let last = state.lastCompletionDay.map({ calendar.startOfDay(for: $0) }),
           let dayAfterLast = calendar.date(byAdding: .day, value: 1, to: last) {
            if completionDay == last {
                // 同じ日の2回目以降はストリーク変化なし
            } else if completionDay == dayAfterLast {
                state.streakCount += 1
            } else {
                state.streakCount = 1
            }
        } else {
            state.streakCount = 1
        }
        state.lastCompletionDay = completionDay
        state.bestStreak = max(state.bestStreak, state.streakCount)

        // 報酬計算: 1分 = 🪙1 + XP1、完了ボーナス、ストリークボーナス
        let baseCoins = minutes
        let completionBonus = Self.completionBonus
        let streakBonus = state.streakCount * Self.streakBonusPerDay
        let xp = minutes

        state.coins += baseCoins + completionBonus + streakBonus
        state.xp += xp
        state.totalFocusMinutes += minutes
        state.sessionsCompleted += 1
        state.minutesByDay[SharedStore.dayKey(for: session.endDate), default: 0] += minutes
        pruneOldDays()

        // バッジ判定
        let newBadges = BadgeCatalog.newlyEarned(for: state)
        for badge in newBadges {
            state.earnedBadgeIDs.insert(badge.id)
        }

        persist()

        let stageAfter = state.petStage
        pendingReward = SessionReward(
            focusMinutes: minutes,
            baseCoins: baseCoins,
            completionBonus: completionBonus,
            streakBonus: streakBonus,
            earnedXP: xp,
            newStreak: state.streakCount,
            leveledUpTo: state.level > levelBefore ? state.level : nil,
            evolvedTo: stageAfter != stageBefore ? stageAfter : nil,
            newBadges: newBadges
        )
    }

    // MARK: - 設定

    func updateDailyGoal(_ minutes: Int) {
        state.dailyGoalMinutes = minutes
        persist()
    }

    func updatePetName(_ name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        state.petName = trimmed.isEmpty ? "ロックン" : trimmed
        persist()
    }

    // MARK: - 内部処理

    private func persist() {
        SharedStore.save(state)
    }

    /// 日別記録は直近90日分だけ保持する。キーは yyyy-MM-dd なので辞書順 = 時系列順。
    private func pruneOldDays() {
        let keepCount = 90
        guard state.minutesByDay.count > keepCount else { return }
        let sortedKeys = state.minutesByDay.keys.sorted()
        for key in sortedKeys.prefix(state.minutesByDay.count - keepCount) {
            state.minutesByDay.removeValue(forKey: key)
        }
    }
}
