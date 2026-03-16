import SwiftUI

// MARK: - AppColors

enum AppColors {
    static let teal     = Color(hex: "3BBFAD")
    static let navy     = Color(hex: "1A2B4A")
    static let safe     = Color(hex: "34D399")
    static let warning  = Color(hex: "FBBF24")
    static let critical = Color(hex: "F87171")
    static let neutral  = Color(hex: "6B7280")
}

// MARK: - AppSizes

enum AppSizes {
    static let cardRadius: CGFloat     = 16
    static let smallRadius: CGFloat    = 10
    static let padding: CGFloat        = 16
    static let largePadding: CGFloat   = 24
    static let sidebarWidth: CGFloat   = 220
}

// MARK: - AppAnimations

enum AppAnimations {
    static let spring      = Animation.spring(response: 0.4, dampingFraction: 0.7)
    static let springBouncy = Animation.spring(response: 0.5, dampingFraction: 0.6)
    static let smooth      = Animation.easeInOut(duration: 0.25)
}

// MARK: - Color + Hex

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: (a,r,g,b) = (255,(int>>8)*17,(int>>4 & 0xF)*17,(int & 0xF)*17)
        case 6: (a,r,g,b) = (255, int>>16, int>>8 & 0xFF, int & 0xFF)
        case 8: (a,r,g,b) = (int>>24, int>>16 & 0xFF, int>>8 & 0xFF, int & 0xFF)
        default:(a,r,g,b) = (255, 0, 0, 0)
        }
        self.init(.sRGB,
                  red:   Double(r)/255,
                  green: Double(g)/255,
                  blue:  Double(b)/255,
                  opacity: Double(a)/255)
    }
}

// MARK: - View Modifiers

struct CardStyle: ViewModifier {
    @Environment(\.colorScheme) var cs
    var padding: CGFloat = AppSizes.padding
    var hovered: Bool = false

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: AppSizes.cardRadius)
                    .fill(cs == .dark
                          ? Color(white: 0.14)
                          : Color.white)
                    .shadow(
                        color: Color.black.opacity(hovered ? 0.14 : 0.07),
                        radius: hovered ? 14 : 8, x: 0, y: hovered ? 6 : 3
                    )
            )
            .animation(AppAnimations.smooth, value: hovered)
    }
}

struct GlassCard: ViewModifier {
    @Environment(\.colorScheme) var cs
    var tint: Color = AppColors.teal

    func body(content: Content) -> some View {
        content
            .padding(AppSizes.padding)
            .background(
                RoundedRectangle(cornerRadius: AppSizes.cardRadius)
                    .fill(
                        LinearGradient(
                            colors: [tint.opacity(cs == .dark ? 0.25 : 0.12),
                                     tint.opacity(cs == .dark ? 0.08 : 0.04)],
                            startPoint: .topLeading, endPoint: .bottomTrailing
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: AppSizes.cardRadius)
                            .stroke(tint.opacity(0.25), lineWidth: 1)
                    )
                    .shadow(color: tint.opacity(0.15), radius: 10, y: 4)
            )
    }
}

extension View {
    func cardStyle(padding: CGFloat = AppSizes.padding, hovered: Bool = false) -> some View {
        modifier(CardStyle(padding: padding, hovered: hovered))
    }
    func glassCard(tint: Color = AppColors.teal) -> some View {
        modifier(GlassCard(tint: tint))
    }
}

