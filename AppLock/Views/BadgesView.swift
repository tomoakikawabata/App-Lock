import SwiftUI

/// バッジコレクション画面。未獲得のバッジも見せて「集めたくなる」動機を作る。
struct BadgesView: View {
    @EnvironmentObject private var game: GameEngine

    private let columns = [GridItem(.adaptive(minimum: 100), spacing: 12)]

    private var earnedCount: Int {
        BadgeCatalog.all.filter { game.state.earnedBadgeIDs.contains($0.id) }.count
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Text("\(earnedCount) / \(BadgeCatalog.all.count) 個 かくとく")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(BadgeCatalog.all) { badge in
                            BadgeCell(
                                badge: badge,
                                isEarned: game.state.earnedBadgeIDs.contains(badge.id)
                            )
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("バッジ")
        }
    }
}

struct BadgeCell: View {
    let badge: Badge
    let isEarned: Bool

    var body: some View {
        VStack(spacing: 6) {
            Text(isEarned ? badge.emoji : "🔒")
                .font(.system(size: 36))
                .grayscale(isEarned ? 0 : 1)
            Text(badge.title)
                .font(.caption).bold()
                .multilineTextAlignment(.center)
            Text(badge.description)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(12)
        .frame(maxWidth: .infinity, minHeight: 120)
        .background(RoundedRectangle(cornerRadius: 16).fill(Color(uiColor: .secondarySystemBackground)))
        .opacity(isEarned ? 1 : 0.55)
    }
}
