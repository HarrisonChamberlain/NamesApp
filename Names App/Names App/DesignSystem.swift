//
//  DesignSystem.swift
//  Names App
//
//  Design system for warm editorial aesthetic
//

import SwiftUI

// MARK: - Color Palette

struct AppColors {
    // Backgrounds
    static let warmCream = Color(red: 0.96, green: 0.93, blue: 0.88)
    static let cardBackground = Color(red: 1.0, green: 0.99, blue: 0.96)
    static let deepCharcoal = Color(red: 0.13, green: 0.11, blue: 0.10)

    // Input field background — distinct from card and page
    static let inputBackground = Color(red: 0.94, green: 0.91, blue: 0.86)

    // Primary accent — terracotta
    static let terracotta = Color(red: 0.82, green: 0.42, blue: 0.32)
    static let terracottaLight = Color(red: 0.82, green: 0.42, blue: 0.32).opacity(0.12)

    // Secondary accent — sage
    static let sage = Color(red: 0.50, green: 0.62, blue: 0.48)
    static let sageLight = Color(red: 0.50, green: 0.62, blue: 0.48).opacity(0.12)

    // Text
    static let textPrimary = Color(red: 0.15, green: 0.12, blue: 0.10)
    static let textSecondary = Color(red: 0.40, green: 0.36, blue: 0.33)
    static let textTertiary = Color(red: 0.52, green: 0.48, blue: 0.44)

    // Refined group colors
    static let dustyBlue = Color(red: 0.42, green: 0.55, blue: 0.70)
    static let sageGreen = Color(red: 0.50, green: 0.62, blue: 0.48)
    static let amber = Color(red: 0.82, green: 0.62, blue: 0.32)
    static let plum = Color(red: 0.58, green: 0.42, blue: 0.62)
    static let terracottaGroup = Color(red: 0.78, green: 0.42, blue: 0.38)
    static let blush = Color(red: 0.80, green: 0.55, blue: 0.58)
    static let honey = Color(red: 0.85, green: 0.75, blue: 0.38)
    static let seafoam = Color(red: 0.40, green: 0.62, blue: 0.58)

    // Status
    static let success = Color(red: 0.45, green: 0.68, blue: 0.45)
    static let warning = Color(red: 0.85, green: 0.65, blue: 0.35)
    static let error = Color(red: 0.78, green: 0.38, blue: 0.35)

    // Favorite
    static let favoriteGold = Color(red: 0.85, green: 0.72, blue: 0.32)

    /// Refined group color from string key
    static func groupColor(for key: String) -> Color {
        switch key {
        case "blue": return dustyBlue
        case "green": return sageGreen
        case "orange": return amber
        case "purple": return plum
        case "red": return terracottaGroup
        case "pink": return blush
        case "yellow": return honey
        case "teal": return seafoam
        default: return dustyBlue
        }
    }
}

// MARK: - Typography

struct AppTypography {
    static let largeTitle = Font.system(size: 32, weight: .bold, design: .rounded)
    static let title = Font.system(size: 24, weight: .bold, design: .rounded)
    static let title2 = Font.system(size: 20, weight: .semibold, design: .rounded)
    static let title3 = Font.system(size: 18, weight: .semibold, design: .rounded)
    static let headline = Font.system(size: 16, weight: .semibold, design: .rounded)
    static let body = Font.system(size: 15, weight: .regular, design: .rounded)
    static let callout = Font.system(size: 14, weight: .medium, design: .rounded)
    static let caption = Font.system(size: 12, weight: .medium, design: .rounded)
    static let caption2 = Font.system(size: 11, weight: .regular, design: .rounded)
    static let overline = Font.system(size: 11, weight: .semibold, design: .rounded)
}

// MARK: - Spacing

struct AppSpacing {
    static let xs: CGFloat = 4
    static let sm: CGFloat = 8
    static let md: CGFloat = 12
    static let lg: CGFloat = 16
    static let xl: CGFloat = 20
    static let xxl: CGFloat = 28
    static let xxxl: CGFloat = 40
}

// MARK: - Reusable Components

/// Warm card container
struct WarmCard<Content: View>: View {
    let content: Content
    var padding: CGFloat = AppSpacing.lg

    init(padding: CGFloat = AppSpacing.lg, @ViewBuilder content: () -> Content) {
        self.padding = padding
        self.content = content()
    }

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(AppColors.cardBackground)
                    .shadow(color: Color.black.opacity(0.04), radius: 12, x: 0, y: 4)
                    .shadow(color: Color.black.opacity(0.02), radius: 2, x: 0, y: 1)
            )
    }
}

/// Section label with overline style
struct SectionLabel: View {
    let text: String
    var color: Color = AppColors.textTertiary

    var body: some View {
        Text(text.uppercased())
            .font(AppTypography.overline)
            .foregroundColor(color)
            .tracking(1.5)
    }
}

/// Floating action button
struct FloatingActionButton: View {
    let icon: String
    let action: () -> Void
    var color: Color = AppColors.terracotta

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 22, weight: .semibold))
                .foregroundColor(.white)
                .frame(width: 60, height: 60)
                .background(
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [color, color.opacity(0.85)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .shadow(color: color.opacity(0.35), radius: 12, x: 0, y: 6)
                )
        }
    }
}

/// Person avatar component
struct PersonAvatar: View {
    let person: Person
    var size: CGFloat = 52

    var body: some View {
        if let photoFileName = person.photoFileName,
           let image = ImageManager.shared.loadImage(fileName: photoFileName) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: size, height: size)
                .clipShape(RoundedRectangle(cornerRadius: size * 0.3))
        } else {
            ZStack {
                RoundedRectangle(cornerRadius: size * 0.3)
                    .fill(
                        LinearGradient(
                            colors: [AppColors.terracotta.opacity(0.15), AppColors.terracotta.opacity(0.08)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                Text(person.name.prefix(1).uppercased())
                    .font(.system(size: size * 0.4, weight: .bold, design: .rounded))
                    .foregroundColor(AppColors.terracotta.opacity(0.7))
            }
            .frame(width: size, height: size)
        }
    }
}

/// Group badge pill
struct GroupBadge: View {
    let group: Group
    var compact: Bool = false

    var body: some View {
        let color = AppColors.groupColor(for: group.color)
        HStack(spacing: 5) {
            Circle()
                .fill(color)
                .frame(width: compact ? 6 : 8, height: compact ? 6 : 8)
            Text(group.name)
                .font(compact ? AppTypography.caption2 : AppTypography.caption)
                .foregroundColor(color)
        }
        .padding(.horizontal, compact ? 8 : 10)
        .padding(.vertical, compact ? 3 : 5)
        .background(
            Capsule()
                .fill(color.opacity(0.10))
        )
    }
}

/// Warm background modifier
struct WarmBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(AppColors.warmCream.ignoresSafeArea())
    }
}

extension View {
    func warmBackground() -> some View {
        modifier(WarmBackground())
    }
}

/// Empty state view
struct WarmEmptyState: View {
    let icon: String
    let title: String
    let subtitle: String

    var body: some View {
        VStack(spacing: AppSpacing.lg) {
            Image(systemName: icon)
                .font(.system(size: 48, weight: .light))
                .foregroundColor(AppColors.textTertiary.opacity(0.5))
            Text(title)
                .font(AppTypography.title2)
                .foregroundColor(AppColors.textSecondary)
            Text(subtitle)
                .font(AppTypography.body)
                .foregroundColor(AppColors.textTertiary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
    }
}

/// Animated press-down button style
struct WarmButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

/// Primary action button
struct PrimaryButton: View {
    let title: String
    let icon: String
    var color: Color = AppColors.terracotta
    var isEnabled: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                Text(title)
                    .font(AppTypography.headline)
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(
                        isEnabled ?
                        LinearGradient(colors: [color, color.opacity(0.85)], startPoint: .topLeading, endPoint: .bottomTrailing) :
                        LinearGradient(colors: [Color.gray.opacity(0.4), Color.gray.opacity(0.3)], startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
                    .shadow(color: isEnabled ? color.opacity(0.25) : .clear, radius: 12, x: 0, y: 6)
            )
        }
        .disabled(!isEnabled)
        .buttonStyle(WarmButtonStyle())
    }
}

/// Add Group color picker palette
struct AppGroupColors {
    static let all: [(String, Color)] = [
        ("blue", AppColors.dustyBlue),
        ("green", AppColors.sageGreen),
        ("orange", AppColors.amber),
        ("purple", AppColors.plum),
        ("red", AppColors.terracottaGroup),
        ("pink", AppColors.blush),
        ("yellow", AppColors.honey),
        ("teal", AppColors.seafoam)
    ]
}
