//
//  Theme.swift
//  RangePlan
//
//  Design system: meadow palette (light + derived dark), fonts, spacing, formatters.
//  iOS 14 safe — no .foregroundStyle, no Material, dynamic colors via UIColor trait closure.
//

import SwiftUI

// MARK: - Color helpers

extension UIColor {
    convenience init(hex: UInt, alpha: Double = 1.0) {
        let r = CGFloat((hex & 0xFF0000) >> 16) / 255.0
        let g = CGFloat((hex & 0x00FF00) >> 8) / 255.0
        let b = CGFloat(hex & 0x0000FF) / 255.0
        self.init(red: r, green: g, blue: b, alpha: CGFloat(alpha))
    }
}

extension Color {
    init(hex: UInt, alpha: Double = 1.0) {
        self = Color(UIColor(hex: hex, alpha: alpha))
    }

    /// Adaptive color that resolves against the active interface style.
    static func dynamic(light: UInt, dark: UInt) -> Color {
        Color(UIColor { trait in
            trait.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light)
        })
    }
}

// MARK: - Theme tokens

enum Theme {
    // Backgrounds
    static let bg         = Color.dynamic(light: 0xF6FBF3, dark: 0x0E1A0B)
    static let bgDepth    = Color.dynamic(light: 0xE9F3E3, dark: 0x12210D)
    static let surface    = Color.dynamic(light: 0xFFFFFF, dark: 0x16240F)
    static let surfaceAlt = Color.dynamic(light: 0xF1F8EC, dark: 0x1B2C13)
    static let stroke     = Color.dynamic(light: 0xD7E6CC, dark: 0x2C4220)

    // Grass / primary
    static let grass      = Color.dynamic(light: 0x4D9A2A, dark: 0x6FBF4A)
    static let grassDeep  = Color.dynamic(light: 0x3E7E22, dark: 0x4D9A2A)
    static let lime       = Color(hex: 0x84CC16)

    // Earth / second accent
    static let earth      = Color.dynamic(light: 0xA16207, dark: 0xCA8A04)
    static let earthHi    = Color.dynamic(light: 0xCA8A04, dark: 0xE0A92A)

    // Text
    static let textPrimary   = Color.dynamic(light: 0x1F3311, dark: 0xE6F2DD)
    static let textSecondary = Color.dynamic(light: 0x4C6238, dark: 0xA9C49A)
    static let textDisabled  = Color.dynamic(light: 0x8AA078, dark: 0x6E8A5E)
    static let textOnGrass   = Color(hex: 0xFFFFFF)
    static let textOnEarth   = Color(hex: 0xFFF7E0)

    // Status
    static let ready      = Color(hex: 0x22C55E)
    static let resting    = Color.dynamic(light: 0x4D9A2A, dark: 0x6FBF4A)
    static let tired      = Color(hex: 0xF59E0B)
    static let overgraze  = Color(hex: 0xEF4444)

    // Glows / shadows
    static let grassGlow = Color(hex: 0x4D9A2A, alpha: 0.20)
    static let earthGlow = Color(hex: 0xA16207, alpha: 0.15)
    static let shadowCol = Color(hex: 0x1F3311, alpha: 0.08)

    // Gradients
    static var background: LinearGradient {
        LinearGradient(colors: [bg, bgDepth], startPoint: .top, endPoint: .bottom)
    }
    static var grassGradient: LinearGradient {
        LinearGradient(colors: [grass, grassDeep], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    static var earthGradient: LinearGradient {
        LinearGradient(colors: [earthHi, earth], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    // Spacing
    enum Space {
        static let xs: CGFloat = 6
        static let s: CGFloat = 10
        static let m: CGFloat = 16
        static let l: CGFloat = 22
        static let xl: CGFloat = 32
    }

    // Corner radius
    enum Radius {
        static let s: CGFloat = 10
        static let m: CGFloat = 16
        static let l: CGFloat = 24
    }

    // Typography (rounded system)
    static func title(_ size: CGFloat = 26) -> Font { .system(size: size, weight: .bold, design: .rounded) }
    static func heading(_ size: CGFloat = 18) -> Font { .system(size: size, weight: .semibold, design: .rounded) }
    static func body(_ size: CGFloat = 15) -> Font { .system(size: size, weight: .regular, design: .rounded) }
    static func caption(_ size: CGFloat = 12) -> Font { .system(size: size, weight: .medium, design: .rounded) }
}

// MARK: - Formatters (iOS 14 safe — no .formatted())

enum Formatters {
    static func decimal(_ value: Double, digits: Int = 1) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.maximumFractionDigits = digits
        f.minimumFractionDigits = 0
        return f.string(from: NSNumber(value: value)) ?? "\(value)"
    }

    static func int(_ value: Int) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        return f.string(from: NSNumber(value: value)) ?? "\(value)"
    }

    static func percent(_ value: Double) -> String { "\(Int(value.rounded()))%" }

    private static let medium: DateFormatter = {
        let f = DateFormatter(); f.dateStyle = .medium; f.timeStyle = .none; return f
    }()
    private static let dayMonthFmt: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "d MMM"; return f
    }()
    private static let weekdayFmt: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "EEE"; return f
    }()

    static func date(_ d: Date) -> String { medium.string(from: d) }
    static func dayMonth(_ d: Date) -> String { dayMonthFmt.string(from: d) }
    static func weekday(_ d: Date) -> String { weekdayFmt.string(from: d) }

    static func hour(_ h: Int) -> String {
        let hr = ((h % 24) + 24) % 24
        if hr == 0 { return "12 AM" }
        if hr == 12 { return "12 PM" }
        if hr < 12 { return "\(hr) AM" }
        return "\(hr - 12) PM"
    }

    static func relativeDays(_ days: Int) -> String {
        if days <= 0 { return "today" }
        if days == 1 { return "1 day" }
        return "\(days) days"
    }
}

// MARK: - UserDefaults keys

enum DefaultsKey {
    static let hasCompletedOnboarding = "hasCompletedOnboarding"
    static let themeMode = "themeMode"
    static let areaUnit = "areaUnit"
    static let predatorHours = "predatorHours"        // CSV of risky hours
    static let reminderHour = "reminderHour"
    static let digestEnabled = "digestEnabled"
    static let sunsetReminderEnabled = "sunsetReminderEnabled"
}
