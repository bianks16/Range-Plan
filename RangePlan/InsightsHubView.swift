//
//  InsightsHubView.swift
//  RangePlan
//
//  Tab 4 — overview charts + links to reports, history and overgraze alerts.
//

import SwiftUI

struct InsightsHubView: View {
    @EnvironmentObject var store: AppStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.m) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Insights").font(Theme.title(27)).foregroundColor(Theme.textPrimary)
                    Text("Rotation health at a glance").font(Theme.caption(13)).foregroundColor(Theme.textSecondary)
                }
                .padding(.top, 6)

                stats
                grassChart
                phaseChart

                NavRow(icon: "doc.text.fill", title: "Reports",
                       subtitle: "Rotation, rest & grass — export PDF", tint: Theme.grass) { ReportBuilderView() }
                NavRow(icon: "clock.arrow.circlepath", title: "History",
                       subtitle: "Moved · rested · regrown", tint: Theme.earth) { HistoryView() }
                NavRow(icon: "exclamationmark.triangle.fill", title: "Overgraze Alerts",
                       subtitle: "Paddocks needing rest", tint: Theme.overgraze, badge: store.overgrazeCount) { OvergrazeView() }
            }
            .padding(Theme.Space.m)
            .padding(.bottom, 120)
        }
        .meadowScreen()
        .navigationBarHidden(true)
    }

    private var stats: some View {
        HStack(spacing: 10) {
            StatTile(value: "\(store.paddocks.count)", label: "Paddocks", systemImage: "square.grid.2x2.fill", tint: Theme.grass)
            StatTile(value: "\(store.readyPaddocks.count)", label: "Ready now", systemImage: "checkmark.seal.fill", tint: Theme.ready)
            StatTile(value: "\(store.overgrazeCount)", label: "Alerts", systemImage: "exclamationmark.triangle.fill", tint: Theme.overgraze)
        }
    }

    private var grassChart: some View {
        Group {
            if !store.paddocks.isEmpty {
                CardView {
                    VStack(alignment: .leading, spacing: 12) {
                        SectionHeader(title: "Grass health by paddock", subtitle: "Current greenery (1–5)", systemImage: "leaf.fill")
                        BarChartView(data: store.paddocks.map {
                            ChartDatum(label: shortName($0.name), value: Double($0.grassHealth), color: store.sectorColor($0))
                        }, height: 130)
                    }
                }
            }
        }
    }

    private var phaseChart: some View {
        let counts = phaseCounts()
        let data = [
            ChartDatum(label: "Grazing", value: Double(counts[.active] ?? 0) + Double(counts[.overgrazed] ?? 0), color: Theme.grassDeep),
            ChartDatum(label: "Ready", value: Double(counts[.ready] ?? 0), color: Theme.ready),
            ChartDatum(label: "Resting", value: Double(counts[.resting] ?? 0), color: Theme.resting)
        ].filter { $0.value > 0 }
        return Group {
            if !data.isEmpty {
                CardView {
                    VStack(alignment: .leading, spacing: 12) {
                        SectionHeader(title: "Rotation state", systemImage: "chart.pie.fill")
                        HStack(spacing: Theme.Space.l) {
                            DonutChartView(data: data, size: 130, lineWidth: 22,
                                           centerTitle: "\(store.paddocks.count)", centerSubtitle: "paddocks")
                            VStack(alignment: .leading, spacing: 8) {
                                ForEach(data) { d in
                                    LegendRow(color: d.color, label: d.label, value: "\(Int(d.value))")
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private func phaseCounts() -> [PaddockPhase: Int] {
        var c: [PaddockPhase: Int] = [:]
        for p in store.paddocks { c[store.phase(p), default: 0] += 1 }
        return c
    }

    private func shortName(_ s: String) -> String {
        s.count <= 6 ? s : String(s.prefix(6))
    }
}
