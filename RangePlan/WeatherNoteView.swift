//
//  WeatherNoteView.swift
//  RangePlan
//
//  Feature 08 — weather notes; rain & heat shift grazing and regrowth.
//

import SwiftUI

struct WeatherNoteView: View {
    @EnvironmentObject var store: AppStore
    @State private var kind: WeatherKind = .sunny
    @State private var note = ""

    var body: some View {
        ScreenScaffold("Weather Notes", subtitle: "Log conditions that affect grass & out-time", bottomInset: 40) {
            impactCard
            addCard
            list
        }
    }

    private var impactCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    ZStack {
                        Circle().fill(kind.color.opacity(0.16)).frame(width: 48, height: 48)
                        Image(systemName: kind.icon).font(.system(size: 20, weight: .bold)).foregroundColor(kind.color)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(kind.displayName).font(Theme.heading(16)).foregroundColor(Theme.textPrimary)
                        Text("Impact on rotation").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                    }
                }
                Text(kind.grazeNote).font(Theme.body(14)).foregroundColor(Theme.textSecondary)
                if kind.restAdjustment > 0 {
                    HStack(spacing: 8) {
                        Image(systemName: "hourglass").foregroundColor(Theme.tired)
                        Text("Consider +\(kind.restAdjustment) rest days for regrowth (currently \(store.restRuleDays)).")
                            .font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                    }
                }
            }
        }
    }

    private var addCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: Theme.Space.m) {
                SectionHeader(title: "Log weather", systemImage: "plus.circle.fill")
                SegmentedSelector(items: WeatherKind.allCases, selection: $kind,
                                  label: { $0.displayName }, icon: { $0.icon })
                LabeledField(label: "Note", text: $note, placeholder: "e.g. South strip muddy")
                ActionButton(title: "Save note", systemImage: "checkmark") {
                    store.saveWeatherNote(WeatherNote(date: Date(), kind: kind, note: note.trimmingCharacters(in: .whitespaces)))
                    note = ""
                }
            }
        }
    }

    private var list: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Recent notes", systemImage: "calendar")
            if store.weatherNotes.isEmpty {
                EmptyStateView(icon: "cloud", title: "No weather notes", message: "Log rain and heat that change grazing.")
            } else {
                ForEach(store.weatherNotes) { w in row(w) }
            }
        }
    }

    private func row(_ w: WeatherNote) -> some View {
        CardView {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10).fill(w.kind.color.opacity(0.16)).frame(width: 40, height: 40)
                    Image(systemName: w.kind.icon).foregroundColor(w.kind.color)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(w.kind.displayName).font(Theme.heading(14)).foregroundColor(Theme.textPrimary)
                    if !w.note.isEmpty {
                        Text(w.note).font(Theme.caption(11)).foregroundColor(Theme.textSecondary).lineLimit(2)
                    }
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    Text(Formatters.dayMonth(w.date)).font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                    Button(action: { store.deleteWeatherNote(w) }) {
                        Image(systemName: "trash").font(.system(size: 13)).foregroundColor(Theme.textDisabled)
                    }
                }
            }
        }
    }
}
