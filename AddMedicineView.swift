import SwiftUI
import SwiftData
import PhotosUI

struct AddMedicineView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var medicines: [Medicine]
    @Query private var conditions: [MedicalCondition]

    @State private var viewModel = AddMedicineViewModel()

    // Hold an optional medicine to prefill the form when editing
    var initialMedicine: Medicine?
    init(medicine: Medicine? = nil) {
        self.initialMedicine = medicine
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Interaction banner
                if viewModel.showInteractionBanner, let first = viewModel.interactions.first {
                    InteractionBanner(interaction: first) {
                        withAnimation(AppAnimations.spring) { viewModel.showInteractionBanner = false }
                    }
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .zIndex(10)
                }

                // Form content
                ScrollView {
                    VStack(spacing: 16) {
                        // Photo + OCR
                        photoSection

                        // Basic info
                        formSection("Medicine Details") {
                            fieldRow("Medicine Name", text: $viewModel.name, icon: "pill.fill")
                            fieldRow("Brand Name", text: $viewModel.brand, icon: "tag.fill")
                            fieldRow("Dosage (e.g. 500mg)", text: $viewModel.dosage, icon: "scalemass")
                            HStack {
                                Label("Frequency (times/day)", systemImage: "clock.fill")
                                    .font(.system(size: 13)).foregroundStyle(.secondary)
                                Spacer()
                                Stepper("\(viewModel.frequency)×", value: $viewModel.frequency, in: 1...10)
                                    .frame(width: 130)
                            }
                            .padding(.vertical, 4)
                        }

                        // Storage
                        formSection("Storage") {
                            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 8) {
                                ForEach(StorageType.allCases) { st in
                                    StorageButton(type: st, selected: viewModel.storageType == st) {
                                        withAnimation(AppAnimations.spring) { viewModel.storageType = st }
                                    }
                                }
                            }
                        }

                        // Dates
                        formSection("Dates") {
                            DatePicker("Start Date", selection: $viewModel.startDate, displayedComponents: .date)
                                .font(.system(size: 13))
                            Toggle("Has End Date (Course)", isOn: $viewModel.hasEndDate)
                                .font(.system(size: 13))
                            if viewModel.hasEndDate {
                                DatePicker("End Date", selection: $viewModel.endDate, displayedComponents: .date)
                                    .font(.system(size: 13))
                            }
                            DatePicker("Expiry Date", selection: $viewModel.expiryDate, displayedComponents: .date)
                                .font(.system(size: 13))
                        }

                        // Medical info
                        formSection("Medical Info") {
                            fieldRow("Doctor Name", text: $viewModel.doctorName, icon: "stethoscope")
                            Toggle("Prescribed Medication", isOn: $viewModel.isPrescribed).font(.system(size: 13))
                            Toggle("Ongoing after course", isOn: $viewModel.isOngoing).font(.system(size: 13))
                            if !conditions.isEmpty {
                                Picker("Condition", selection: $viewModel.selectedCondition) {
                                    Text("None").tag(Optional<MedicalCondition>.none)
                                    ForEach(conditions) { c in Text(c.name).tag(Optional(c)) }
                                }
                                .font(.system(size: 13))
                            }
                        }

                        // Reminders
                        formSection("Reminders") {
                            ForEach(viewModel.reminderTimes.indices, id: \.self) { i in
                                HStack {
                                    DatePicker("Time \(i+1)", selection: $viewModel.reminderTimes[i], displayedComponents: .hourAndMinute)
                                        .font(.system(size: 13))
                                    Button { viewModel.removeReminderTime(at: i) } label: {
                                        Image(systemName: "minus.circle.fill").foregroundStyle(.red)
                                    }.buttonStyle(.plain)
                                }
                            }
                            Button {
                                viewModel.addReminderTime()
                            } label: {
                                Label("Add Reminder", systemImage: "plus.circle")
                                    .font(.system(size: 13))
                                    .foregroundStyle(AppColors.teal)
                            }.buttonStyle(.plain)
                        }

                        // Notes
                        formSection("Notes") {
                            TextEditor(text: $viewModel.notes)
                                .font(.system(size: 13))
                                .frame(height: 70)
                        }
                    }
                    .padding(20)
                }
            }
            .navigationTitle(initialMedicine == nil ? "Add Medicine" : "Edit Medicine")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(initialMedicine == nil ? "Add" : "Save") { viewModel.save(context: context, allMedicines: medicines) }
                        .disabled(viewModel.name.isEmpty || viewModel.isSaving)
                }
            }
        }
        .sheet(isPresented: $viewModel.showStorageSheet) {
            StorageSheet(medicineName: viewModel.name, type: viewModel.storageType) { dismiss() }
        }
        .onAppear { if let m = initialMedicine { viewModel.load(m) } }
    }

    // MARK: - Photo Section

    private var photoSection: some View {
        GroupBox {
            HStack(spacing: 14) {
                if let img = viewModel.selectedPhoto {
                    Image(uiImage: img)
                        .resizable().scaledToFill()
                        .frame(width: 80, height: 80).cornerRadius(10).clipped()
                } else {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10)
                            .fill(AppColors.teal.opacity(0.06))
                            .frame(width: 80, height: 80)
                        if viewModel.isProcessingOCR {
                            ProgressView().scaleEffect(0.7)
                        } else {
                            Image(systemName: "camera.on.rectangle.fill")
                                .font(.system(size: 28))
                                .foregroundStyle(AppColors.teal.opacity(0.4))
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Medicine Photo (Optional)")
                        .font(.system(size: 13, weight: .semibold))
                    Text("Upload a photo to auto-fill form fields using OCR")
                        .font(.system(size: 11)).foregroundStyle(.secondary)
                    PhotosPicker(selection: $viewModel.selectedPhotoItem, matching: .images) {
                        Label("Choose Photo…", systemImage: "photo")
                    }
                    .buttonStyle(.bordered).controlSize(.small)
                }
                Spacer()
            }
        } label: {
            Label("Photo & OCR", systemImage: "camera.fill")
                .font(.system(size: 12, weight: .semibold))
        }
    }

    // MARK: - Form Helpers

    @ViewBuilder
    private func formSection<C: View>(_ title: String, @ViewBuilder content: () -> C) -> some View {
        GroupBox {
            VStack(alignment: .leading, spacing: 8) { content() }
        } label: {
            Text(title).font(.system(size: 12, weight: .semibold))
        }
    }

    private func fieldRow(_ label: String, text: Binding<String>, icon: String) -> some View {
        HStack {
            Label(label, systemImage: icon)
                .font(.system(size: 12)).foregroundStyle(.secondary)
            Spacer()
            TextField("", text: text)
                .textFieldStyle(.roundedBorder)
                .font(.system(size: 13))
                .frame(maxWidth: 220)
        }
    }

    // MARK: - Save and Load logic moved to AddMedicineViewModel
}

// MARK: - Storage Button

struct StorageButton: View {
    let type: StorageType
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Text(type.icon).font(.system(size: 20))
                Text(type.rawValue)
                    .font(.system(size: 9, weight: .medium))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .foregroundStyle(selected ? type.color : .secondary)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(selected ? type.color.opacity(0.12) : Color.secondary.opacity(0.05))
                    .overlay(RoundedRectangle(cornerRadius: 8)
                        .stroke(selected ? type.color : .clear, lineWidth: 1.5))
            )
        }.buttonStyle(.plain)
    }
}

// MARK: - Storage Sheet

struct StorageSheet: View {
    @State private var iconScale: CGFloat = 0.4
    let medicineName: String
    let type: StorageType
    let onDone: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            ZStack {
                Circle().fill(type.color.opacity(0.12)).frame(width: 100, height: 100)
                Text(type.icon).font(.system(size: 48)).scaleEffect(iconScale)
            }
            .padding(.top, 24)

            Text("Storage Instructions").font(.system(size: 18, weight: .bold, design: .rounded))
            Text("**\(medicineName)** saved!").font(.system(size: 14)).foregroundStyle(.secondary)
            Text(type.instruction).font(.system(size: 14)).multilineTextAlignment(.center)
                .padding(.horizontal, 24).padding(12)
                .background(RoundedRectangle(cornerRadius: 10).fill(type.color.opacity(0.08)))
                .padding(.horizontal, 16)
            Spacer()
            Button("Got it!") { onDone() }
                .buttonStyle(.borderedProminent).tint(type.color).controlSize(.large)
                .padding(.bottom, 24)
        }
        .onAppear {
            withAnimation(AppAnimations.springBouncy.delay(0.15)) { iconScale = 1.0 }
        }
    }
}

// MARK: - Interaction Banner (slides from top)

struct InteractionBanner: View {
    let interaction: DrugInteraction
    let onDismiss: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: interaction.severity.icon)
                .foregroundStyle(interaction.severity.color)
            VStack(alignment: .leading, spacing: 2) {
                Text("⚠️ Drug Interaction Detected")
                    .font(.system(size: 12, weight: .bold))
                Text("\(interaction.drugA) + \(interaction.drugB) — \(interaction.severity.label) severity")
                    .font(.system(size: 11)).foregroundStyle(.secondary)
                Text("Always consult your healthcare provider.")
                    .font(.system(size: 10)).foregroundStyle(.secondary)
            }
            Spacer()
            Button(action: onDismiss) {
                Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
            }.buttonStyle(.plain)
        }
        .padding(12)
        .background(Color(hex: "FEF3C7"))
        .overlay(Rectangle().frame(height: 1), alignment: .bottom)
    }
}

