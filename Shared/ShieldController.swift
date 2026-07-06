import Foundation
import FamilyControls
import ManagedSettings

extension ManagedSettingsStore.Name {
    static let appLockShield = Self("appLockShield")
}

/// シールド(アプリのブロック)の適用・解除。
/// アプリ本体と LockMonitor Extension が同じ名前付きストアを共用することで、
/// どちらからでも同じシールドを解除できる。
enum ShieldController {
    static let store = ManagedSettingsStore(named: .appLockShield)

    static func apply(_ selection: FamilyActivitySelection) {
        store.shield.applications = selection.applicationTokens.isEmpty
            ? nil : selection.applicationTokens
        store.shield.applicationCategories = selection.categoryTokens.isEmpty
            ? nil : .specific(selection.categoryTokens)
        store.shield.webDomains = selection.webDomainTokens.isEmpty
            ? nil : selection.webDomainTokens
    }

    static func clear() {
        store.clearAllSettings()
    }
}
