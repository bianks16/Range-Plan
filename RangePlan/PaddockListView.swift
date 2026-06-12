//
//  PaddockListView.swift
//  RangePlan
//
//  Tab 2 — all paddocks with phase, grass health and cover. Push for detail.
//

import SwiftUI

struct PaddockListView: View {
    @EnvironmentObject var store: AppStore
    @State private var showAdd = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.m) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Paddocks").font(Theme.title(27)).foregroundColor(Theme.textPrimary)
                        Text("\(store.paddocks.count) zones · flock of \(store.flockSize)")
                            .font(Theme.caption(13)).foregroundColor(Theme.textSecondary)
                    }
                    Spacer()
                    Button(action: { showAdd = true }) {
                        Image(systemName: "plus")
                            .font(.system(size: 16, weight: .bold)).foregroundColor(.white)
                            .frame(width: 42, height: 42)
                            .background(Circle().fill(Theme.grassGradient))
                            .shadow(color: Theme.grassGlow, radius: 6)
                    }
                }
                .padding(.top, 6)

                summary

                if store.paddocks.isEmpty {
                    EmptyStateView(icon: "square.grid.2x2",
                                   title: "No paddocks",
                                   message: "Add your first grazing zone to start the rotation.")
                } else {
                    ForEach(store.paddocks) { p in
                        NavigationLink(destination: PaddockDetailView(paddockID: p.id)) {
                            card(p)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
            }
            .padding(Theme.Space.m)
            .padding(.bottom, 120)
        }
        .meadowScreen()
        .navigationBarHidden(true)
        .sheet(isPresented: $showAdd) { AddPaddockView() }
    }

    private var summary: some View {
        HStack(spacing: 10) {
            StatTile(value: "\(store.readyPaddocks.count)", label: "Ready", systemImage: "checkmark.seal.fill", tint: Theme.ready)
            StatTile(value: "\(store.restingPaddocks.count)", label: "Resting", systemImage: "hourglass", tint: Theme.resting)
            StatTile(value: Formatters.decimal(store.averageGrassHealth, digits: 1), label: "Avg grass", systemImage: "leaf.fill", tint: Theme.grass)
        }
    }

    private func card(_ p: Paddock) -> some View {
        let phase = store.phase(p)
        return CardView {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Circle().fill(p.color).frame(width: 14, height: 14)
                    Text(p.name).font(Theme.heading(16)).foregroundColor(Theme.textPrimary)
                    Spacer()
                    PhaseBadge(phase: phase)
                }
                HStack {
                    GrassHealthMeter(score: p.grassHealth, size: 13)
                    Spacer()
                    Label(p.coverType.displayName, systemImage: p.coverType.icon)
                        .font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                    Text("·").foregroundColor(Theme.textDisabled)
                    Text(store.areaString(p.area)).font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                }
                if phase == .resting {
                    MeadowProgressBar(value: store.recoveryFraction(p),
                                      tint: store.isTired(p) ? Theme.tired : Theme.resting, height: 7)
                    Text("\(store.daysUntilReady(p)) days until ripe").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                }
            }
        }
    }
}
