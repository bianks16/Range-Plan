//
//  Models.swift
//  RangePlan
//
//  Codable domain model + AppData root. Single-flock paddock rotation.
//  Engine logic that needs global state (active paddock, rest rule) lives in AppStore.
//

import SwiftUI

// MARK: - Preference enums

enum ThemeMode: String, Codable, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }
    var icon: String {
        switch self {
        case .system: return "circle.lefthalf.filled"
        case .light: return "sun.max.fill"
        case .dark: return "moon.fill"
        }
    }
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

enum AreaUnit: String, Codable, CaseIterable, Identifiable {
    case squareMeters, acres
    var id: String { rawValue }
    var symbol: String { self == .squareMeters ? "m²" : "ac" }
    var displayName: String { self == .squareMeters ? "Square meters (m²)" : "Acres (ac)" }
    static let metersPerAcre: Double = 4046.8564224

    /// Convert a canonical m² value into this unit.
    func fromSquareMeters(_ m2: Double) -> Double {
        self == .squareMeters ? m2 : m2 / AreaUnit.metersPerAcre
    }
    /// Convert a value expressed in this unit back to canonical m².
    func toSquareMeters(_ value: Double) -> Double {
        self == .squareMeters ? value : value * AreaUnit.metersPerAcre
    }
}

// MARK: - Domain enums

enum CoverType: String, Codable, CaseIterable, Identifiable {
    case grass, bare, shade
    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .grass: return "Grass"
        case .bare: return "Trampled"
        case .shade: return "Shade"
        }
    }
    var icon: String {
        switch self {
        case .grass: return "leaf.fill"
        case .bare: return "circle.dotted"
        case .shade: return "cloud.fill"
        }
    }
    var color: Color {
        switch self {
        case .grass: return Theme.grass
        case .bare: return Theme.earth
        case .shade: return Theme.textSecondary
        }
    }
}

enum PaddockPhase: String, Codable, CaseIterable {
    case active, resting, ready, overgrazed
    var displayName: String {
        switch self {
        case .active: return "Grazing"
        case .resting: return "Resting"
        case .ready: return "Ready"
        case .overgrazed: return "Overgrazed"
        }
    }
    var color: Color {
        switch self {
        case .active: return Theme.grassDeep
        case .resting: return Theme.resting
        case .ready: return Theme.ready
        case .overgrazed: return Theme.overgraze
        }
    }
    var icon: String {
        switch self {
        case .active: return "bird.fill"
        case .resting: return "hourglass"
        case .ready: return "checkmark.seal.fill"
        case .overgrazed: return "exclamationmark.triangle.fill"
        }
    }
}

enum MoveKind: String, Codable, CaseIterable {
    case movedIn, movedOut, rested, regrown
    var displayName: String {
        switch self {
        case .movedIn: return "Flock moved in"
        case .movedOut: return "Flock moved out"
        case .rested: return "Marked resting"
        case .regrown: return "Grass regrown"
        }
    }
    var icon: String {
        switch self {
        case .movedIn: return "arrow.down.to.line"
        case .movedOut: return "arrow.up.right"
        case .rested: return "hourglass"
        case .regrown: return "leaf.fill"
        }
    }
    var color: Color {
        switch self {
        case .movedIn: return Theme.grassDeep
        case .movedOut: return Theme.earth
        case .rested: return Theme.tired
        case .regrown: return Theme.ready
        }
    }
}

enum ForageKind: String, Codable, CaseIterable, Identifiable {
    case water, shade, feed
    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .water: return "Water"
        case .shade: return "Shade"
        case .feed: return "Feed"
        }
    }
    var icon: String {
        switch self {
        case .water: return "drop.fill"
        case .shade: return "umbrella.fill"
        case .feed: return "fork.knife"
        }
    }
    var color: Color {
        switch self {
        case .water: return Color(hex: 0x38BDF8)
        case .shade: return Theme.textSecondary
        case .feed: return Theme.earth
        }
    }
}

enum WeatherKind: String, Codable, CaseIterable, Identifiable {
    case sunny, rain, heat, storm, cold
    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .sunny: return "Mild / Sunny"
        case .rain: return "Rain"
        case .heat: return "Heat"
        case .storm: return "Storm"
        case .cold: return "Cold"
        }
    }
    var icon: String {
        switch self {
        case .sunny: return "sun.max.fill"
        case .rain: return "cloud.rain.fill"
        case .heat: return "thermometer.sun.fill"
        case .storm: return "cloud.bolt.rain.fill"
        case .cold: return "snowflake"
        }
    }
    var color: Color {
        switch self {
        case .sunny: return Theme.tired
        case .rain: return Color(hex: 0x38BDF8)
        case .heat: return Theme.overgraze
        case .storm: return Theme.earth
        case .cold: return Color(hex: 0x60A5FA)
        }
    }
    /// How this weather affects grazing / grass.
    var grazeNote: String {
        switch self {
        case .sunny: return "Good grazing — normal rotation."
        case .rain: return "Wet ground tramples fast. Shorten grazing, watch mud."
        case .heat: return "Limit midday out-time. Ensure water & shade."
        case .storm: return "Keep flock penned. Grass recovers slowly when waterlogged."
        case .cold: return "Slower regrowth — extend rest days a little."
        }
    }
    /// Suggested rest-day adjustment.
    var restAdjustment: Int {
        switch self {
        case .sunny: return 0
        case .rain: return 1
        case .heat: return 2
        case .storm: return 3
        case .cold: return 2
        }
    }
}

// MARK: - Models

struct Paddock: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String = "Paddock"
    var area: Double = 200          // canonical m²
    var coverType: CoverType = .grass
    var grassHealth: Int = 4        // 1...5
    var colorHex: UInt = 0x4D9A2A
    var order: Int = 0
    var notes: String = ""
    var lastGrazedStart: Date? = nil   // when flock entered (if active or last graze)
    var lastGrazedEnd: Date? = nil     // when flock left (rest start). nil = never grazed (fresh)
    var createdAt: Date = Date()

    var color: Color { Color(hex: colorHex) }
}

struct MoveEvent: Identifiable, Codable, Equatable {
    var id = UUID()
    var paddockID: UUID
    var kind: MoveKind
    var date: Date = Date()
    var flockSize: Int = 0
    var note: String = ""
}

struct GrassReading: Identifiable, Codable, Equatable {
    var id = UUID()
    var paddockID: UUID
    var date: Date = Date()
    var score: Int = 3              // 1...5
}

struct OutTimeLog: Identifiable, Codable, Equatable {
    var id = UUID()
    var date: Date = Date()
    var outHour: Int = 7           // 0...23
    var inHour: Int = 19          // 0...23
    var note: String = ""

    var durationHours: Int { max(0, inHour - outHour) }
}

struct WeatherNote: Identifiable, Codable, Equatable {
    var id = UUID()
    var date: Date = Date()
    var kind: WeatherKind = .sunny
    var note: String = ""
}

struct ForagePoint: Identifiable, Codable, Equatable {
    var id = UUID()
    var paddockID: UUID? = nil
    var kind: ForageKind = .water
    var label: String = ""
    var isReady: Bool = false
}

struct PhotoNote: Identifiable, Codable, Equatable {
    var id = UUID()
    var paddockID: UUID? = nil
    var imageFileName: String
    var caption: String = ""
    var isAfter: Bool = false       // before / after rotation
    var date: Date = Date()
}

// MARK: - Root aggregate (single persisted document)

struct AppData: Codable {
    var schemaVersion: Int = 1
    var activePaddockID: UUID? = nil
    var flockSize: Int = 20
    var restRuleDays: Int = 21
    var paddocks: [Paddock] = []
    var moveEvents: [MoveEvent] = []
    var grassReadings: [GrassReading] = []
    var outTimeLogs: [OutTimeLog] = []
    var weatherNotes: [WeatherNote] = []
    var foragePoints: [ForagePoint] = []
    var photoNotes: [PhotoNote] = []
}
