//
//  OvergrazeView.swift
//  RangePlan
//
//  Feature 05 — overgraze alerts: paddocks pushed too long / too hard.
//

import SwiftUI

struct OvergrazeView: View {
    @EnvironmentObject var store: AppStore

    var body: some View {
        ScreenScaffold("Overgraze Alerts", subtitle: "Where the grass needs relief", bottomInset: 40) {
            if store.overgrazeAlerts.isEmpty {
                CardView {
                    VStack(spacing: 10) {
                        Image(systemName: "checkmark.seal.fill").font(.system(size: 40)).foregroundColor(Theme.ready)
                        Text("All clear").font(Theme.heading(17)).foregroundColor(Theme.textPrimary)
                        Text("No paddock is overgrazed. Keep rotating on schedule.")
                            .font(Theme.caption(12)).foregroundColor(Theme.textSecondary).multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                }
            } else {
                ForEach(store.overgrazeAlerts) { alert in row(alert) }
                CardView {
                    HStack(spacing: 10) {
                        Image(systemName: "lightbulb.fill").foregroundColor(Theme.tired)
                        Text("Move the flock off overgrazed paddocks and let grass recover past \(store.restRuleDays) rest days.")
                            .font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                    }
                }
            }
        }
    }

    private func row(_ alert: AppStore.OvergrazeAlert) -> some View {
        let p = alert.paddock
        let phase = store.phase(p)
        return CardView {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Circle().fill(p.color).frame(width: 12, height: 12)
                    Text(p.name).font(Theme.heading(16)).foregroundColor(Theme.textPrimary)
                    Spacer()
                    PhaseBadge(phase: phase)
                }
                HStack(spacing: 10) {
                    GrassHealthMeter(score: p.grassHealth, size: 14)
                    Spacer()
                    Text(store.areaString(p.area)).font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                }
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill").foregroundColor(Theme.overgraze)
                    Text(alert.reason).font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                }
                if p.id == store.activePaddockID {
                    NavigationLink(destination: PaddockDetailView(paddockID: p.id)) {
                        Text("Open paddock →").font(Theme.caption(12)).foregroundColor(Theme.grassDeep)
                    }
                } else {
                    Button(action: { store.markRested(p) }) {
                        Text("Mark rested →").font(Theme.caption(12)).foregroundColor(Theme.earth)
                    }
                }
            }
        }
    }
}
