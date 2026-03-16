import SwiftUI
import SwiftData

@Observable
final class MedicinesViewModel {
    var filter: MedFilter = .all
    var search = ""
    var selectedMed: Medicine?
    var showAdd = false
    var showDetail = false
    var showMedDetail = false

    func filteredMedicines(from medicines: [Medicine]) -> [Medicine] {
        let base = search.isEmpty ? medicines
            : medicines.filter { $0.name.localizedCaseInsensitiveContains(search) ||
                                  $0.brand.localizedCaseInsensitiveContains(search) }
        switch filter {
        case .all:          return base
        case .active:       return base.filter { !$0.isExpired }
        case .expiringSoon: return base.filter { $0.isExpiringSoon }
        case .expired:      return base.filter { $0.isExpired }
        case .prescribed:   return base.filter { $0.isPrescribed }
        }
    }

    func selectMedicine(_ med: Medicine) {
        selectedMed = med
        showMedDetail = true
    }

    func delete(_ med: Medicine, context: ModelContext) {
        NotificationService.shared.removeMedicineNotifications(for: med.id.uuidString)
        if let p = med.photoPath { OCRService.shared.delete(name: p) }
        context.delete(med)
        try? context.save()
    }

    func markTaken(_ med: Medicine, context: ModelContext) {
        med.takenLog.append(Date())
        try? context.save()
    }
}
