import Foundation
import FamilyControls
import DeviceActivity
import ManagedSettings
import UserNotifications

/// スクリーンタイムAPI(FamilyControls / DeviceActivity)まわりの操作をまとめたサービス。
final class ScreenTimeService {
    static let shared = ScreenTimeService()

    private let center = DeviceActivityCenter()
    private let notificationID = "appLock.completed"

    private init() {}

    var isAuthorized: Bool {
        AuthorizationCenter.shared.authorizationStatus == .approved
    }

    @MainActor
    func requestAuthorization() async throws {
        try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
    }

    /// ロックを開始する。シールドを即時適用し、
    /// 終了時刻に自動解除されるよう DeviceActivity の監視をスケジュールする。
    func startLock(session: ActiveSession, selection: FamilyActivitySelection) throws {
        let calendar = Calendar.current
        let components: Set<Calendar.Component> = [.year, .month, .day, .hour, .minute]
        let schedule = DeviceActivitySchedule(
            intervalStart: calendar.dateComponents(components, from: session.startDate),
            intervalEnd: calendar.dateComponents(components, from: session.endDate),
            repeats: false
        )
        try center.startMonitoring(DeviceActivityName(ActivityNames.session), during: schedule)
        ShieldController.apply(selection)
    }

    /// 監視を止めてシールドを解除する。
    func stopLock() {
        center.stopMonitoring([DeviceActivityName(ActivityNames.session)])
        ShieldController.clear()
    }

    // MARK: - 完了通知(報酬の受け取りを促す)

    func scheduleCompletionNotification(at date: Date, petName: String) {
        let notificationID = self.notificationID
        let notificationCenter = UNUserNotificationCenter.current()
        notificationCenter.requestAuthorization(options: [.alert, .sound]) { granted, _ in
            guard granted else { return }
            let content = UNMutableNotificationContent()
            content.title = "ロック完了!🎉"
            content.body = "\(petName)が待ってるよ。アプリを開いて報酬を受け取ろう!"
            content.sound = .default
            let interval = max(1, date.timeIntervalSinceNow)
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
            let request = UNNotificationRequest(identifier: notificationID, content: content, trigger: trigger)
            notificationCenter.add(request)
        }
    }

    func cancelCompletionNotification() {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: [notificationID])
    }
}
