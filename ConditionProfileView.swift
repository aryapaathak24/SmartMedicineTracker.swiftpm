import SwiftUI
import SwiftData

struct ConditionProfileView: View {
    @Query private var conditions: [MedicalCondition]
    @Query private var profiles: [UserProfile]
    @Query private var medicines: [Medicine]
    @Environment(\.modelContext) private var context

    @State private var selectedCondition: MedicalCondition?
    @State private var showAddCondition = false
    @State private var showEditCondition: MedicalCondition?
    @State private var isGeneratingPDF = false
    @State private var showConditionDetail = false
    @State private var pdfURL: URL?
    @State private var showShareSheet = false

    private var profile: UserProfile? { profiles.first }

    var body: some View {
        VStack(spacing: 0) {
            // Profile header
            if let p = profile {
                profileCard(p)
                Divider()
            }

            // Conditions header
            HStack {
                Text("Conditions")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Button { showAddCondition = true } label: {
                    Image(systemName: "plus.circle.fill").foregroundStyle(AppColors.teal)
                }.buttonStyle(.plain)
            }
            .padding(.horizontal, 14).padding(.vertical, 10)

            if conditions.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "heart.text.square").font(.system(size: 36))
                        .foregroundStyle(AppColors.teal.opacity(0.3))
                    Text("No conditions added").font(.system(size: 13)).foregroundStyle(.secondary)
                    Button("Add Condition") { showAddCondition = true }
                        .buttonStyle(.bordered)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(conditions, id: \.id) { cond in
                    ConditionRow(condition: cond)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            selectedCondition = cond
                            showConditionDetail = true
                        }
                        .swipeActions(edge: .trailing) {
                            Button("Delete", role: .destructive) {
                                context.delete(cond); try? context.save()
                            }
                            Button("Edit") { showEditCondition = cond }
                                .tint(AppColors.teal)
                        }
                }
                .listStyle(.plain)
            }

            Divider()

            // PDF Export
            Button {
                generatePDF()
            } label: {
                Label(isGeneratingPDF ? "Generating…" : "Export Emergency PDF",
                      systemImage: isGeneratingPDF ? "hourglass" : "doc.richtext.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(AppColors.navy)
            .controlSize(.large)
            .disabled(isGeneratingPDF)
            .padding(12)
        }
        .sheet(isPresented: $showAddCondition) {
            ConditionFormView()
        }
        .sheet(item: $showEditCondition) { cond in
            ConditionFormView(condition: cond)
        }
        .sheet(isPresented: $showConditionDetail) {
            if let cond = selectedCondition {
                NavigationStack {
                    ConditionDetailView(condition: cond,
                                        onEdit: {
                                            showConditionDetail = false
                                            DispatchQueue.main.asyncAfter(deadline: .now()+0.3) {
                                                showEditCondition = cond
                                            }
                                        },
                                        onDelete: {
                                            context.delete(cond); try? context.save()
                                            selectedCondition = nil
                                            showConditionDetail = false
                                        })
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Done") { showConditionDetail = false }
                        }
                    }
                }
            }
        }
        .sheet(isPresented: $showShareSheet) {
            if let url = pdfURL {
                PDFShareView(url: url)
            }
        }
    }

    private func profileCard(_ p: UserProfile) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(LinearGradient(colors: [AppColors.teal, AppColors.navy.opacity(0.7)],
                                            startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 44, height: 44)
                    Text(p.name.initials.isEmpty ? "?" : p.name.initials)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(p.name.isEmpty ? "Set up profile →" : p.name)
                        .font(.system(size: 14, weight: .bold)).lineLimit(1)
                    HStack(spacing: 6) {
                        if !p.bloodGroup.isEmpty {
                            Text("🩸 \(p.bloodGroup)").font(.system(size: 10)).foregroundStyle(.secondary)
                        }
                        Text("Age \(p.age)").font(.system(size: 10)).foregroundStyle(.secondary)
                    }
                }
                Spacer()
            }
            if !p.allergies.isEmpty {
                Label("Allergies: \(p.allergies)", systemImage: "exclamationmark.triangle.fill")
                    .font(.system(size: 10)).foregroundStyle(AppColors.warning).lineLimit(1)
            }
        }
        .padding(12)
    }

    private func generatePDF() {
        // Snapshot main-actor state first to avoid capturing non-Sendable types across threads
        guard let p = profile else { return }
        let snapshotProfile = p
        let snapshotConditions = conditions
        let snapshotMedicines = medicines

        isGeneratingPDF = true

        // Perform the heavy work off the main actor but keep orchestration on the main actor to avoid sending closures across actors
        Task { // This task inherits the main actor from the calling context (a View)
            let data = await Task.detached(priority: .userInitiated) {
                PDFExportService.shared.generate(profile: snapshotProfile,
                                                 conditions: snapshotConditions,
                                                 medicines: snapshotMedicines)
            }.value

            // Back on the main actor to update UI state safely
            isGeneratingPDF = false
            if let d = data {
                pdfURL = PDFExportService.shared.saveToTemp(data: d)
                showShareSheet = true
            }
        }
    }
}

// MARK: - Condition Row

struct ConditionRow: View {
    let condition: MedicalCondition
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(condition.name).font(.system(size: 13, weight: .semibold))
                Text(condition.diagnosedDate.formatted("MMM yyyy"))
                    .font(.system(size: 10)).foregroundStyle(.secondary)
            }
            Spacer()
            if !condition.medicines.isEmpty {
                Text("\(condition.medicines.count) 💊")
                    .font(.system(size: 10)).padding(.horizontal,6).padding(.vertical,2)
                    .background(Capsule().fill(AppColors.teal.opacity(0.12)))
            }
        }
        .padding(.vertical, 3)
    }
}

// MARK: - Condition Detail

struct ConditionDetailView: View {
    let condition: MedicalCondition
    let onEdit: () -> Void
    let onDelete: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(condition.name)
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                        if !condition.doctorName.isEmpty {
                            Label(condition.doctorName, systemImage: "stethoscope")
                                .font(.system(size: 13)).foregroundStyle(.secondary)
                        }
                        Label(condition.diagnosedDate.formatted("dd MMM yyyy"),
                              systemImage: "calendar")
                            .font(.system(size: 12)).foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                .padding(AppSizes.padding).glassCard(tint: Color(hex:"F05D5E"))

                HStack(spacing: 12) {
                    Button("Edit", action: onEdit).buttonStyle(.bordered)
                    Button("Delete", role: .destructive, action: onDelete).buttonStyle(.bordered)
                }

                if !condition.medicines.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("Associated Medicines", systemImage: "pills.fill")
                            .font(.system(size: 13, weight: .semibold))
                        ForEach(condition.medicines) { med in
                            HStack(spacing: 10) {
                                Circle().fill(AppColors.teal).frame(width: 6, height: 6)
                                Text(med.name).font(.system(size: 13))
                                Text("·").foregroundStyle(.secondary)
                                Text(med.dosage).font(.system(size: 12)).foregroundStyle(.secondary)
                                Spacer()
                                ExpiryChip(status: med.expiryStatus, days: med.daysUntilExpiry)
                            }
                            .padding(.vertical, 4)
                        }
                    }
                    .padding(AppSizes.padding).cardStyle(padding: 0)
                }

                if !condition.notes.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Label("Notes", systemImage: "note.text")
                            .font(.system(size: 13, weight: .semibold))
                        Text(condition.notes).font(.system(size: 13)).foregroundStyle(.secondary)
                    }
                    .padding(AppSizes.padding).cardStyle(padding: 0)
                }
            }
            .padding(AppSizes.largePadding)
        }
    }
}

// MARK: - Condition Form

struct ConditionFormView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    var condition: MedicalCondition?

    @State private var name = ""
    @State private var diagnosedDate = Date()
    @State private var doctorName = ""
    @State private var notes = ""

    var body: some View {
        NavigationStack {
            Form {
                TextField("Condition Name", text: $name)
                DatePicker("Diagnosed", selection: $diagnosedDate, displayedComponents: .date)
                TextField("Treating Doctor", text: $doctorName)
                TextField("Notes", text: $notes)
            }
            .navigationTitle(condition == nil ? "Add Condition" : "Edit Condition")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(name.isEmpty)
                }
            }
        }
        .onAppear {
            if let c = condition {
                name = c.name; diagnosedDate = c.diagnosedDate
                doctorName = c.doctorName; notes = c.notes
            }
        }
    }

    private func save() {
        let c = condition ?? MedicalCondition()
        c.name = name; c.diagnosedDate = diagnosedDate; c.doctorName = doctorName; c.notes = notes
        if condition == nil { context.insert(c) }
        try? context.save()
        dismiss()
    }
}

// MARK: - PDF Share View

struct PDFShareView: View {
    @Environment(\.dismiss) private var dismiss
    let url: URL

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Image(systemName: "doc.richtext.fill")
                    .font(.system(size: 52))
                    .foregroundStyle(AppColors.navy)
                Text("Emergency PDF Ready")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                Text("Your medical profile PDF has been generated successfully.")
                    .font(.system(size: 13)).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    .padding(.horizontal, 30)
                ShareLink(item: url) {
                    Label("Share PDF", systemImage: "square.and.arrow.up")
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

