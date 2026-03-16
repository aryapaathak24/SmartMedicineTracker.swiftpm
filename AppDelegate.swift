import UIKit
import UserNotifications

class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        setupNotificationCategories()
        requestNotificationPermission()
        return true
    }

    private func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(
            options: [.alert, .sound, .badge]
        ) { granted, _ in
            if granted { print("[SMT] Notification permission granted") }
        }
    }

    private func setupNotificationCategories() {
        let markTaken = UNNotificationAction(
            identifier: NAction.markTaken,
            title: "✅ Mark as Taken",
            options: [.foreground]
        )
        let snooze = UNNotificationAction(
            identifier: NAction.snooze30,
            title: "😴 Snooze 30 min",
            options: []
        )
        let medicineCategory = UNNotificationCategory(
            identifier: NCategory.medicineReminder,
            actions: [markTaken, snooze],
            intentIdentifiers: []
        )

        let restocked = UNNotificationAction(
            identifier: NAction.markRestocked,
            title: "🛒 Mark Restocked",
            options: [.foreground]
        )
        let restockCategory = UNNotificationCategory(
            identifier: NCategory.restockReminder,
            actions: [restocked],
            intentIdentifiers: []
        )

        UNUserNotificationCenter.current().setNotificationCategories([
            medicineCategory, restockCategory
        ])
    }

    // MARK: - UNUserNotificationCenterDelegate

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        let userInfo = response.notification.request.content.userInfo
        let medID = userInfo["medicineID"] as? String ?? ""

        switch response.actionIdentifier {
        case NAction.markTaken:
            NotificationCenter.default.post(name: .markMedicineTaken, object: medID)
        case NAction.snooze30:
            NotificationService.shared.snoozeReminder(
                originalID: response.notification.request.identifier,
                medicineID: medID,
                minutes: 30
            )
        case NAction.markRestocked:
            NotificationCenter.default.post(name: .markMedicineRestocked, object: medID)
        default:
            break
        }
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound, .badge]
    }
}

// MARK: - Constants

enum NCategory {
    static let medicineReminder = "MEDICINE_REMINDER"
    static let restockReminder  = "RESTOCK_REMINDER"
    static let expiryReminder   = "EXPIRY_REMINDER"
    static let courseCompletion = "COURSE_COMPLETION"
}

enum NAction {
    static let markTaken     = "MARK_TAKEN"
    static let snooze30      = "SNOOZE_30"
    static let markRestocked = "MARK_RESTOCKED"
}

