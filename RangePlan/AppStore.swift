//
//  AppStore.swift
//  RangePlan
//
//  Single source of truth + the rotation / grass-recovery engine.
//

import SwiftUI

final class AppStore: ObservableObject {
    @Published private(set) var data: AppData

    private let persistence = PersistenceManager.shared
    private let photos = PhotoStore.shared
    private let calendar = Calendar.current

    /// Sustainable free-range stocking: ~1 bird per 10 m².
    static let sustainableDensity: Double = 0.1
    /// Days a perfectly-stocked paddock can be grazed before rotating.
    static let idealRotationDays: Double = 4

    init() {
        self.data = persistence.load()
    }

    // MARK: - Generic CRUD

    private func upsert<T: Identifiable>(_ item: T, _ keyPath: WritableKeyPath<AppData, [T]>) where T.ID == UUID {
        if let i = data[keyPath: keyPath].firstIndex(where: { $0.id == item.id }) {
            data[keyPath: keyPath][i] = item
        } else {
            data[keyPath: keyPath].append(item)
        }
        save()
    }

    private func remove<T: Identifiable>(_ item: T, _ keyPath: WritableKeyPath<AppData, [T]>) where T.ID == UUID {
        data[keyPath: keyPath].removeAll { $0.id == item.id }
        save()
    }

    // MARK: - Global settings

    var flockSize: Int { data.flockSize }
    func setFlockSize(_ n: Int) { data.flockSize = max(0, n); save() }

    var restRuleDays: Int { data.restRuleDays }
    func setRestRuleDays(_ n: Int) { data.restRuleDays = max(1, n); refreshRipeNotifications(); save() }

    var areaUnit: AreaUnit {
        AreaUnit(rawValue: UserDefaults.standard.string(forKey: DefaultsKey.areaUnit) ?? AreaUnit.squareMeters.rawValue) ?? .squareMeters
    }

    func areaString(_ m2: Double) -> String {
        let u = areaUnit
        return "\(Formatters.decimal(u.fromSquareMeters(m2), digits: u == .acres ? 2 : 0)) \(u.symbol)"
    }

    // Predator hours (risky), stored as CSV in defaults.
    var predatorHours: Set<Int> {
        let csv = UserDefaults.standard.string(forKey: DefaultsKey.predatorHours) ?? "5,6,20,21,22,23"
        return Set(csv.split(separator: ",").compactMap { Int($0) })
    }
    func setPredatorHours(_ hours: Set<Int>) {
        let csv = hours.sorted().map(String.init).joined(separator: ",")
        UserDefaults.standard.set(csv, forKey: DefaultsKey.predatorHours)
        objectWillChange.send()
    }

    // MARK: - Collections

    var paddocks: [Paddock] { data.paddocks.sorted { $0.order < $1.order } }
    var activePaddockID: UUID? { data.activePaddockID }
    var activePaddock: Paddock? { data.paddocks.first { $0.id == data.activePaddockID } }

    func paddock(_ id: UUID?) -> Paddock? {
        guard let id = id else { return nil }
        return data.paddocks.first { $0.id == id }
    }
    func paddockName(_ id: UUID?) -> String { paddock(id)?.name ?? "Unassigned" }

    var moveEvents: [MoveEvent] { data.moveEvents.sorted { $0.date > $1.date } }
    func moveEvents(for paddockID: UUID) -> [MoveEvent] {
        data.moveEvents.filter { $0.paddockID == paddockID }.sorted { $0.date > $1.date }
    }
    var grassReadings: [GrassReading] { data.grassReadings.sorted { $0.date < $1.date } }
    func grassReadings(for paddockID: UUID) -> [GrassReading] {
        data.grassReadings.filter { $0.paddockID == paddockID }.sorted { $0.date < $1.date }
    }
    var outTimeLogs: [OutTimeLog] { data.outTimeLogs.sorted { $0.date > $1.date } }
    var weatherNotes: [WeatherNote] { data.weatherNotes.sorted { $0.date > $1.date } }
    var foragePoints: [ForagePoint] { data.foragePoints }
    func foragePoints(for paddockID: UUID?) -> [ForagePoint] {
        data.foragePoints.filter { $0.paddockID == paddockID }
    }
    var photoNotes: [PhotoNote] { data.photoNotes.sorted { $0.date > $1.date } }
    func photoNotes(for paddockID: UUID?) -> [PhotoNote] {
        data.photoNotes.filter { $0.paddockID == paddockID }.sorted { $0.date > $1.date }
    }

    // MARK: - Engine: time helpers

    private func daysSince(_ date: Date) -> Int {
        max(0, calendar.dateComponents([.day], from: date, to: Date()).day ?? 0)
    }

    func restElapsedDays(_ p: Paddock) -> Int {
        guard let end = p.lastGrazedEnd else { return data.restRuleDays }  // fresh = fully rested
        return daysSince(end)
    }
    func daysUntilReady(_ p: Paddock) -> Int {
        if p.id == data.activePaddockID { return data.restRuleDays }
        return max(0, data.restRuleDays - restElapsedDays(p))
    }
    /// 0...1 recovery toward the rest target.
    func recoveryFraction(_ p: Paddock) -> Double {
        if p.id == data.activePaddockID { return 0 }
        return min(1, Double(restElapsedDays(p)) / Double(max(1, data.restRuleDays)))
    }

    func daysOnPaddock(_ p: Paddock) -> Int {
        guard p.id == data.activePaddockID, let start = p.lastGrazedStart else { return 0 }
        return daysSince(start)
    }

    // MARK: - Engine: stocking

    func recommendedFlock(forArea m2: Double) -> Int { Int((m2 * AppStore.sustainableDensity).rounded()) }
    func recommendedArea(forFlock n: Int) -> Double { Double(n) / AppStore.sustainableDensity }

    /// >1 = overstocked, ≤1 = within sustainable density.
    func stockingRatio(forArea m2: Double, flock: Int) -> Double {
        let rec = max(1.0, m2 * AppStore.sustainableDensity)
        return Double(flock) / rec
    }

    func maxGrazeDays(_ p: Paddock) -> Int {
        let rec = max(1.0, p.area * AppStore.sustainableDensity)
        let raw = (rec / Double(max(1, data.flockSize)) * AppStore.idealRotationDays).rounded()
        return min(21, max(1, Int(raw)))
    }

    func isTired(_ p: Paddock) -> Bool { p.grassHealth <= 2 }

    func isOvergrazed(_ p: Paddock) -> Bool {
        guard p.id == data.activePaddockID else { return false }
        return daysOnPaddock(p) > maxGrazeDays(p) || p.grassHealth <= 2
    }

    func phase(_ p: Paddock) -> PaddockPhase {
        if p.id == data.activePaddockID {
            return isOvergrazed(p) ? .overgrazed : .active
        }
        return daysUntilReady(p) > 0 ? .resting : .ready
    }

    /// Color used on the rotation map sector.
    func sectorColor(_ p: Paddock) -> Color {
        switch phase(p) {
        case .active: return Theme.grassDeep
        case .ready: return Theme.ready
        case .overgrazed: return Theme.overgraze
        case .resting: return isTired(p) ? Theme.tired : Theme.resting
        }
    }

    // MARK: - Engine: derived dashboards

    var readyPaddocks: [Paddock] { paddocks.filter { phase($0) == .ready } }
    var restingPaddocks: [Paddock] { paddocks.filter { phase($0) == .resting } }

    struct OvergrazeAlert: Identifiable {
        let id = UUID()
        let paddock: Paddock
        let reason: String
    }
    var overgrazeAlerts: [OvergrazeAlert] {
        paddocks.compactMap { p in
            if p.id == data.activePaddockID && isOvergrazed(p) {
                if daysOnPaddock(p) > maxGrazeDays(p) {
                    return OvergrazeAlert(paddock: p, reason: "Flock here \(daysOnPaddock(p))d — over the \(maxGrazeDays(p))d limit for this size.")
                }
                return OvergrazeAlert(paddock: p, reason: "Grass worn down to \(p.grassHealth)/5 while grazing.")
            }
            if p.id != data.activePaddockID && isTired(p) {
                return OvergrazeAlert(paddock: p, reason: "Grass low (\(p.grassHealth)/5) — needs more rest.")
            }
            return nil
        }
    }
    var overgrazeCount: Int { overgrazeAlerts.count }

    var averageGrassHealth: Double {
        guard !data.paddocks.isEmpty else { return 0 }
        return Double(data.paddocks.reduce(0) { $0 + $1.grassHealth }) / Double(data.paddocks.count)
    }

    // MARK: - Engine: safe out-time window

    /// Longest contiguous daytime (5..21) run free of predator hours.
    func safeWindow() -> (start: Int, end: Int)? {
        let risky = predatorHours
        var best: (start: Int, end: Int)? = nil
        var runStart: Int? = nil
        for h in 5...22 {
            let safe = h <= 21 && !risky.contains(h)
            if safe {
                if runStart == nil { runStart = h }
            } else {
                if let s = runStart {
                    let end = h
                    if best == nil || (end - s) > (best!.end - best!.start) { best = (s, end) }
                    runStart = nil
                }
            }
        }
        return best
    }
    func safeWindowText() -> String {
        guard let w = safeWindow() else { return "No safe window — risky hours fill the day." }
        return "\(Formatters.hour(w.start)) – \(Formatters.hour(w.end))"
    }

    // MARK: - Paddock CRUD

    func addPaddock(_ p: Paddock) {
        var x = p
        if x.order == 0 { x.order = (data.paddocks.map { $0.order }.max() ?? -1) + 1 }
        upsert(x, \.paddocks)
    }
    func updatePaddock(_ p: Paddock) { upsert(p, \.paddocks) }
    func deletePaddock(_ p: Paddock) {
        data.grassReadings.removeAll { $0.paddockID == p.id }
        data.moveEvents.removeAll { $0.paddockID == p.id }
        data.foragePoints.removeAll { $0.paddockID == p.id }
        data.photoNotes.removeAll { $0.paddockID == p.id }
        if data.activePaddockID == p.id { data.activePaddockID = nil }
        NotificationManager.shared.cancelPaddockRipe(id: p.id)
        remove(p, \.paddocks)
    }

    // MARK: - Rotation actions

    func canMoveFlock(to p: Paddock) -> Bool {
        p.id != data.activePaddockID && daysUntilReady(p) == 0
    }

    func moveFlock(to target: Paddock) {
        guard canMoveFlock(to: target) else { return }
        let now = Date()

        if let activeID = data.activePaddockID,
           let idx = data.paddocks.firstIndex(where: { $0.id == activeID }) {
            data.paddocks[idx].lastGrazedEnd = now
            data.paddocks[idx].grassHealth = max(1, data.paddocks[idx].grassHealth - 1)
            data.moveEvents.append(MoveEvent(paddockID: activeID, kind: .movedOut, date: now, flockSize: data.flockSize))
            // schedule its "ripe" reminder
            if let ripeDate = calendar.date(byAdding: .day, value: data.restRuleDays, to: now) {
                NotificationManager.shared.schedulePaddockRipe(id: activeID, name: data.paddocks[idx].name, fireDate: ripeDate)
            }
        }

        if let i = data.paddocks.firstIndex(where: { $0.id == target.id }) {
            data.paddocks[i].lastGrazedStart = now
            data.paddocks[i].lastGrazedEnd = nil
        }
        data.activePaddockID = target.id
        data.moveEvents.append(MoveEvent(paddockID: target.id, kind: .movedIn, date: now, flockSize: data.flockSize))
        NotificationManager.shared.cancelPaddockRipe(id: target.id)
        save()
    }

    func markRested(_ p: Paddock) {
        guard p.id != data.activePaddockID,
              let i = data.paddocks.firstIndex(where: { $0.id == p.id }) else { return }
        let readyDate = calendar.date(byAdding: .day, value: -data.restRuleDays, to: Date()) ?? Date()
        data.paddocks[i].lastGrazedEnd = readyDate
        data.paddocks[i].grassHealth = min(5, max(data.paddocks[i].grassHealth, 4))
        data.moveEvents.append(MoveEvent(paddockID: p.id, kind: .regrown, date: Date(), flockSize: 0,
                                         note: "Marked rested & regrown"))
        data.grassReadings.append(GrassReading(paddockID: p.id, date: Date(), score: data.paddocks[i].grassHealth))
        NotificationManager.shared.cancelPaddockRipe(id: p.id)
        save()
    }

    func recordGrassReading(paddockID: UUID, score: Int) {
        let s = min(5, max(1, score))
        data.grassReadings.append(GrassReading(paddockID: paddockID, date: Date(), score: s))
        if let i = data.paddocks.firstIndex(where: { $0.id == paddockID }) {
            data.paddocks[i].grassHealth = s
        }
        save()
    }

    /// Build N paddocks from onboarding and set the first as active.
    func setupFromOnboarding(paddockCount: Int, areaEach m2: Double, flock: Int, restDays: Int) {
        let palette: [UInt] = [0x4D9A2A, 0x22C55E, 0x84CC16, 0xA16207, 0x3E7E22, 0xCA8A04]
        var list: [Paddock] = []
        let now = Date()
        for i in 0..<max(1, paddockCount) {
            var p = Paddock(name: "Paddock \(i + 1)", area: m2, coverType: .grass,
                            grassHealth: 4, colorHex: palette[i % palette.count], order: i)
            if i == 0 {
                p.lastGrazedStart = now
                p.lastGrazedEnd = nil
            }
            list.append(p)
        }
        data.paddocks = list
        data.activePaddockID = list.first?.id
        data.flockSize = max(0, flock)
        data.restRuleDays = max(1, restDays)
        if let first = list.first {
            data.moveEvents.append(MoveEvent(paddockID: first.id, kind: .movedIn, date: now, flockSize: flock))
        }
        persistence.saveNow(data)
        objectWillChange.send()
    }

    // MARK: - Other entity CRUD

    func saveOutTimeLog(_ l: OutTimeLog) { upsert(l, \.outTimeLogs) }
    func deleteOutTimeLog(_ l: OutTimeLog) { remove(l, \.outTimeLogs) }

    func saveWeatherNote(_ w: WeatherNote) { upsert(w, \.weatherNotes) }
    func deleteWeatherNote(_ w: WeatherNote) { remove(w, \.weatherNotes) }

    func saveForagePoint(_ f: ForagePoint) { upsert(f, \.foragePoints) }
    func deleteForagePoint(_ f: ForagePoint) { remove(f, \.foragePoints) }
    func toggleForageReady(_ f: ForagePoint) {
        var x = f; x.isReady.toggle(); upsert(x, \.foragePoints)
    }

    func savePhotoNote(_ n: PhotoNote) { upsert(n, \.photoNotes) }
    func deletePhotoNote(_ n: PhotoNote) {
        photos.delete(named: n.imageFileName)
        remove(n, \.photoNotes)
    }

    // MARK: - Notifications support

    /// Re-schedule ripe reminders for every resting paddock (call after rest-rule changes).
    func refreshRipeNotifications() {
        for p in data.paddocks where p.id != data.activePaddockID {
            guard let end = p.lastGrazedEnd else { continue }
            if let ripeDate = calendar.date(byAdding: .day, value: data.restRuleDays, to: end), ripeDate > Date() {
                NotificationManager.shared.schedulePaddockRipe(id: p.id, name: p.name, fireDate: ripeDate)
            } else {
                NotificationManager.shared.cancelPaddockRipe(id: p.id)
            }
        }
    }

    func digestBody() -> String {
        let ready = readyPaddocks.count
        let over = overgrazeCount
        var parts: [String] = []
        parts.append(ready == 1 ? "1 paddock is ripe" : "\(ready) paddocks ripe")
        if over > 0 { parts.append("\(over) overgraze alert\(over == 1 ? "" : "s")") }
        if let a = activePaddock { parts.append("Flock in \(a.name) (\(daysOnPaddock(a))d)") }
        return parts.joined(separator: " · ")
    }

    // MARK: - Lifecycle

    private func save() { persistence.save(data) }
    func flush() { persistence.flush(data) }

    func loadSampleData() {
        photos.clearAll()
        data = SampleData.make()
        persistence.saveNow(data)
        refreshRipeNotifications()
        objectWillChange.send()
    }

    func wipeAll() {
        photos.clearAll()
        data = AppData()
        data.paddocks = []
        persistence.saveNow(data)
        objectWillChange.send()
    }
}
