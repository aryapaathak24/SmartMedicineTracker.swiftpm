import SwiftUI
import SwiftData

struct ProfileSettingsView: View {
    @Query private var profiles: [UserProfile]
    @Query private var medicines: [Medicine]
    @Environment(\.modelContext) private var context
    @AppStorage("appColorScheme") private var colorScheme = 0
    @AppStorage("notificationsEnabled") private var notificationsEnabled = true
    @State private var showExportPanel = false
    @State private var exportURL: URL?

    private var profile: UserProfile? { profiles.first }

    var body: some View {
        Form {
            // Profile section
            Section("Health Profile") {
                if let p = profile {
                    ProfileFields(profile: p)
                }
            }

            Section("Notifications") {
                Toggle("Enable All Notifications", isOn: $notificationsEnabled)
            }

            Section("Appearance") {
                Picker("Color Scheme", selection: $colorScheme) {
                    Text("System").tag(0)
                    Text("Light").tag(1)
                    Text("Dark").tag(2)
                }
                .pickerStyle(.segmented)
            }

            Section("Data") {
                Button("Export Backup (JSON)") { exportData() }
                Text("\(medicines.count) medicines tracked")
                    .font(.system(size: 12)).foregroundStyle(.secondary)
            }

            Section("About") {
                LabeledContent("Version", value: "1.0.0")
                LabeledContent("Build", value: "2025.1")
                Text("Smart Medicine Tracker is for informational purposes only. Always consult your healthcare provider.")
                    .font(.system(size: 11)).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .preferredColorScheme(colorScheme == 1 ? .light : colorScheme == 2 ? .dark : nil)
        .sheet(isPresented: $showExportPanel) {
            if let url = exportURL {
                ExportPanel(url: url)
            }
        }
    }

    private func exportData() {
        let items = medicines.map { m in
            MedExport(name: m.name, brand: m.brand, dosage: m.dosage,
                      frequency: m.frequency, expiryDate: m.expiryDate,
                      storageType: m.storageType, isPrescribed: m.isPrescribed,
                      doctorName: m.doctorName, notes: m.notes)
        }
        let payload = ExportPayload(exportDate: Date(), medicines: items)
        guard let data = try? JSONEncoder().encode(payload) else { return }
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("SmartMedicineTracker_Backup_\(Int(Date().timeIntervalSince1970)).json")
        try? data.write(to: url)
        exportURL = url
        showExportPanel = true
    }
}

// MARK: - Profile Fields (inline editing)

struct ProfileFields: View {
    @Environment(\.modelContext) private var context
    @Bindable var profile: UserProfile

    let bloodGroups = ["","A+","A-","B+","B-","AB+","AB-","O+","O-"]

    var body: some View {
        TextField("Full Name", text: $profile.name)
        DatePicker("Date of Birth", selection: $profile.dateOfBirth, displayedComponents: .date)
        Picker("Blood Group", selection: $profile.bloodGroup) {
            Text("Unknown").tag("")
            ForEach(bloodGroups.filter { !$0.isEmpty }, id: \.self) { Text($0).tag($0) }
        }
        TextField("Allergies", text: $profile.allergies)
        TextField("Emergency Contact", text: $profile.emergencyContact)
        TextField("Emergency Phone", text: $profile.emergencyPhone)
    }
}

// MARK: - Export Panel

struct ExportPanel: View {
    @Environment(\.dismiss) private var dismiss
    let url: URL
    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Image(systemName: "externaldrive.fill").font(.system(size: 44)).foregroundStyle(AppColors.teal)
                Text("Backup Ready").font(.system(size: 18, weight: .bold))
                Text("Your medicine data has been exported as JSON.")
                    .font(.system(size: 13)).foregroundStyle(.secondary)
                ShareLink(item: url) {
                    Label("Share Backup", systemImage: "square.and.arrow.up")
                        .frame(maxWidth: 200)
                }
                .buttonStyle(.borderedProminent).tint(AppColors.teal)
            }
            .padding(30)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Export Models

struct ExportPayload: Codable { let exportDate: Date; let medicines: [MedExport] }
struct MedExport: Codable {
    let name, brand, dosage: String
    let frequency: Int
    let expiryDate: Date
    let storageType: String
    let isPrescribed: Bool
    let doctorName, notes: String
}
