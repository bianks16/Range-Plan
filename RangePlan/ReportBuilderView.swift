//
//  ReportBuilderView.swift
//  RangePlan
//
//  Feature 11 — build & export a PDF report (rotation, rest, grass, out-time).
//

import SwiftUI
import UIKit

enum ReportSection: String, CaseIterable, Identifiable {
    case overview, paddocks, rotation, grass, outTime, alerts
    var id: String { rawValue }
    var title: String {
        switch self {
        case .overview: return "Overview"
        case .paddocks: return "Paddocks"
        case .rotation: return "Rotation & Rest"
        case .grass: return "Grass Health"
        case .outTime: return "Out-Time"
        case .alerts: return "Overgraze Alerts"
        }
    }
    var icon: String {
        switch self {
        case .overview: return "house.fill"
        case .paddocks: return "square.grid.2x2.fill"
        case .rotation: return "arrow.triangle.2.circlepath"
        case .grass: return "leaf.fill"
        case .outTime: return "sun.max.fill"
        case .alerts: return "exclamationmark.triangle.fill"
        }
    }
}

final class ReportBuilderViewModel: ObservableObject {
    @Published var selected: Set<ReportSection> = Set(ReportSection.allCases)
    @Published var generated = false

    func toggle(_ s: ReportSection) {
        if selected.contains(s) { selected.remove(s) } else { selected.insert(s) }
    }

    func content(_ store: AppStore) -> [(ReportSection, [String])] {
        ReportSection.allCases.filter { selected.contains($0) }.map { ($0, lines(for: $0, store: store)) }
    }

    private func lines(for section: ReportSection, store: AppStore) -> [String] {
        switch section {
        case .overview:
            return [
                "Paddocks: \(store.paddocks.count) · Flock: \(store.flockSize) birds",
                "Rest rule: \(store.restRuleDays) days before return",
                "Active paddock: \(store.activePaddock?.name ?? "none")",
                "Ready now: \(store.readyPaddocks.count) · Resting: \(store.restingPaddocks.count)",
                "Average grass health: \(Formatters.decimal(store.averageGrassHealth, digits: 1))/5",
                "Safe out-time window: \(store.safeWindowText())"
            ]
        case .paddocks:
            return store.paddocks.map {
                "\($0.name) — \(store.phase($0).displayName), grass \($0.grassHealth)/5, \(store.areaString($0.area)), \($0.coverType.displayName)"
            }
        case .rotation:
            return store.paddocks.map { p -> String in
                switch store.phase(p) {
                case .resting: return "\(p.name): resting \(store.restElapsedDays(p))/\(store.restRuleDays)d (\(store.daysUntilReady(p))d left)"
                case .ready: return "\(p.name): ready — rested & ripe"
                case .active: return "\(p.name): grazing, day \(store.daysOnPaddock(p)) of \(store.maxGrazeDays(p))"
                case .overgrazed: return "\(p.name): OVERGRAZED — rotate now"
                }
            }
        case .grass:
            return store.paddocks.map { p -> String in
                let readings = store.grassReadings(for: p.id)
                let trend = readings.count >= 2 ? " (trend \(readings.first!.score)→\(readings.last!.score))" : ""
                return "\(p.name): \(p.grassHealth)/5\(trend)"
            }
        case .outTime:
            if store.outTimeLogs.isEmpty { return ["No out-time logged yet."] }
            return store.outTimeLogs.prefix(8).map {
                "\(Formatters.dayMonth($0.date)): \(Formatters.hour($0.outHour))→\(Formatters.hour($0.inHour)) (\($0.durationHours)h)"
            }
        case .alerts:
            let alerts = store.overgrazeAlerts
            if alerts.isEmpty { return ["No active overgraze alerts."] }
            return alerts.map { "\($0.paddock.name): \($0.reason)" }
        }
    }

    func makePDF(_ store: AppStore) -> URL? {
        let pageW: CGFloat = 595, pageH: CGFloat = 842, margin: CGFloat = 40
        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: pageW, height: pageH))
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("RangePlan-Report.pdf")

        let titleAttr: [NSAttributedString.Key: Any] = [
            .font: UIFont.boldSystemFont(ofSize: 24), .foregroundColor: UIColor(hex: 0x1F3311)]
        let sectionAttr: [NSAttributedString.Key: Any] = [
            .font: UIFont.boldSystemFont(ofSize: 16), .foregroundColor: UIColor(hex: 0x3E7E22)]
        let bodyAttr: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 12), .foregroundColor: UIColor(hex: 0x222222)]
        let metaAttr: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 11), .foregroundColor: UIColor(hex: 0x888888)]

        do {
            try renderer.writePDF(to: url) { ctx in
                var y: CGFloat = margin
                ctx.beginPage()
                func ensure(_ h: CGFloat) { if y + h > pageH - margin { ctx.beginPage(); y = margin } }
                func draw(_ text: String, _ attr: [NSAttributedString.Key: Any], _ height: CGFloat) {
                    ensure(height)
                    (text as NSString).draw(in: CGRect(x: margin, y: y, width: pageW - margin * 2, height: height), withAttributes: attr)
                    y += height
                }

                draw("Range Plan — Rotation Report", titleAttr, 34)
                draw("Generated \(Formatters.date(Date()))", metaAttr, 18)
                y += 6
                ctx.cgContext.setStrokeColor(UIColor(hex: 0xD7E6CC).cgColor)
                ctx.cgContext.move(to: CGPoint(x: margin, y: y))
                ctx.cgContext.addLine(to: CGPoint(x: pageW - margin, y: y))
                ctx.cgContext.strokePath()
                y += 14

                for (section, lines) in content(store) {
                    draw(section.title, sectionAttr, 24)
                    if lines.isEmpty { draw("•  (no data)", bodyAttr, 18) }
                    for line in lines { draw("•  " + line, bodyAttr, 18) }
                    y += 10
                }

                draw("Created with Range Plan — rotate the range, rest the grass.", metaAttr, 16)
            }
            return url
        } catch { return nil }
    }
}

struct ReportBuilderView: View {
    @EnvironmentObject var store: AppStore
    @StateObject private var vm = ReportBuilderViewModel()
    @State private var shareURL: ShareURL?
    @State private var exportFailed = false

    struct ShareURL: Identifiable { let id = UUID(); let url: URL }

    var body: some View {
        ScreenScaffold("Build Report", subtitle: "Share rotation progress as a PDF", bottomInset: 40) {
            HStack(spacing: 10) {
                ActionButton(title: "Preview", systemImage: "doc.text.magnifyingglass") {
                    withAnimation { vm.generated = true }
                }
                ActionButton(title: "Export PDF", systemImage: "square.and.arrow.up", kind: .earth) { exportPDF() }
            }

            CardView {
                VStack(alignment: .leading, spacing: 6) {
                    SectionHeader(title: "Include sections", systemImage: "checklist")
                    ForEach(ReportSection.allCases) { section in
                        Toggle(isOn: Binding(get: { vm.selected.contains(section) },
                                             set: { _ in vm.toggle(section); vm.generated = false })) {
                            Label(section.title, systemImage: section.icon)
                                .font(Theme.body(14)).foregroundColor(Theme.textPrimary)
                        }
                        .toggleStyle(SwitchToggleStyle(tint: Theme.grass))
                    }
                }
            }

            if vm.generated { preview }
        }
        .sheet(item: $shareURL) { item in ShareSheet(items: [item.url]) }
        .alert(isPresented: $exportFailed) {
            Alert(title: Text("Export failed"), message: Text("Couldn't build the PDF. Try again."), dismissButton: .default(Text("OK")))
        }
    }

    private var preview: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Preview", subtitle: "Tap Export PDF to share", systemImage: "eye.fill")
            ForEach(vm.content(store), id: \.0) { section, lines in
                CardView {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Image(systemName: section.icon).foregroundColor(Theme.grass)
                            Text(section.title).font(Theme.heading(15)).foregroundColor(Theme.textPrimary)
                        }
                        if lines.isEmpty {
                            Text("• (no data)").font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                        }
                        ForEach(lines, id: \.self) { line in
                            Text("• " + line).font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                        }
                    }
                }
            }
        }
    }

    private func exportPDF() {
        if let url = vm.makePDF(store) { shareURL = ShareURL(url: url) }
        else { exportFailed = true }
    }
}
