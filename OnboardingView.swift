import SwiftUI

struct OnboardingView: View {
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Binding var isShowing: Bool
    @State private var page = 0
    @State private var pillScale: CGFloat = 0.3
    @State private var pillOpacity: Double = 0
    @State private var breathe: CGFloat = 1.0

    let pages: [(String, String, String, Color)] = [
        ("Smart Medicine\nTracker", "Your personal health companion", "pill.fill", AppColors.teal),
        ("Never Miss a Dose", "Smart reminders adapted for your schedule", "bell.badge.fill", Color(hex:"5B8AF0")),
        ("Stay Safe", "Drug interaction checks & expiry alerts", "shield.checkered", Color(hex:"F0A535")),
        ("Emergency PDF", "One-tap export of your full medical profile", "doc.text.fill", Color(hex:"8B5CF6"))
    ]

    var body: some View {
        let isCompact = sizeClass == .compact
        let layout = isCompact ? AnyLayout(VStackLayout(spacing: 0)) : AnyLayout(HStackLayout(spacing: 0))

        layout {
            // Left / Top - animated hero
            ZStack {
                LinearGradient(
                    colors: [pages[page].3.opacity(0.15), pages[page].3.opacity(0.05)],
                    startPoint: .topLeading, endPoint: .bottomTrailing)
                    .ignoresSafeArea(edges: isCompact ? .top : .all)

                ForEach(0..<3) { i in
                    Circle()
                        .fill(pages[page].3.opacity(0.07 - Double(i)*0.02))
                        .frame(width: CGFloat(180 + i*60))
                        .scaleEffect(breathe)
                        .animation(.easeInOut(duration: 2).repeatForever(autoreverses: true).delay(Double(i)*0.4),
                                   value: breathe)
                }

                RoundedRectangle(cornerRadius: 32)
                    .fill(LinearGradient(colors: [pages[page].3, pages[page].3.opacity(0.7)],
                                        startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 100, height: 100)
                    .shadow(color: pages[page].3.opacity(0.4), radius: 20, y: 8)
                    .overlay(
                        Image(systemName: pages[page].2)
                            .font(.system(size: 44, weight: .semibold))
                            .foregroundStyle(.white)
                    )
                    .scaleEffect(pillScale)
                    .opacity(pillOpacity)
            }
            .frame(width: isCompact ? nil : 280)
            .frame(maxWidth: isCompact ? .infinity : 280, maxHeight: isCompact ? .infinity : .infinity)

            // Right - content
            VStack(alignment: .leading, spacing: 24) {
                Spacer()

                VStack(alignment: .leading, spacing: 10) {
                    Text(pages[page].0)
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundStyle(AppColors.navy)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(pages[page].1)
                        .font(.system(size: 15))
                        .foregroundStyle(.secondary)
                }

                // Dots
                HStack(spacing: 6) {
                    ForEach(pages.indices, id: \.self) { i in
                        Capsule()
                            .fill(i == page ? pages[page].3 : Color.secondary.opacity(0.25))
                            .frame(width: i == page ? 20 : 6, height: 6)
                            .animation(AppAnimations.spring, value: page)
                    }
                }

                Spacer()

                // Buttons
                HStack(spacing: 10) {
                    if page > 0 {
                        Button("Back") {
                            animateOut(); withAnimation(AppAnimations.spring) { page -= 1 }
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button(page < pages.count-1 ? "Continue →" : "Get Started") {
                        if page < pages.count-1 {
                            animateOut()
                            withAnimation(AppAnimations.spring) { page += 1 }
                        } else {
                            UserDefaults.standard.set(true, forKey: "hasLaunched")
                            withAnimation(AppAnimations.spring) { isShowing = false }
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(pages[page].3)
                    .controlSize(.large)
                    .keyboardShortcut(.defaultAction)
                }
            }
            .padding(isCompact ? 24 : 36)
            .frame(width: isCompact ? nil : 420)
            .frame(maxWidth: isCompact ? .infinity : 420, maxHeight: isCompact ? .infinity : .infinity)
        }
        .frame(maxWidth: isCompact ? .infinity : 700, maxHeight: isCompact ? .infinity : 600)
        .background(.background)
        .onAppear { animateIn() }
        .onChange(of: page) { _ in animateIn() }
    }

    private func animateIn() {
        pillScale = 0.3; pillOpacity = 0; breathe = 1.0
        withAnimation(AppAnimations.springBouncy.delay(0.1)) {
            pillScale = 1.0; pillOpacity = 1
        }
        DispatchQueue.main.asyncAfter(deadline: .now()+0.4) {
            withAnimation { breathe = 1.06 }
        }
    }

    private func animateOut() {
        withAnimation(.easeIn(duration: 0.15)) { pillOpacity = 0.5; pillScale = 0.85 }
    }
}
