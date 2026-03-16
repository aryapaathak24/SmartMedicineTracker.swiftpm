import SwiftUI
import SwiftData

@Observable
final class DashboardViewModel {
    
    func welcomeMessage(for profile: UserProfile?) -> String {
        if let name = profile?.name, !name.isEmpty {
            return "Welcome back, \(name)"
        } else {
            return "Welcome to Smart Medicine Tracker"
        }
    }
    
    func activeCount(for medicines: [Medicine]) -> Int {
        medicines.filter { !$0.isExpired }.count
    }
    
    func expiringCount(for medicines: [Medicine]) -> Int {
        medicines.filter { $0.isExpiringSoon }.count
    }
    
    func lowStockCount(for medicines: [Medicine]) -> Int {
        medicines.filter { $0.isPrescribed && $0.estimatedDaysRemaining <= 5 }.count
    }
    
    func takenCount(for medicines: [Medicine]) -> Int {
        medicines.filter { $0.isTakenToday }.count
    }
    
    func todayMeds(for medicines: [Medicine]) -> [Medicine] {
        medicines.filter { !$0.isExpired }
    }
    
    func markAsTaken(medicine: Medicine, context: ModelContext) {
        medicine.takenLog.append(Date())
        do {
            try context.save()
        } catch {
            print("Failed to save taken log: \(error)")
        }
    }
}
