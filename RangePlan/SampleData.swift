//
//  SampleData.swift
//  RangePlan
//
//  Fully-populated demo state (Settings → Load Sample). Normal first launch is
//  populated by onboarding instead.
//

import Foundation

enum SampleData {
    private static func daysAgo(_ d: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: -d, to: Date()) ?? Date()
    }

    static func make() -> AppData {
        var data = AppData()
        data.flockSize = 24
        data.restRuleDays = 21

        var north = Paddock(name: "North Field", area: 300, coverType: .grass,
                            grassHealth: 4, colorHex: 0x4D9A2A, order: 0,
                            notes: "Main pasture, gentle slope.")
        north.lastGrazedStart = daysAgo(2)
        north.lastGrazedEnd = nil

        var creek = Paddock(name: "Creek Paddock", area: 260, coverType: .grass,
                            grassHealth: 5, colorHex: 0x22C55E, order: 1,
                            notes: "Shade by the willows.")
        creek.lastGrazedStart = daysAgo(40)
        creek.lastGrazedEnd = daysAgo(25)

        var orchard = Paddock(name: "Orchard Run", area: 220, coverType: .shade,
                              grassHealth: 3, colorHex: 0x84CC16, order: 2,
                              notes: "Under the apple trees.")
        orchard.lastGrazedStart = daysAgo(20)
        orchard.lastGrazedEnd = daysAgo(8)

        var south = Paddock(name: "South Strip", area: 140, coverType: .bare,
                            grassHealth: 2, colorHex: 0xA16207, order: 3,
                            notes: "Recovering from heavy use.")
        south.lastGrazedStart = daysAgo(10)
        south.lastGrazedEnd = daysAgo(3)

        data.paddocks = [north, creek, orchard, south]
        data.activePaddockID = north.id

        data.moveEvents = [
            MoveEvent(paddockID: south.id, kind: .movedOut, date: daysAgo(3), flockSize: 24),
            MoveEvent(paddockID: north.id, kind: .movedIn, date: daysAgo(2), flockSize: 24),
            MoveEvent(paddockID: orchard.id, kind: .regrown, date: daysAgo(1), flockSize: 0,
                      note: "Grass bouncing back nicely."),
            MoveEvent(paddockID: creek.id, kind: .rested, date: daysAgo(25), flockSize: 0)
        ]

        data.grassReadings = [
            GrassReading(paddockID: orchard.id, date: daysAgo(18), score: 2),
            GrassReading(paddockID: orchard.id, date: daysAgo(11), score: 3),
            GrassReading(paddockID: orchard.id, date: daysAgo(2), score: 3),
            GrassReading(paddockID: creek.id, date: daysAgo(20), score: 3),
            GrassReading(paddockID: creek.id, date: daysAgo(10), score: 4),
            GrassReading(paddockID: creek.id, date: daysAgo(1), score: 5),
            GrassReading(paddockID: south.id, date: daysAgo(6), score: 1),
            GrassReading(paddockID: south.id, date: daysAgo(1), score: 2)
        ]

        data.outTimeLogs = [
            OutTimeLog(date: daysAgo(3), outHour: 7, inHour: 19, note: "Clear day."),
            OutTimeLog(date: daysAgo(2), outHour: 8, inHour: 18, note: "Closed early, hawk seen."),
            OutTimeLog(date: daysAgo(1), outHour: 7, inHour: 20)
        ]

        data.weatherNotes = [
            WeatherNote(date: daysAgo(2), kind: .rain, note: "Soft ground in the south strip."),
            WeatherNote(date: daysAgo(1), kind: .sunny, note: "Great grazing.")
        ]

        data.foragePoints = [
            ForagePoint(paddockID: north.id, kind: .water, label: "Trough by gate", isReady: true),
            ForagePoint(paddockID: north.id, kind: .shade, label: "Oak corner", isReady: true),
            ForagePoint(paddockID: north.id, kind: .feed, label: "Pellet station", isReady: false),
            ForagePoint(paddockID: creek.id, kind: .water, label: "Creek access", isReady: true)
        ]

        return data
    }
}
