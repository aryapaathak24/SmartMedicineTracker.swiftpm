import SwiftUI
import SwiftData

// MARK: - Sidebar Items

enum SidebarItem: String, CaseIterable, Identifiable {
    case dashboard  = "Dashboard"
    case medicines  = "My Medicines"
    case conditions = "Condition Profile"
    case reminders  = "Reminders & Alerts"
    case profile    = "Settings"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .dashboard:  return "house.fill"
        case .medicines:  return "pill.fill"
        case .conditions: return "heart.text.square.fill"
        case .reminders:  return "bell.fill"
        case .profile:    return "gearshape.fill"
        }
    }

    var color: Color {
        switch self {
        case .dashboard:  return AppColors.teal
        case .medicines:  return Color(hex: "5B8AF0")
        case .conditions: return Color(hex: "F05D5E")
        case .reminders:  return Color(hex: "F0A535")
        case .profile:    return Color(hex: "8B5CF6")
        }
    }
}

// MARK: - RootView

struct RootView: View {
    @Query private var profiles: [UserProfile]
    @Environment(\.modelContext) private var context
    @State private var selectedItem: SidebarItem? = .dashboard
    @State private var showOnboarding = !UserDefaults.standard.bool(forKey: "hasLaunched")
    @State private var columnVisibility = NavigationSplitViewVisibility.automatic

    var body: some View {
        Group {
            if showOnboarding {
                OnboardingView(isShowing: $showOnboarding)
                    .onDisappear { ensureProfile() }
            } else {
                NavigationSplitView(columnVisibility: $columnVisibility) {
                    Sidebar(selectedItem: $selectedItem)
                } detail: {
                    DetailContent(selectedItem: selectedItem ?? .dashboard)
                }
                .navigationSplitViewStyle(.balanced)
            }
        }
        .onAppear { ensureProfile() }
    }

    private func ensureProfile() {
        if profiles.isEmpty {
            let p = UserProfile(name: "", dateOfBirth: Date())
            context.insert(p)
            try? context.save()
        }
    }
}

// MARK: - Sidebar

struct Sidebar: View {
    @Binding var selectedItem: SidebarItem?
    @Query private var medicines: [Medicine]

    private var expiringCount: Int { medicines.filter { $0.isExpiringSoon }.count }
    private var restockCount: Int { medicines.filter { $0.isPrescribed && $0.estimatedDaysRemaining <= 5 }.count }

    var body: some View {
        List(SidebarItem.allCases, selection: $selectedItem) { item in
            SidebarRow(item: item,
                       badgeCount: badgeCount(for: item))
                .tag(item)
        }
        .listStyle(.sidebar)
        .navigationTitle("Smart Medicine")
    }

    private func badgeCount(for item: SidebarItem) -> Int {
        switch item {
        case .medicines:  return expiringCount
        case .reminders:  return restockCount
        default:          return 0
        }
    }
}

struct SidebarRow: View {
    let item: SidebarItem
    let badgeCount: Int

    var body: some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 7)
                    .fill(item.color.opacity(0.15))
                    .frame(width: 28, height: 28)
                Image(systemName: item.icon)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(item.color)
            }

            Text(item.rawValue)
                .font(.system(size: 13, weight: .medium))

            Spacer()

            if badgeCount > 0 {
                Text("\(badgeCount)")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(AppColors.critical))
            }
        }
        .padding(.vertical, 3)
    }
}

// MARK: - Detail Content

struct DetailContent: View {
    let selectedItem: SidebarItem

    var body: some View {
        switch selectedItem {
        case .dashboard:  DashboardView()
        case .medicines:  MedicinesView()
        case .conditions: ConditionProfileView()
        case .reminders:  RemindersView()
        case .profile:    ProfileSettingsView()
        }
    }
}
