import SwiftUI
import SwiftData

struct RemindersView: View {
    @Query private var medicines: [Medicine]
    @Environment(\.modelContext) private var context
    @State private var segment = 0

    var body: some View {
        VStack(spacing: 0) {
            // Segment picker
            Picker("", selection: $segment) {
                Text("Reminders").tag(0)
                Text("Restock").tag(1)
                Text("Dose Log").tag(2)
            }
            .pickerStyle(.segmented)
            .padding(14)

            Divider()

            Group {
                switch segment {
                case 0: remindersTab
                case 1: restockTab
                case 2: logTab
                default: EmptyView()
                }
            }
        }
        .background(Color(.systemGroupedBackground))
    }

    // MARK: - Reminders Tab

    private var remindersTab: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Expiry alerts
                let expiring = medicines.filter { $0.isExpiringSoon || $0.isExpired }
                if !expiring.isEmpty {
                    sectionHeader("⚠️ Expiry Alerts", color: AppColors.warning)
                    ForEach(expiring) { med in expiryRow(med) }
                }

                sectionHeader("🔔 Medicine Reminders", color: AppColors.teal)
                if medicines.isEmpty {
                    Text("No medicines added yet")
                        .font(.system(size: 13)).foregroundStyle(.secondary).padding(.leading, 4)
                } else {
                    ForEach(medicines) { med in reminderToggleRow(med) }
                }
            }
            .padding(AppSizes.largePadding)
        }
    }

    private func sectionHeader(_ title: String, color: Color) -> some View {
        Text(title)
            .font(.system(size: 14, weight: .bold, design: .rounded))
            .foregroundStyle(color)
    }

    private func expiryRow(_ med: Medicine) -> some View {
        HStack(spacing: 12) {
            Circle().fill(med.expiryStatus.color).frame(width: 8, height: 8)
            VStack(alignment: .leading, spacing: 2) {
                Text(med.name).font(.system(size: 13, weight: .semibold))
                Text(med.isExpired
                     ? "Expired on \(med.expiryDate.formatted("dd MMM yyyy"))"
                     : "Expires in \(med.daysUntilExpiry) days")
                    .font(.system(size: 11)).foregroundStyle(med.expiryStatus.color)
            }
            Spacer()
            ExpiryChip(status: med.expiryStatus, days: med.daysUntilExpiry)
        }
        .padding(10).cardStyle(padding: 0)
    }

    private func reminderToggleRow(_ med: Medicine) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(med.name).font(.system(size: 13, weight: .semibold))
                if med.reminderTimes.isEmpty {
                    Text("No reminder set").font(.system(size: 11)).foregroundStyle(.secondary)
                } else {
                    Text(med.reminderTimes.map {
                        DateFormatter.localizedString(from: $0, dateStyle: .none, timeStyle: .short)
                    }.joined(separator: ", "))
                    .font(.system(size: 11)).foregroundStyle(AppColors.teal)
                }
            }
            Spacer()
            Toggle("", isOn: Binding(
                get: { !med.reminderTimes.isEmpty },
                set: { on in
                    if on { NotificationService.shared.scheduleMedicineReminders(for: med) }
                    else  { NotificationService.shared.removeMedicineNotifications(for: med.id.uuidString) }
                }
            )).tint(AppColors.teal)
        }
        .padding(10).cardStyle(padding: 0)
    }

    // MARK: - Restock Tab

    private var restockTab: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                let prescribed = medicines.filter { $0.isPrescribed }
                if prescribed.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "cart.badge.plus").font(.system(size: 44))
                            .foregroundStyle(AppColors.teal.opacity(0.3))
                        Text("No prescribed medicines")
                            .font(.system(size: 14)).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity).padding(60)
                } else {
                    ForEach(prescribed) { med in restockRow(med) }
                }
            }
            .padding(AppSizes.largePadding)
        }
    }

    private func restockRow(_ med: Medicine) -> some View {
        let days = med.estimatedDaysRemaining
        let color = days <= 3 ? AppColors.critical : days <= 5 ? AppColors.warning : AppColors.safe

        return HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 8).fill(color.opacity(0.12)).frame(width: 38, height: 38)
                Image(systemName: "cart.fill").font(.system(size: 16)).foregroundStyle(color)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(med.name).font(.system(size: 14, weight: .semibold))
                Text("~\(days) days remaining").font(.system(size: 12)).foregroundStyle(color)
                if let last = med.lastRestockedDate {
                    Text("Last restocked: \(last.formatted("dd MMM yyyy"))")
                        .font(.system(size: 10)).foregroundStyle(.secondary)
                }
            }
            Spacer()
            Button("Mark Restocked") {
                med.lastRestockedDate = Date()
                try? context.save()
            }
            .buttonStyle(.borderedProminent).tint(AppColors.teal).controlSize(.small)
        }
        .padding(10).cardStyle(padding: 0)
    }

    // MARK: - Log Tab

    private var logTab: some View {
        ScrollView {
            VStack(spacing: 16) {
                let logged = medicines.filter { !$0.takenLog.isEmpty }
                if logged.isEmpty {
                    Text("No dose history yet").font(.system(size: 14)).foregroundStyle(.secondary).padding(40)
                } else {
                    ForEach(logged) { med in
                        DoseCalendar(medicine: med)
                    }
                }
            }
            .padding(AppSizes.largePadding)
        }
    }
}

// MARK: - Dose Calendar

struct DoseCalendar: View {
    let medicine: Medicine
    @State private var month = Date()
    private let cal = Calendar.current
    private let cols = Array(repeating: GridItem(.flexible()), count: 7)

    private var takenDays: Set<Int> {
        let c = cal.dateComponents([.year,.month], from: month)
        return Set(medicine.takenLog.filter {
            let dc = cal.dateComponents([.year,.month], from: $0)
            return dc.year == c.year && dc.month == c.month
        }.map { cal.component(.day, from: $0) })
    }

    private var daysInMonth: Int {
        cal.range(of: .day, in: .month, for: month)?.count ?? 30
    }

    private var firstWeekday: Int {
        let c = cal.dateComponents([.year,.month], from: month)
        return cal.component(.weekday, from: cal.date(from: c)!) - 1
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 1) {
                    Text(medicine.name).font(.system(size: 13, weight: .semibold))
                    Text("\(takenDays.count) days taken this month")
                        .font(.system(size: 10)).foregroundStyle(.secondary)
                }
                Spacer()
                HStack(spacing: 8) {
                    Button { month = cal.date(byAdding: .month, value: -1, to: month)! } label: {
                        Image(systemName: "chevron.left").font(.system(size: 11))
                    }.buttonStyle(.plain)
                    Text(month.formatted("MMM yyyy")).font(.system(size: 12, weight: .medium))
                    Button { month = cal.date(byAdding: .month, value: 1, to: month)! } label: {
                        Image(systemName: "chevron.right").font(.system(size: 11))
                    }.buttonStyle(.plain)
                }
            }

            HStack(spacing: 0) {
                ForEach(["S","M","T","W","T","F","S"], id: \.self) { d in
                    Text(d).font(.system(size: 10, weight: .medium)).foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                }
            }

            LazyVGrid(columns: cols, spacing: 3) {
                ForEach(0..<(firstWeekday + daysInMonth), id: \.self) { idx in
                    if idx < firstWeekday {
                        Color.clear.frame(height: 22)
                    } else {
                        let day = idx - firstWeekday + 1
                        let taken = takenDays.contains(day)
                        let today = cal.component(.day, from: Date()) == day
                                    && cal.isDate(month, equalTo: Date(), toGranularity: .month)
                        ZStack {
                            Circle()
                                .fill(taken ? AppColors.teal : today ? AppColors.teal.opacity(0.15) : .clear)
                                .frame(width: 22, height: 22)
                            Text("\(day)")
                                .font(.system(size: 10, weight: taken ? .bold : .regular))
                                .foregroundStyle(taken ? .white : today ? AppColors.teal : .primary)
                        }
                    }
                }
            }
        }
        .padding(12).cardStyle(padding: 0)
    }
}
