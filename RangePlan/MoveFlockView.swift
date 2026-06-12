//
//  MoveFlockView.swift
//  RangePlan
//
//  Feature 03 — move the flock. The rest gate blocks paddocks that haven't
//  rested the required number of days.
//

import SwiftUI

struct MoveFlockView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.presentationMode) private var presentationMode
    var preselect: UUID?

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Space.m) {
                    currentCard

                    SectionHeader(title: "Choose a paddock", subtitle: "Only rested paddocks can take the flock",
                                  systemImage: "arrow.triangle.2.circlepath")

                    ForEach(candidates) { p in row(p) }

                    if candidates.isEmpty {
                        EmptyStateView(icon: "square.grid.2x2",
                                       title: "No other paddocks",
                                       message: "Add more paddocks to start rotating the flock.")
                    }
                }
                .padding(Theme.Space.m)
            }
            .meadowScreen()
            .navigationBarTitle("Move Flock", displayMode: .inline)
            .navigationBarItems(trailing: Button("Done") { presentationMode.wrappedValue.dismiss() }
                .foregroundColor(Theme.grassDeep))
        }
    }

    private var candidates: [Paddock] {
        store.paddocks.filter { $0.id != store.activePaddockID }
    }

    private var currentCard: some View {
        CardView {
            HStack(spacing: 12) {
                ZStack {
                    Circle().fill(Theme.grassDeep.opacity(0.16)).frame(width: 46, height: 46)
                    Image(systemName: "bird.fill").foregroundColor(Theme.grassDeep)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Flock now in").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                    Text(store.activePaddock?.name ?? "Not placed")
                        .font(Theme.heading(16)).foregroundColor(Theme.textPrimary)
                }
                Spacer()
                Text("\(store.flockSize) birds").font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
            }
        }
    }

    private func row(_ p: Paddock) -> some View {
        let phase = store.phase(p)
        let canMove = store.canMoveFlock(to: p)
        return CardView {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Circle().fill(p.color).frame(width: 12, height: 12)
                    Text(p.name).font(Theme.heading(15)).foregroundColor(Theme.textPrimary)
                    Spacer()
                    PhaseBadge(phase: phase)
                }
                HStack {
                    GrassHealthMeter(score: p.grassHealth, size: 13)
                    Spacer()
                    Text(store.areaString(p.area)).font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                }
                if canMove {
                    ActionButton(title: "Move flock here", systemImage: "arrow.down.to.line") {
                        store.moveFlock(to: p)
                        presentationMode.wrappedValue.dismiss()
                    }
                } else {
                    HStack(spacing: 10) {
                        Label("Locked · \(store.daysUntilReady(p)) days left",
                              systemImage: "lock.fill")
                            .font(Theme.caption(12)).foregroundColor(Theme.tired)
                        Spacer()
                        Button(action: { store.markRested(p) }) {
                            Text("Mark rested").font(Theme.caption(12)).foregroundColor(Theme.earth)
                        }
                    }
                    MeadowProgressBar(value: store.recoveryFraction(p), tint: Theme.tired, height: 8)
                }
            }
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Radius.m)
                    .stroke(p.id == preselect ? Theme.grass : Color.clear, lineWidth: 2)
            )
        }
    }
}
