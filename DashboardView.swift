import SwiftUI
import SwiftData

struct DashboardView: View {
    @Query private var medicines: [Medicine]
    @Query private var profiles: [UserProfile]
    @Environment(\.modelContext) private var context

    @State private var viewModel = DashboardViewModel()

    private var profile: UserProfile? { profiles.first }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Dashboard")
                            .font(.system(size: 28, weight: .bold, design: .rounded))
                        Text(viewModel.welcomeMessage(for: profile))
                            .font(.system(size: 14))
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                .padding(.horizontal, AppSizes.largePadding)
                .padding(.top, 10)

                // Stats Grid
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                    StatCard(title: "Active Meds", value: "\(viewModel.activeCount(for: medicines))", icon: "pill.fill", color: AppColors.teal)
                    StatCard(title: "Taken Today", value: "\(viewModel.takenCount(for: medicines))", icon: "checkmark.circle.fill", color: AppColors.safe)
                    StatCard(title: "Expiring Soon", value: "\(viewModel.expiringCount(for: medicines))", icon: "calendar.badge.exclamationmark", color: AppColors.warning)
                    StatCard(title: "Low Stock", value: "\(viewModel.lowStockCount(for: medicines))", icon: "cart.fill", color: AppColors.critical)
                }
                .padding(.horizontal, AppSizes.largePadding)

                // Today's Medicines
                VStack(alignment: .leading, spacing: 12) {
                    Text("Today's Schedule")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .padding(.horizontal, AppSizes.largePadding)

                    let todayMeds = viewModel.todayMeds(for: medicines)
                    if todayMeds.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "calendar.badge.clock")
                                .font(.system(size: 32))
                                .foregroundStyle(AppColors.teal.opacity(0.3))
                            Text("No medicines scheduled for today.")
                                .font(.system(size: 14))
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(40)
                        .cardStyle()
                        .padding(.horizontal, AppSizes.largePadding)
                    } else {
                        ForEach(todayMeds) { med in
                            VStack(spacing: 0) {
                                HStack(spacing: 12) {
                                    ZStack {
                                        Circle()
                                            .fill(med.storageTypeEnum.color.opacity(0.15))
                                            .frame(width: 40, height: 40)
                                        Text(med.storageTypeEnum.icon)
                                            .font(.system(size: 18))
                                    }
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(med.name)
                                            .font(.system(size: 15, weight: .semibold))
                                        Text("\(med.dosage) • \(med.frequency)x daily")
                                            .font(.system(size: 12))
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    if med.isTakenToday {
                                        Image(systemName: "checkmark.circle.fill")
                                            .font(.system(size: 24))
                                            .foregroundStyle(AppColors.safe)
                                    } else {
                                        Button {
                                            viewModel.markAsTaken(medicine: med, context: context)
                                        } label: {
                                            Image(systemName: "circle")
                                                .font(.system(size: 24))
                                                .foregroundStyle(AppColors.teal)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                                .padding(16)
                            }
                            .cardStyle(padding: 0)
                            .padding(.horizontal, AppSizes.largePadding)
                            .padding(.bottom, 8)
                        }
                    }
                }
                .padding(.top, 10)

                Spacer(minLength: 40)
            }
        }
        .background(Color(.systemGroupedBackground))
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                ZStack {
                    Circle()
                        .fill(color.opacity(0.15))
                        .frame(width: 32, height: 32)
                    Image(systemName: icon)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(color)
                }
                Spacer()
                Text(value)
                    .font(.system(size: 24, weight: .bold, design: .rounded))
            }
            Text(title)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: AppSizes.cardRadius)
                .fill(Color(UIColor.secondarySystemGroupedBackground))
                .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 4)
        )
    }
}
