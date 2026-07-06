import Foundation
import FamilyControls

/// 進行中のロックセッション。App Group 経由でExtensionとも共有する。
struct ActiveSession: Codable {
    var id: UUID = UUID()
    var startDate: Date
    var endDate: Date
    /// JSONエンコードした FamilyActivitySelection
    var selectionData: Data
    var lockedItemCount: Int

    var plannedMinutes: Int {
        max(0, Int(endDate.timeIntervalSince(startDate) / 60))
    }

    func remainingSeconds(asOf date: Date = Date()) -> Int {
        max(0, Int(endDate.timeIntervalSince(date)))
    }

    func decodedSelection() -> FamilyActivitySelection? {
        try? JSONDecoder().decode(FamilyActivitySelection.self, from: selectionData)
    }

    static func make(selection: FamilyActivitySelection, endDate: Date) throws -> ActiveSession {
        let data = try JSONEncoder().encode(selection)
        let count = selection.applicationTokens.count
            + selection.categoryTokens.count
            + selection.webDomainTokens.count
        return ActiveSession(
            startDate: Date(),
            endDate: endDate,
            selectionData: data,
            lockedItemCount: count
        )
    }
}
