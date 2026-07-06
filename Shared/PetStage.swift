import Foundation

/// レベルに応じて進化する相棒キャラクターの姿。
/// 絵文字ベースなので画像アセット不要で、誰にでも伝わるビジュアルになる。
struct PetStage: Equatable {
    let emoji: String
    let title: String
    let minLevel: Int

    static let stages: [PetStage] = [
        PetStage(emoji: "🥚", title: "たまご", minLevel: 1),
        PetStage(emoji: "🐣", title: "ひなっこ", minLevel: 2),
        PetStage(emoji: "🐥", title: "ぴよぴよ", minLevel: 4),
        PetStage(emoji: "🐦", title: "こばと", minLevel: 7),
        PetStage(emoji: "🦉", title: "ものしりフクロウ", minLevel: 10),
        PetStage(emoji: "🦅", title: "しゅうちゅうイーグル", minLevel: 15),
        PetStage(emoji: "🐉", title: "でんせつのドラゴン", minLevel: 20),
    ]

    static func stage(forLevel level: Int) -> PetStage {
        stages.last(where: { $0.minLevel <= level }) ?? stages[0]
    }

    /// 次に進化する姿。最終進化済みなら nil。
    static func nextStage(afterLevel level: Int) -> PetStage? {
        stages.first(where: { $0.minLevel > level })
    }
}
