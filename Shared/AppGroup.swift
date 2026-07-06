import Foundation

/// アプリ本体と各Extensionが共有する識別子。
///
/// ⚠️ 自分の環境で動かすときは App Group ID を自分のものに変更し、
/// 3つの .entitlements ファイル(AppLock / LockMonitor / ShieldConfig)も
/// 同じ値に揃えること。
enum AppGroup {
    static let identifier = "group.com.tomoakikawabata.AppLock"

    static var userDefaults: UserDefaults {
        UserDefaults(suiteName: identifier) ?? .standard
    }
}

/// DeviceActivity のアクティビティ名。
enum ActivityNames {
    static let session = "appLockSession"
}
