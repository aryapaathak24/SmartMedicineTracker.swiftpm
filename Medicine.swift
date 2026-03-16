import SwiftData
import Foundation
import SwiftUI


// MARK: - Enums

enum StorageType: String, Codable, CaseIterable, Identifiable {
    case refrigerator    = "Refrigerator"
    case freezer         = "Freezer"
    case roomTemperature = "Room Temperature"
    case awayFromLight   = "Away From Light"
    case keepDry         = "Keep Dry"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .refrigerator:    return "🧊"
        case .freezer:         return "❄️"
        case .roomTemperature: return "🌡️"
        case .awayFromLight:   return "☀️"
        case .keepDry:         return "💧"
        }
    }

    var instruction: String {
        switch self {
        case .refrigerator:    return "Store between 2–8°C. Keep away from direct sunlight."
        case .freezer:         return "Store below -18°C. Keep tightly sealed."
        case .roomTemperature: return "Store between 15–25°C. Keep away from heat and humidity."
        case .awayFromLight:   return "Protect from direct sunlight. Store in a dark place."
        case .keepDry:         return "Store in a dry place. Avoid moisture and humidity."
        }
    }

    var color: Color {
        switch self {
        case .refrigerator:    return Color(hex: "3BBFAD")
        case .freezer:         return Color(hex: "5B8AF0")
        case .roomTemperature: return Color(hex: "F0A535")
        case .awayFromLight:   return Color(hex: "F05D5E")
        case .keepDry:         return Color(hex: "8B5CF6")
        }
    }
}

enum FrequencyType: String, Codable, CaseIterable {
    case daily        = "Daily"
    case specificDays = "Specific Days"
    case everyNHours  = "Every N Hours"
}

enum ExpiryStatus {
    case safe, warning, critical, expired

    var color: Color {
        switch self {
        case .safe:     return Color(hex: "34D399")
        case .warning:  return Color(hex: "FBBF24")
        case .critical: return Color(hex: "F87171")
        case .expired:  return Color(hex: "6B7280")
        }
    }

    var label: String {
        switch self {
        case .safe:     return "Good"
        case .warning:  return "Expiring Soon"
        case .critical: return "Critical"
        case .expired:  return "Expired"
        }
    }

    var sfSymbol: String {
        switch self {
        case .safe:     return "checkmark.circle.fill"
        case .warning:  return "exclamationmark.triangle.fill"
        case .critical: return "exclamationmark.octagon.fill"
        case .expired:  return "xmark.circle.fill"
        }
    }
}

// MARK: - Medicine Model

@Model
final class Medicine {
    var id: UUID = UUID()
    var name: String = ""
    var brand: String = ""
    var dosage: String = ""
    var frequency: Int = 1
    var frequencyType: String = FrequencyType.daily.rawValue
    var intervalHours: Int = 8
    var specificDays: [Int] = []
    var startDate: Date = Date()
    var endDate: Date?
    var expiryDate: Date = Calendar.current.date(byAdding: .year, value: 1, to: Date()) ?? Date()
    var storageType: String = StorageType.roomTemperature.rawValue
    var isPrescribed: Bool = false
    var isOngoing: Bool = false
    var doctorName: String = ""
    var photoPath: String?
    var notes: String = ""
    var takenLog: [Date] = []
    var reminderTimes: [Date] = []
    var lastRestockedDate: Date?
    var stockDays: Int = 30
    var condition: MedicalCondition?

    init(
        id: UUID = UUID(), name: String = "", brand: String = "",
        dosage: String = "", frequency: Int = 1,
        frequencyType: String = FrequencyType.daily.rawValue,
        intervalHours: Int = 8, specificDays: [Int] = [],
        startDate: Date = Date(), endDate: Date? = nil,
        expiryDate: Date = Calendar.current.date(byAdding: .year, value: 1, to: Date()) ?? Date(),
        storageType: String = StorageType.roomTemperature.rawValue,
        isPrescribed: Bool = false, isOngoing: Bool = false,
        doctorName: String = "", photoPath: String? = nil,
        notes: String = "", stockDays: Int = 30
    ) {
        self.id = id; self.name = name; self.brand = brand
        self.dosage = dosage; self.frequency = frequency
        self.frequencyType = frequencyType; self.intervalHours = intervalHours
        self.specificDays = specificDays; self.startDate = startDate
        self.endDate = endDate; self.expiryDate = expiryDate
        self.storageType = storageType; self.isPrescribed = isPrescribed
        self.isOngoing = isOngoing; self.doctorName = doctorName
        self.photoPath = photoPath; self.notes = notes; self.stockDays = stockDays
    }

    // MARK: - Computed

    var storageTypeEnum: StorageType {
        StorageType(rawValue: storageType) ?? .roomTemperature
    }

    var expiryStatus: ExpiryStatus {
        let days = daysUntilExpiry
        if days < 0  { return .expired }
        if days < 7  { return .critical }
        if days <= 30 { return .warning }
        return .safe
    }

    var daysUntilExpiry: Int {
        Calendar.current.dateComponents([.day], from: Date(), to: expiryDate).day ?? 0
    }

    var isExpired: Bool { expiryDate < Date() }
    var isExpiringSoon: Bool { daysUntilExpiry >= 0 && daysUntilExpiry <= 30 }

    var isTakenToday: Bool {
        let today = Calendar.current.startOfDay(for: Date())
        return takenLog.contains { Calendar.current.startOfDay(for: $0) == today }
    }

    var takenCountToday: Int {
        let today = Calendar.current.startOfDay(for: Date())
        return takenLog.filter { Calendar.current.startOfDay(for: $0) == today }.count
    }

    var estimatedDaysRemaining: Int {
        guard let last = lastRestockedDate else { return stockDays }
        let daysSince = Calendar.current.dateComponents([.day], from: last, to: Date()).day ?? 0
        return max(0, stockDays - daysSince * max(1, frequency))
    }

    var courseProgress: Double {
        guard let end = endDate else { return 0 }
        let total = max(1, Calendar.current.dateComponents([.day], from: startDate, to: end).day ?? 1)
        let elapsed = Calendar.current.dateComponents([.day], from: startDate, to: Date()).day ?? 0
        return min(1.0, max(0.0, Double(elapsed) / Double(total)))
    }

    var daysRemainingInCourse: Int? {
        guard let end = endDate else { return nil }
        return Calendar.current.dateComponents([.day], from: Date(), to: end).day
    }
}
