import SwiftUI
import SwiftData


enum MedFilter: String, CaseIterable {
    case all = "All", active = "Active", expiringSoon = "Expiring Soon",
         expired = "Expired", prescribed = "Prescribed"
}

struct MedicinesView: View {
    @Query(sort: \Medicine.name) private var medicines: [Medicine]
    @Environment(\.modelContext) private var context
    @State private var viewModel = MedicinesViewModel()

    var body: some View {
        VStack(spacing: 0) {
            // Toolbar
            VStack(spacing: 8) {
                HStack {
                    Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                    TextField("Search medicines...", text: $viewModel.search)
                        .textFieldStyle(.plain)
                }
                .padding(8)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color.secondary.opacity(0.08)))

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(MedFilter.allCases, id: \.self) { f in
                            FilterPill(title: f.rawValue, selected: viewModel.filter == f) {
                                withAnimation(AppAnimations.spring) { viewModel.filter = f }
                            }
                        }
                    }
                }
            }
            .padding(12)

            Divider()

            let filtered = viewModel.filteredMedicines(from: medicines)
            if filtered.isEmpty {
                EmptyMedView(showAdd: $viewModel.showAdd)
            } else {
                List(filtered, id: \.id) { med in
                    MedicineListRow(medicine: med)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            viewModel.selectMedicine(med)
                        }
                        .swipeActions(edge: .trailing) {
                            Button("Delete", role: .destructive) { viewModel.delete(med, context: context) }
                            Button("Taken") { viewModel.markTaken(med, context: context) }.tint(AppColors.teal)
                        }
                }
                .listStyle(.plain)
            }
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { viewModel.showAdd = true } label: {
                    Label("Add Medicine", systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $viewModel.showAdd) {
            NavigationStack { AddMedicineView(medicine: nil) }
        }
        .sheet(isPresented: $viewModel.showMedDetail) {
            if let med = viewModel.selectedMed {
                NavigationStack {
                    MedicineDetailPanel(medicine: med, onEdit: {
                        viewModel.showMedDetail = false
                        DispatchQueue.main.asyncAfter(deadline: .now()+0.3) {
                            viewModel.showDetail = true
                        }
                    }, onDelete: {
                        viewModel.delete(med, context: context)
                        viewModel.selectedMed = nil
                        viewModel.showMedDetail = false
                    })
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Done") { viewModel.showMedDetail = false }
                        }
                    }
                }
            } else {
                EmptyView()
            }
        }
        .sheet(isPresented: $viewModel.showDetail) {
            if let med = viewModel.selectedMed {
                NavigationStack { AddMedicineView(medicine: med) }
            } else {
                EmptyView()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .showAddMedicine)) { _ in
            viewModel.showAdd = true
        }
    }
}

// MARK: - List Row

struct MedicineListRow: View {
    let medicine: Medicine

    var body: some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(medicine.storageTypeEnum.color.opacity(0.12))
                    .frame(width: 32, height: 32)
                Text(medicine.storageTypeEnum.icon)
                    .font(.system(size: 14))
            }

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Text(medicine.name)
                        .font(.system(size: 13, weight: .semibold))
                        .lineLimit(1)
                    if medicine.isPrescribed {
                        Text("Rx").font(.system(size: 9, weight: .bold))
                            .foregroundStyle(.white).padding(.horizontal,4).padding(.vertical,1)
                            .background(Capsule().fill(AppColors.teal))
                    }
                }
                Text("\(medicine.dosage) · \(medicine.frequency)× daily")
                    .font(.system(size: 11)).foregroundStyle(.secondary)
            }

            Spacer()
            ExpiryChip(status: medicine.expiryStatus, days: medicine.daysUntilExpiry)
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Detail Panel

struct MedicineDetailPanel: View {
    let medicine: Medicine
    let onEdit: () -> Void
    let onDelete: () -> Void
    @Environment(\.modelContext) private var context

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header
                HStack(alignment: .top, spacing: 16) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 16)
                            .fill(medicine.storageTypeEnum.color.opacity(0.12))
                            .frame(width: 64, height: 64)
                        Text(medicine.storageTypeEnum.icon)
                            .font(.system(size: 32))
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 8) {
                            Text(medicine.name)
                                .font(.system(size: 22, weight: .bold, design: .rounded))
                            if medicine.isPrescribed {
                                Label("Rx", systemImage: "cross.case.fill")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(AppColors.teal)
                            }
                        }
                        if !medicine.brand.isEmpty {
                            Text(medicine.brand).font(.system(size: 14)).foregroundStyle(.secondary)
                        }
                        ExpiryChip(status: medicine.expiryStatus, days: medicine.daysUntilExpiry)
                    }
                    Spacer()
                }
                .padding(AppSizes.padding)
                .glassCard()

                // Action buttons
                HStack(spacing: 12) {
                    Button("Edit", action: onEdit).buttonStyle(.bordered)
                    Button("Delete", role: .destructive, action: onDelete).buttonStyle(.bordered)
                }

                // Info grid
                let info: [(String, String, String)] = [
                    ("pill.fill", "Dosage", medicine.dosage),
                    ("clock.fill", "Frequency", "\(medicine.frequency)× daily"),
                    ("calendar", "Start Date", medicine.startDate.formatted("dd MMM yyyy")),
                    ("calendar.badge.exclamationmark", "Expires", medicine.expiryDate.formatted("dd MMM yyyy")),
                    ("stethoscope", "Doctor", medicine.doctorName.isEmpty ? "—" : medicine.doctorName),
                    (medicine.storageTypeEnum.icon == "🧊" ? "thermometer.snowflake" : "thermometer",
                     "Storage", medicine.storageType),
                ]
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(Array(info.enumerated()), id: \.offset) { _, item in
                        detailCell(icon: item.0, label: item.1, value: item.2)
                    }
                }

                // Course progress
                if let end = medicine.endDate {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("Course Progress", systemImage: "chart.bar.fill")
                            .font(.system(size: 13, weight: .semibold))
                        ProgressView(value: medicine.courseProgress)
                            .tint(AppColors.teal)
                        HStack {
                            Text("Started: \(medicine.startDate.formatted("dd MMM"))")
                            Spacer()
                            if let days = medicine.daysRemainingInCourse {
                                Text("\(max(0,days)) days left")
                            }
                            Spacer()
                            Text("Ends: \(end.formatted("dd MMM"))")
                        }
                        .font(.system(size: 11)).foregroundStyle(.secondary)
                    }
                    .padding(AppSizes.padding).cardStyle(padding: 0)
                }

                // Storage instruction
                VStack(alignment: .leading, spacing: 6) {
                    Label("Storage Instructions", systemImage: "info.circle.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(medicine.storageTypeEnum.color)
                    Text("\(medicine.storageTypeEnum.icon) \(medicine.storageTypeEnum.instruction)")
                        .font(.system(size: 13))
                }
                .padding(AppSizes.padding)
                .background(RoundedRectangle(cornerRadius: 10)
                    .fill(medicine.storageTypeEnum.color.opacity(0.08)))

                // Notes
                if !medicine.notes.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Label("Notes", systemImage: "note.text")
                            .font(.system(size: 13, weight: .semibold))
                        Text(medicine.notes).font(.system(size: 13)).foregroundStyle(.secondary)
                    }
                    .padding(AppSizes.padding).cardStyle(padding: 0)
                }

                // Mark taken button
                if !medicine.isTakenToday {
                    Button {
                        medicine.takenLog.append(Date())
                        try? context.save()
                    } label: {
                        Label("Mark as Taken Today", systemImage: "checkmark.circle.fill")
                            .font(.system(size: 14, weight: .semibold))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent).tint(AppColors.teal).controlSize(.large)
                } else {
                    Label("Taken today ✓", systemImage: "checkmark.circle.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(AppColors.safe)
                        .frame(maxWidth: .infinity)
                        .padding()
                }
            }
            .padding(AppSizes.largePadding)
        }
    }

    private func detailCell(icon: String, label: String, value: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon).font(.system(size: 14)).foregroundStyle(AppColors.teal).frame(width: 18)
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(.system(size: 10, weight: .semibold)).foregroundStyle(.secondary)
                Text(value).font(.system(size: 13)).foregroundStyle(AppColors.navy)
            }
            Spacer()
        }
        .padding(10).cardStyle(padding: 0)
    }
}

struct MedicineEmptyDetail: View {
    @State private var scale: CGFloat = 1.0
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "pill.fill")
                .font(.system(size: 52))
                .foregroundStyle(AppColors.teal.opacity(0.25))
                .scaleEffect(scale)
                .animation(.easeInOut(duration: 2).repeatForever(autoreverses: true), value: scale)
            Text("Select a medicine").font(.system(size: 16)).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear { scale = 1.08 }
    }
}

// MARK: - Filter Pill

struct FilterPill: View {
    let title: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 12, weight: selected ? .semibold : .regular))
                .foregroundStyle(selected ? .white : .primary)
                .padding(.horizontal, 12).padding(.vertical, 5)
                .background(Capsule().fill(selected ? AppColors.teal : Color.secondary.opacity(0.1)))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Empty State

struct EmptyMedView: View {
    @Binding var showAdd: Bool
    @State private var bounce: CGFloat = 1.0

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "pills.fill")
                .font(.system(size: 48))
                .foregroundStyle(AppColors.teal.opacity(0.3))
                .scaleEffect(bounce)
                .animation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true), value: bounce)
            Text("No medicines yet").font(.system(size: 16, weight: .semibold)).foregroundStyle(.secondary)
            Button("Add Your First Medicine") { showAdd = true }.buttonStyle(.borderedProminent).tint(AppColors.teal)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear { bounce = 1.06 }
    }
}

