import UserNotifications
import Foundation
import SwiftUI

final class NotificationService: @unchecked Sendable {
    static let shared = NotificationService()
    private let center = UNUserNotificationCenter.current()
    private init() {}

    // MARK: - Medicine Reminders

    func scheduleMedicineReminders(for med: Medicine) {
        guard !med.reminderTimes.isEmpty else { return }
        for (i, time) in med.reminderTimes.enumerated() {
            let content = makeContent(
                title: "💊 \(med.name)",
                body: "Take \(med.dosage) · \(med.name). Stay consistent!",
                category: NCategory.medicineReminder,
                userInfo: ["medicineID": med.id.uuidString]
            )
            var comps = Calendar.current.dateComponents([.hour, .minute], from: time)
            switch med.frequencyType {
            case FrequencyType.daily.rawValue:
                add(id: "\(med.id)-rem-\(i)", content: content,
                    trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: true))
            case FrequencyType.specificDays.rawValue:
                for day in med.specificDays {
                    comps.weekday = day
                    add(id: "\(med.id)-rem-\(i)-d\(day)", content: content,
                        trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: true))
                }
            case FrequencyType.everyNHours.rawValue:
                add(id: "\(med.id)-interval-\(i)", content: content,
                    trigger: UNTimeIntervalNotificationTrigger(
                        timeInterval: TimeInterval(med.intervalHours * 3600), repeats: true))
            default: break
            }
        }
        scheduleCourseNotifications(for: med)
    }

    // MARK: - Expiry Reminders

    func scheduleExpiryReminders(for med: Medicine) {
        let schedule: [(Int, String, String)] = [
            (30, "⚠️ \(med.name)", "\(med.name) expires in 30 days"),
            (7,  "🚨 \(med.name)", "\(med.name) expires in 7 days — check your stock"),
            (0,  "❌ \(med.name)", "\(med.name) has expired today — please dispose safely")
        ]
        for (days, title, body) in schedule {
            guard let fireDate = Calendar.current.date(byAdding: .day, value: -days, to: med.expiryDate),
                  fireDate > Date() else { continue }
            let content = makeContent(title: title, body: body,
                                      category: NCategory.expiryReminder,
                                      userInfo: ["medicineID": med.id.uuidString])
            let comps = Calendar.current.dateComponents([.year,.month,.day,.hour,.minute], from: fireDate)
            add(id: "\(med.id)-exp-\(days)", content: content,
                trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: false))
        }
    }

    // MARK: - Restock

    func scheduleRestockReminder(for med: Medicine) {
        guard med.isPrescribed else { return }
        let days = med.estimatedDaysRemaining
        guard days > 0 && days <= 5 else { return }
        let content = makeContent(
            title: "🛒 Restock Alert",
            body: "Time to restock \(med.name) — only ~\(days) days left",
            category: NCategory.restockReminder,
            userInfo: ["medicineID": med.id.uuidString]
        )
        add(id: "\(med.id)-restock",
            content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 3, repeats: false))
    }

    // MARK: - Course Completion

    func scheduleCourseNotifications(for med: Medicine) {
        guard let end = med.endDate else { return }
        let msgs: [(Int, String)] = [
            (3, "💪 Almost there! 3 days left on your \(med.name) course. Stay consistent!"),
            (1, "🎉 One more day! Finish your \(med.name) course strong!"),
            (0, "✅ Course complete! Great job finishing your \(med.name) prescription.")
        ]
        for (before, body) in msgs {
            guard let fire = Calendar.current.date(byAdding: .day, value: -before, to: end),
                  fire > Date() else { continue }
            let content = makeContent(title: "Medicine Course Update", body: body,
                                      category: NCategory.courseCompletion, userInfo: [:])
            let comps = Calendar.current.dateComponents([.year,.month,.day,.hour,.minute], from: fire)
            add(id: "\(med.id)-course-\(before)", content: content,
                trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: false))
        }
    }

    // MARK: - Interaction Warning

    func sendInteractionWarning(drugA: String, drugB: String) {
        let content = makeContent(
            title: "⚠️ Drug Interaction",
            body: "Possible interaction: \(drugA) + \(drugB) — consult your doctor",
            category: NCategory.medicineReminder, userInfo: [:]
        )
        add(id: "interaction-\(drugA)-\(drugB)-\(Int(Date().timeIntervalSince1970))",
            content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false))
    }

    // MARK: - Snooze

    func snoozeReminder(originalID: String, medicineID: String, minutes: Int) {
        let content = makeContent(title: "💊 Snoozed Reminder", body: "Don't forget your medicine!",
                                  category: NCategory.medicineReminder,
                                  userInfo: ["medicineID": medicineID])
        add(id: "\(originalID)-snoozed",
            content: content,
            trigger: UNTimeIntervalNotificationTrigger(
                timeInterval: TimeInterval(minutes * 60), repeats: false))
    }

    // MARK: - Remove

    func removeMedicineNotifications(for id: String) {
        center.getPendingNotificationRequests { reqs in
            let ids = reqs.filter { $0.identifier.hasPrefix(id) }.map(\.identifier)
            UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ids)
        }
    }

    // MARK: - Helpers

    private func makeContent(title: String, body: String, category: String,
                              userInfo: [AnyHashable: Any]) -> UNMutableNotificationContent {
        let c = UNMutableNotificationContent()
        c.title = title; c.body = body; c.sound = .default
        c.categoryIdentifier = category; c.userInfo = userInfo
        return c
    }

    private func add(id: String, content: UNMutableNotificationContent,
                     trigger: UNNotificationTrigger) {
        center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }
}
