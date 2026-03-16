import Foundation
import SwiftUI


final class StorageConditionService: @unchecked Sendable {
    static let shared = StorageConditionService()
    private init() {}

    func fullInstruction(for type: StorageType, medicineName: String) -> String {
        "Store \(medicineName) in \(locationText(type)). \(type.instruction)"
    }

    private func locationText(_ type: StorageType) -> String {
        switch type {
        case .refrigerator:    return "the refrigerator (2–8°C)"
        case .freezer:         return "the freezer (below -18°C)"
        case .roomTemperature: return "a cool room (15–25°C)"
        case .awayFromLight:   return "a dark, protected location"
        case .keepDry:         return "a dry location"
        }
    }
}
