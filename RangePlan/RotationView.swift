//
//  RotationView.swift
//  RangePlan
//
//  Feature 01 + 03 + 05 — the rotation map hub: move flock, add paddock, mark rested.
//

import SwiftUI

struct RotationView: View {
    @EnvironmentObject var store: AppStore
    @State private var selectedID: UUID?
    @State private var showMove = false
    @State private var showAdd = false
    @State private var toast: String?

    private var selected: Paddock? { store.paddock(selectedID) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.m) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Rotation").font(Theme.title(27)).foregroundColor(Theme.textPrimary)
                    Text("Move the flock, rest the grass").font(Theme.caption(13)).foregroundColor(Theme.textSecondary)
                }
                .padding(.top, 6)

                if store.overgrazeCount > 0 { overgrazeBanner }

                CardView {
                    VStack(spacing: Theme.Space.m) {
                        RotationMapView(selectedID: $selectedID, diameter: 290)
                            .frame(maxWidth: .infinity)
                        legend
                    }
                }

                if let p = selected { selectedCard(p) }

                actionButtons

                if let t = toast {
                    Text(t).font(Theme.caption(12)).foregroundColor(Theme.grassDeep)
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(Theme.Space.m)
            .padding(.bottom, 120)
        }
        .meadowScreen()
        .navigationBarHidden(true)
        .onAppear { if selectedID == nil { selectedID = store.activePaddockID ?? store.paddocks.first?.id } }
        .sheet(isPresented: $showMove) { MoveFlockView(preselect: selectedID) }
        .sheet(isPresented: $showAdd) { AddPaddockView() }
    }

    // MARK: Pieces

    private var overgrazeBanner: some View {
        NavigationLink(destination: OvergrazeView()) {
            HStack(spacing: 12) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 20, weight: .bold)).foregroundColor(.white)
                VStack(alignment: .leading, spacing: 1) {
                    Text("\(store.overgrazeCount) overgraze alert\(store.overgrazeCount == 1 ? "" : "s")")
                        .font(Theme.heading(15)).foregroundColor(.white)
                    Text("Tap to review paddocks needing rest").font(Theme.caption(11)).foregroundColor(.white.opacity(0.9))
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundColor(.white)
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: Theme.Radius.m)
                .fill(LinearGradient(colors: [Theme.overgraze, Theme.overgraze.opacity(0.82)],
                                     startPoint: .leading, endPoint: .trailing)))
        }
        .buttonStyle(PlainButtonStyle())
    }

    private var legend: some View {
        HStack(spacing: 12) {
            legendDot(Theme.grassDeep, "Grazing")
            legendDot(Theme.ready, "Ready")
            legendDot(Theme.resting, "Resting")
            legendDot(Theme.tired, "Tired")
            legendDot(Theme.overgraze, "Over")
        }
        .frame(maxWidth: .infinity)
    }
    private func legendDot(_ c: Color, _ t: String) -> some View {
        HStack(spacing: 4) {
            Circle().fill(c).frame(width: 9, height: 9)
            Text(t).font(.system(size: 10, weight: .medium, design: .rounded)).foregroundColor(Theme.textSecondary)
        }
    }

    private func selectedCard(_ p: Paddock) -> some View {
        let phase = store.phase(p)
        return CardView {
            VStack(alignment: .leading, spacing: Theme.Space.s) {
                HStack {
                    Circle().fill(p.color).frame(width: 14, height: 14)
                    Text(p.name).font(Theme.heading(17)).foregroundColor(Theme.textPrimary)
                    Spacer()
                    PhaseBadge(phase: phase)
                }
                HStack(spacing: 16) {
                    infoBit("Grass", systemImage: "leaf.fill")
                    GrassHealthMeter(score: p.grassHealth, size: 14)
                    Spacer()
                }
                Text(statusLine(p, phase)).font(Theme.caption(12)).foregroundColor(Theme.textSecondary)

                if phase == .ready {
                    ActionButton(title: "Move flock here", systemImage: "arrow.down.to.line") {
                        store.moveFlock(to: p); flash("Flock moved to \(p.name)")
                    }
                } else if phase == .resting {
                    HStack(spacing: 10) {
                        ActionButton(title: "Locked · \(store.daysUntilReady(p))d left", systemImage: "lock.fill",
                                     kind: .secondary) { flash("\(p.name) needs \(store.daysUntilReady(p)) more rest days") }
                        ActionButton(title: "Mark Rested", systemImage: "checkmark.seal.fill", kind: .earth) {
                            store.markRested(p); flash("\(p.name) marked rested")
                        }
                    }
                } else if phase == .active || phase == .overgrazed {
                    ActionButton(title: "Move flock to another paddock", systemImage: "arrow.triangle.2.circlepath") {
                        showMove = true
                    }
                }
            }
        }
    }

    private func infoBit(_ label: String, systemImage: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: systemImage).font(.system(size: 11, weight: .bold)).foregroundColor(Theme.grass)
            Text(label).font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
        }
    }

    private func statusLine(_ p: Paddock, _ phase: PaddockPhase) -> String {
        switch phase {
        case .active: return "Grazing \(store.daysOnPaddock(p)) of max \(store.maxGrazeDays(p)) days · \(store.areaString(p.area))"
        case .overgrazed: return "Overgrazed — \(store.daysOnPaddock(p))d in, limit \(store.maxGrazeDays(p))d. Rotate soon."
        case .resting: return "Resting · \(store.restElapsedDays(p))/\(store.restRuleDays) days · \(Formatters.percent(store.recoveryFraction(p) * 100)) recovered"
        case .ready: return "Rested & ripe · \(store.areaString(p.area)) · ready for the flock"
        }
    }

    private var actionButtons: some View {
        VStack(spacing: 10) {
            ActionButton(title: "Move Flock", systemImage: "arrow.triangle.2.circlepath") { showMove = true }
            HStack(spacing: 10) {
                ActionButton(title: "Add Paddock", systemImage: "plus", kind: .secondary) { showAdd = true }
                ActionButton(title: "Mark Rested", systemImage: "checkmark.seal.fill", kind: .earth) {
                    if let p = selected, store.phase(p) == .resting { store.markRested(p); flash("\(p.name) marked rested") }
                    else { flash("Select a resting paddock to mark rested") }
                }
            }
        }
    }

    private func flash(_ msg: String) {
        withAnimation { toast = msg }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
            withAnimation { if toast == msg { toast = nil } }
        }
    }
}
