import SwiftUI
import SwiftData
import PhotosUI

@Observable
@MainActor
final class AddMedicineViewModel {
    var name = ""
    var brand = ""
    var dosage = ""
    var frequency = 1
    var startDate = Date()
    var hasEndDate = false
    var endDate = Calendar.current.date(byAdding: .month, value: 1, to: Date()) ?? Date()
    var expiryDate = Calendar.current.date(byAdding: .year, value: 1, to: Date()) ?? Date()
    var storageType = StorageType.roomTemperature
    var isPrescribed = false
    var isOngoing = false
    var doctorName = ""
    var selectedCondition: MedicalCondition?
    var notes = ""
    var reminderTimes: [Date] = []
    var selectedPhoto: UIImage?

    var interactions: [DrugInteraction] = []
    var showInteractionBanner = false
    var showStorageSheet = false
    var isProcessingOCR = false
    var isSaving = false
    var selectedPhotoItem: PhotosPickerItem? {
        didSet {
            processPhotoItem(selectedPhotoItem)
        }
    }

    var medicine: Medicine?

    func load(_ med: Medicine) {
        self.medicine = med
        name = med.name
        brand = med.brand
        dosage = med.dosage
        frequency = med.frequency
        startDate = med.startDate
        hasEndDate = med.endDate != nil
        if let e = med.endDate { endDate = e }
        expiryDate = med.expiryDate
        storageType = med.storageTypeEnum
        isPrescribed = med.isPrescribed
        isOngoing = med.isOngoing
        doctorName = med.doctorName
        selectedCondition = med.condition
        notes = med.notes
        reminderTimes = med.reminderTimes
        if let p = med.photoPath { selectedPhoto = OCRService.shared.load(name: p) }
    }

    func save(context: ModelContext, allMedicines: [Medicine]) {
        isSaving = true
        let med = medicine ?? Medicine()
        med.name = name; med.brand = brand; med.dosage = dosage
        med.frequency = frequency; med.startDate = startDate
        med.endDate = hasEndDate ? endDate : nil; med.expiryDate = expiryDate
        med.storageType = storageType.rawValue; med.isPrescribed = isPrescribed
        med.isOngoing = isOngoing; med.doctorName = doctorName
        med.condition = selectedCondition; med.notes = notes
        med.reminderTimes = reminderTimes
        if let img = selectedPhoto { med.photoPath = OCRService.shared.save(img, for: med.id) }
        if medicine == nil { context.insert(med) }
        try? context.save()

        NotificationService.shared.scheduleMedicineReminders(for: med)
        NotificationService.shared.scheduleExpiryReminders(for: med)
        NotificationService.shared.scheduleRestockReminder(for: med)

        let others = allMedicines.filter { $0.id != med.id }
        let found = InteractionCheckerService.shared.check(newMedicine: name, against: others)
        isSaving = false

        if !found.isEmpty {
            interactions = found
            withAnimation(AppAnimations.spring) { showInteractionBanner = true }
            for i in found { NotificationService.shared.sendInteractionWarning(drugA: i.drugA, drugB: i.drugB) }
            DispatchQueue.main.asyncAfter(deadline: .now()+3) { self.showStorageSheet = true }
        } else {
            showStorageSheet = true
        }
    }

    private func processPhotoItem(_ item: PhotosPickerItem?) {
        guard let item else { return }
        isProcessingOCR = true
        Task {
            if let data = try? await item.loadTransferable(type: Data.self),
               let img = UIImage(data: data) {
                await MainActor.run {
                    self.selectedPhoto = img
                }

                OCRService.shared.extractInfo(from: img) { result in
                    Task { @MainActor in
                        self.isProcessingOCR = false
                        if let n = result.medicineName, !n.isEmpty {
                            withAnimation { self.name = n }
                        }
                        if let d = result.dosage {
                            withAnimation { self.dosage = d }
                        }
                        if let e = result.expiryDate {
                            withAnimation { self.expiryDate = e }
                        }
                    }
                }
            } else {
                await MainActor.run {
                    self.isProcessingOCR = false
                }
            }
        }
    }

    func addReminderTime() {
        let t = Calendar.current.date(bySettingHour: 9, minute: 0, second: 0, of: Date()) ?? Date()
        reminderTimes.append(reminderTimes.last.map { Calendar.current.date(byAdding: .hour, value: 8, to: $0)! } ?? t)
    }

    func removeReminderTime(at index: Int) {
        reminderTimes.remove(at: index)
    }
}

