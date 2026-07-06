import Foundation

/// App Group の UserDefaults への読み書きをまとめたストア。
/// アプリ本体・LockMonitor・ShieldConfig の3ターゲットから使う。
enum SharedStore {
    private static let gameStateKey = "gameState.v1"
    private static let activeSessionKey = "activeSession.v1"

    private static var defaults: UserDefaults { AppGroup.userDefaults }

    // MARK: - GameState

    static func loadGameState() -> GameState {
        guard let data = defaults.data(forKey: gameStateKey),
              let state = try? JSONDecoder().decode(GameState.self, from: data) else {
            return GameState()
        }
        return state
    }

    static func save(_ state: GameState) {
        if let data = try? JSONEncoder().encode(state) {
            defaults.set(data, forKey: gameStateKey)
        }
    }

    // MARK: - ActiveSession

    static func loadActiveSession() -> ActiveSession? {
        guard let data = defaults.data(forKey: activeSessionKey) else { return nil }
        return try? JSONDecoder().decode(ActiveSession.self, from: data)
    }

    static func save(_ session: ActiveSession) {
        if let data = try? JSONEncoder().encode(session) {
            defaults.set(data, forKey: activeSessionKey)
        }
    }

    static func clearActiveSession() {
        defaults.removeObject(forKey: activeSessionKey)
    }

    // MARK: - 日付キー

    static func dayKey(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
}
