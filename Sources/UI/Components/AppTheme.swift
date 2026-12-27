import SwiftUI
import Observation

public enum AccentSwatch: String, CaseIterable, Identifiable, Codable {
    case electricCyan = "Electric Cyan"
    case crimsonPulse = "Crimson Pulse"
    case emeraldMatrix = "Emerald Matrix"
    case amberVolt = "Amber Volt"
    case violetArc = "Violet Arc"

    public var id: String { rawValue }

    public var color: Color {
        switch self {
        case .electricCyan: return Color(red: 0.12, green: 0.78, blue: 0.96)
        case .crimsonPulse: return Color(red: 0.96, green: 0.24, blue: 0.36)
        case .emeraldMatrix: return Color(red: 0.18, green: 0.86, blue: 0.52)
        case .amberVolt: return Color(red: 0.98, green: 0.68, blue: 0.14)
        case .violetArc: return Color(red: 0.66, green: 0.42, blue: 0.98)
        }
    }
}

public enum AppearancePreference: String, CaseIterable, Identifiable, Codable {
    case system = "System"
    case dark = "Dark"
    case light = "Light"

    public var id: String { rawValue }

    public var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .dark: return .dark
        case .light: return .light
        }
    }
}

@Observable
public final class AppThemeManager {
    public var swatch: AccentSwatch = .electricCyan
    public var appearance: AppearancePreference = .dark
    public var oledBlackBackground: Bool = true
}

public struct GlassCardModifier: ViewModifier {
    let accent: Color

    public func body(content: Content) -> some View {
        content
            .padding(14)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(accent.opacity(0.22), lineWidth: 1)
            )
    }
}

public extension View {
    func glassCard(accent: Color = .cyan) -> some View {
        modifier(GlassCardModifier(accent: accent))
    }
}
