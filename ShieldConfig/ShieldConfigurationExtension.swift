import ManagedSettings
import ManagedSettingsUI
import UIKit

/// ロック中のアプリを開いたときに表示されるシールド画面のカスタマイズ。
/// 相棒キャラと「あと◯分がまんすれば報酬」という損得を見せて、
/// ブロック画面自体をゲームの一部にする。
class ShieldConfigurationExtension: ShieldConfigurationDataSource {

    override func configuration(shielding application: Application) -> ShieldConfiguration {
        makeConfiguration()
    }

    override func configuration(
        shielding application: Application,
        in category: ActivityCategory
    ) -> ShieldConfiguration {
        makeConfiguration()
    }

    override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration {
        makeConfiguration()
    }

    override func configuration(
        shielding webDomain: WebDomain,
        in category: ActivityCategory
    ) -> ShieldConfiguration {
        makeConfiguration()
    }

    private func makeConfiguration() -> ShieldConfiguration {
        let state = SharedStore.loadGameState()
        let pet = state.petStage

        let subtitleText: String
        if let session = SharedStore.loadActiveSession() {
            let remaining = session.remainingSeconds()
            let estimatedCoins = session.plannedMinutes + 10 + state.currentStreak() * 2
            subtitleText = "解除まで あと\(Self.format(seconds: remaining))\nがまんできたら 🪙\(estimatedCoins) と XP がもらえるよ!"
        } else {
            subtitleText = "いまはロック中。あとで戻ってきてね!"
        }

        return ShieldConfiguration(
            backgroundBlurStyle: .systemUltraThinMaterialDark,
            backgroundColor: UIColor(red: 0.13, green: 0.10, blue: 0.25, alpha: 0.9),
            icon: Self.emojiImage(pet.emoji, size: 72),
            title: ShieldConfiguration.Label(
                text: "\(state.petName)と集中タイム中!",
                color: .white
            ),
            subtitle: ShieldConfiguration.Label(
                text: subtitleText,
                color: UIColor(white: 1.0, alpha: 0.85)
            ),
            primaryButtonLabel: ShieldConfiguration.Label(
                text: "がんばる",
                color: .white
            ),
            primaryButtonBackgroundColor: UIColor(red: 0.48, green: 0.35, blue: 0.95, alpha: 1.0)
        )
    }

    private static func format(seconds: Int) -> String {
        let h = seconds / 3600
        let m = (seconds % 3600) / 60
        if h > 0 { return "\(h)時間\(m)分" }
        return "\(max(1, m))分"
    }

    private static func emojiImage(_ emoji: String, size: CGFloat) -> UIImage? {
        let font = UIFont.systemFont(ofSize: size)
        let attributes: [NSAttributedString.Key: Any] = [.font: font]
        let textSize = (emoji as NSString).size(withAttributes: attributes)
        guard textSize.width > 0, textSize.height > 0 else { return nil }
        let renderer = UIGraphicsImageRenderer(size: textSize)
        return renderer.image { _ in
            (emoji as NSString).draw(at: .zero, withAttributes: attributes)
        }
    }
}
