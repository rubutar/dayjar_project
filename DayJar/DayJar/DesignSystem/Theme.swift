import SwiftUI

enum Theme {
    static let accent = Color("AccentColor")

    static func accentPressed(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: 0x6C91B0) : Color(hex: 0x3D5C78)
    }

    static func base(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: 0x0F1216) : Color(hex: 0xF4F6F8)
    }

    static func surface1(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: 0x161A1F) : Color(hex: 0xFFFFFF)
    }

    static func surface2(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: 0x1D2229) : Color(hex: 0xEBEEF2)
    }

    static func textPrimary(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: 0xE4E8ED) : Color(hex: 0x1A1F26)
    }

    static func textSecondary(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: 0x9AA3AE) : Color(hex: 0x5B6470)
    }

    static func textMuted(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: 0x7A828C) : Color(hex: 0x8A929C)
    }

    static func hairline(_ scheme: ColorScheme) -> Color {
        (scheme == .dark ? Color(hex: 0xE4E8ED) : Color(hex: 0x1A1F26)).opacity(0.08)
    }

    static func jarOutline(_ scheme: ColorScheme) -> Color {
        accent.opacity(scheme == .dark ? 0.22 : 0.18)
    }

    static func destructive(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: 0xE5665F) : Color(hex: 0xC93F3A)
    }
}

extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}
