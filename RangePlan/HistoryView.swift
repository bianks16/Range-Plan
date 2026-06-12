//
//  HistoryView.swift
//  RangePlan
//
//  Feature 12 — rotation history: moved / rested / regrown.
//

import SwiftUI

struct HistoryView: View {
    @EnvironmentObject var store: AppStore
    @State private var filter: MoveKind? = nil

    private var events: [MoveEvent] {
        guard let f = filter else { return store.moveEvents }
        return store.moveEvents.filter { $0.kind == f }
    }

    var body: some View {
        ScreenScaffold("History", subtitle: "Every move, rest and regrowth", bottomInset: 40) {
            filterBar
            if events.isEmpty {
                EmptyStateView(icon: "clock.arrow.circlepath", title: "No history yet",
                               message: "Rotate the flock and mark paddocks rested to build a log.")
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(events.enumerated()), id: \.element.id) { idx, e in
                        timelineRow(e, isLast: idx == events.count - 1)
                    }
                }
            }
        }
    }

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip("All", active: filter == nil) { filter = nil }
                ForEach(MoveKind.allCases, id: \.self) { k in
                    chip(k.displayName, active: filter == k) { filter = k }
                }
            }
        }
    }

    private func chip(_ text: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: { withAnimation { action() } }) {
            Text(text)
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundColor(active ? .white : Theme.textSecondary)
                .padding(.horizontal, 12).padding(.vertical, 7)
                .background(Capsule().fill(active ? Theme.grass : Theme.surfaceAlt))
                .overlay(Capsule().stroke(Theme.stroke, lineWidth: active ? 0 : 1))
        }
        .buttonStyle(PlainButtonStyle())
    }

    private func timelineRow(_ e: MoveEvent, isLast: Bool) -> some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(spacing: 0) {
                ZStack {
                    Circle().fill(e.kind.color.opacity(0.18)).frame(width: 36, height: 36)
                    Image(systemName: e.kind.icon).font(.system(size: 14, weight: .bold)).foregroundColor(e.kind.color)
                }
                if !isLast {
                    Rectangle().fill(Theme.stroke).frame(width: 2).frame(maxHeight: .infinity)
                }
            }
            .frame(width: 36)

            CardView {
                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        Text(e.kind.displayName).font(Theme.heading(14)).foregroundColor(Theme.textPrimary)
                        Spacer()
                        Text(Formatters.dayMonth(e.date)).font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                    }
                    Text(store.paddockName(e.paddockID)).font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                    if e.flockSize > 0 {
                        Text("\(e.flockSize) birds").font(Theme.caption(11)).foregroundColor(Theme.textDisabled)
                    }
                    if !e.note.isEmpty {
                        Text(e.note).font(Theme.caption(11)).foregroundColor(Theme.textDisabled)
                    }
                }
            }
            .padding(.bottom, 10)
        }
    }
}
