import DeviceActivity
import ManagedSettings

/// DeviceActivity のスケジュールに合わせてシールドを制御するExtension。
/// ロック終了時刻になったら、アプリを開いていなくても自動で解除される。
class DeviceActivityMonitorExtension: DeviceActivityMonitor {

    override func intervalDidStart(for activity: DeviceActivityName) {
        super.intervalDidStart(for: activity)
        // アプリ側で即時にシールドを張っているが、念のためここでも適用する
        if let session = SharedStore.loadActiveSession(),
           let selection = session.decodedSelection() {
            ShieldController.apply(selection)
        }
    }

    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        // 解除時刻になったのでロック解除。
        // 報酬の付与は、次にアプリを開いたときに GameEngine.reconcile() が行う。
        ShieldController.clear()
    }
}
