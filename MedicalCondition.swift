import SwiftData
import Foundation
import SwiftUI


@Model
final class MedicalCondition {
    var id: UUID = UUID()
    var name: String = ""
    var diagnosedDate: Date = Date()
    var doctorName: String = ""
    var notes: String = ""
    @Relationship(inverse: \Medicine.condition) var medicines: [Medicine] = []

    init(id: UUID = UUID(), name: String = "", diagnosedDate: Date = Date(),
         doctorName: String = "", notes: String = "") {
        self.id = id; self.name = name; self.diagnosedDate = diagnosedDate
        self.doctorName = doctorName; self.notes = notes
    }
}

@Model
final class UserProfile {
    var name: String = ""
    var dateOfBirth: Date = Calendar.current.date(byAdding: .year, value: -30, to: Date()) ?? Date()
    var bloodGroup: String = ""
    var allergies: String = ""
    var emergencyContact: String = ""
    var emergencyPhone: String = ""
    var profilePhotoPath: String?

    init(name: String = "", dateOfBirth: Date = Date(), bloodGroup: String = "",
         allergies: String = "", emergencyContact: String = "",
         emergencyPhone: String = "", profilePhotoPath: String? = nil) {
        self.name = name; self.dateOfBirth = dateOfBirth; self.bloodGroup = bloodGroup
        self.allergies = allergies; self.emergencyContact = emergencyContact
        self.emergencyPhone = emergencyPhone; self.profilePhotoPath = profilePhotoPath
    }

    var age: Int {
        Calendar.current.dateComponents([.year], from: dateOfBirth, to: Date()).year ?? 0
    }
}
