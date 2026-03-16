import SwiftUI
import SwiftData
import UserNotifications

@main
struct SmartMedicineTrackerApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    let modelContainer: ModelContainer

    init() {
        do {
            let schema = Schema([Medicine.self, MedicalCondition.self, UserProfile.self])
            let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
            modelContainer = try ModelContainer(for: schema, configurations: [config])
        } catch {
            fatalError("Failed to create ModelContainer: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .modelContainer(modelContainer)
        }
    }
}

// MARK: - Notification Names

extension Notification.Name {
    static let showAddMedicine      = Notification.Name("showAddMedicine")
    static let markMedicineTaken    = Notification.Name("markMedicineTaken")
    static let markMedicineRestocked = Notification.Name("markMedicineRestocked")
}
