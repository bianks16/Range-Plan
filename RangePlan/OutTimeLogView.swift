//
//  OutTimeLogView.swift
//  RangePlan
//
//  Feature 06 — daily out-time log with predator-safe windows.
//

import SwiftUI

struct OutTimeLogView: View {
    @EnvironmentObject var store: AppStore
    @State private var outHour = 7
    @State private var inHour = 19
    @State private var note = ""
    @State private var toast: String?

    var body: some View {
        ScreenScaffold("Out-Time Log", subtitle: "Track range hours against predator risk", bottomInset: 40) {
            safeWindowCard
            dayStrip
            addCard
            logsList
            if let t = toast {
                Text(t).font(Theme.caption(12)).foregroundColor(Theme.grassDeep).frame(maxWidth: .infinity)
            }
        }
    }

    private var risky: Set<Int> { store.predatorHours }

    private var enteredRisk: Bool {
        guard inHour > outHour else { return false }
        return (outHour..<inHour).contains { risky.contains($0) }
    }

    private var safeWindowCard: some View {
        CardView {
            HStack(spacing: 14) {
                Image(systemName: "shield.lefthalf.filled").font(.system(size: 22, weight: .bold)).foregroundColor(Theme.grassDeep)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Recommended safe window").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                    Text(store.safeWindowText()).font(Theme.heading(17)).foregroundColor(Theme.textPrimary)
                }
                Spacer()
            }
        }
    }

    private var dayStrip: some View {
        CardView {
            VStack(alignment: .leading, spacing: 8) {
                SectionHeader(title: "Today's plan", subtitle: "Green = safe · red = predator risk", systemImage: "clock.fill")
                HStack(spacing: 2) {
                    ForEach(0..<24, id: \.self) { h in
                        let inOut = h >= outHour && h < inHour
                        Rectangle()
                            .fill(risky.contains(h) ? Theme.overgraze.opacity(inOut ? 1 : 0.45)
                                  : Theme.grass.opacity(inOut ? 1 : 0.30))
                            .frame(height: inOut ? 30 : 20)
                            .overlay(Rectangle().stroke(Theme.surface, lineWidth: 0.5))
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 6))
                HStack {
                    Text("12 AM").font(.system(size: 9)).foregroundColor(Theme.textDisabled)
                    Spacer()
                    Text("12 PM").font(.system(size: 9)).foregroundColor(Theme.textDisabled)
                    Spacer()
                    Text("11 PM").font(.system(size: 9)).foregroundColor(Theme.textDisabled)
                }
            }
        }
    }

    private var addCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: Theme.Space.m) {
                SectionHeader(title: "Log out-time", systemImage: "plus.circle.fill")
                StepperRow(label: "Out (let out)", value: $outHour, range: 0...23, suffix: ":00")
                StepperRow(label: "In (closed up)", value: $inHour, range: 0...23, suffix: ":00")
                if enteredRisk {
                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill").foregroundColor(Theme.overgraze)
                        Text("This window overlaps predator hours.").font(Theme.caption(12)).foregroundColor(Theme.overgraze)
                    }
                }
                LabeledField(label: "Note", text: $note, placeholder: "Optional")
                ActionButton(title: "Save log", systemImage: "checkmark") {
                    let log = OutTimeLog(date: Date(), outHour: outHour, inHour: inHour, note: note)
                    store.saveOutTimeLog(log)
                    note = ""
                    flash("Out-time saved")
                }
            }
        }
    }

    private var logsList: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Recent days", systemImage: "calendar")
            if store.outTimeLogs.isEmpty {
                EmptyStateView(icon: "sun.max", title: "No logs yet", message: "Record when the flock goes out and comes in.")
            } else {
                ForEach(store.outTimeLogs) { log in row(log) }
            }
        }
    }

    private func row(_ log: OutTimeLog) -> some View {
        let logRisky = (log.outHour..<max(log.outHour, log.inHour)).contains { risky.contains($0) }
        return CardView {
            HStack(spacing: 12) {
                VStack(spacing: 0) {
                    Text(Formatters.dayMonth(log.date)).font(Theme.heading(14)).foregroundColor(Theme.textPrimary)
                    Text(Formatters.weekday(log.date)).font(Theme.caption(10)).foregroundColor(Theme.textSecondary)
                }
                .frame(width: 52)
                Divider().frame(height: 34)
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(Formatters.hour(log.outHour)) → \(Formatters.hour(log.inHour))")
                        .font(Theme.body(14)).foregroundColor(Theme.textPrimary)
                    Text("\(log.durationHours)h out\(log.note.isEmpty ? "" : " · \(log.note)")")
                        .font(Theme.caption(11)).foregroundColor(Theme.textSecondary).lineLimit(1)
                }
                Spacer()
                if logRisky { TagChip(text: "Risk", color: Theme.overgraze, systemImage: "exclamationmark.triangle.fill") }
                else { TagChip(text: "Safe", color: Theme.ready, systemImage: "checkmark") }
                Button(action: { store.deleteOutTimeLog(log) }) {
                    Image(systemName: "trash").font(.system(size: 13)).foregroundColor(Theme.textDisabled)
                }
            }
        }
    }

    private func flash(_ msg: String) {
        withAnimation { toast = msg }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { withAnimation { if toast == msg { toast = nil } } }
    }
}
