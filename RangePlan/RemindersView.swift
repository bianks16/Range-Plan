//
//  RemindersView.swift
//  RangePlan
//
//  Feature 13 — local reminders: rotation digest, sunset close-up, ripe paddocks.
//

import SwiftUI

struct RemindersView: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var notifications: NotificationManager

    @AppStorage(DefaultsKey.digestEnabled) private var digestEnabled = false
    @AppStorage(DefaultsKey.reminderHour) private var reminderHour = 8
    @AppStorage(DefaultsKey.sunsetReminderEnabled) private var sunsetEnabled = false
    @State private var sunsetHour = 20
    @State private var toast: String?

    var body: some View {
        ScreenScaffold("Reminders", subtitle: "Local nudges — no account needed", bottomInset: 40) {
            permissionCard
            digestCard
            sunsetCard
            ripeCard
            if let t = toast {
                Text(t).font(Theme.caption(12)).foregroundColor(Theme.grassDeep).frame(maxWidth: .infinity)
            }
        }
        .onAppear {
            notifications.refreshStatus()
            if let end = store.safeWindow()?.end { sunsetHour = end }
        }
    }

    // MARK: Permission

    private var permissionCard: some View {
        CardView {
            HStack(spacing: 12) {
                Image(systemName: notifications.isAuthorized ? "bell.fill" : "bell.slash.fill")
                    .font(.system(size: 22)).foregroundColor(notifications.isAuthorized ? Theme.ready : Theme.tired)
                VStack(alignment: .leading, spacing: 2) {
                    Text(notifications.isAuthorized ? "Notifications on" : "Notifications off")
                        .font(Theme.heading(15)).foregroundColor(Theme.textPrimary)
                    Text(notifications.isAuthorized ? "You'll get the nudges you enable below" : "Allow notifications to use reminders")
                        .font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                }
                Spacer()
                if !notifications.isAuthorized {
                    Button(action: { notifications.requestAuthorization { _ in } }) {
                        Text("Enable").font(Theme.caption(13)).foregroundColor(.white)
                            .padding(.horizontal, 14).padding(.vertical, 8)
                            .background(Capsule().fill(Theme.grass))
                    }
                }
            }
        }
    }

    // MARK: Digest

    private var digestCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 12) {
                Toggle(isOn: Binding(get: { digestEnabled }, set: { setDigest($0) })) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Daily rotation check").font(Theme.heading(15)).foregroundColor(Theme.textPrimary)
                        Text("Ripe paddocks & overgraze summary").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                    }
                }
                .toggleStyle(SwitchToggleStyle(tint: Theme.grass))

                if digestEnabled {
                    StepperRow(label: "Time", value: Binding(get: { reminderHour },
                                                             set: { reminderHour = $0; if digestEnabled { applyDigest() } }),
                               range: 0...23, suffix: ":00")
                    Text("Next: “\(store.digestBody())”").font(Theme.caption(11)).foregroundColor(Theme.textDisabled)
                }
            }
        }
    }

    // MARK: Sunset

    private var sunsetCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 12) {
                Toggle(isOn: Binding(get: { sunsetEnabled }, set: { setSunset($0) })) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Close range by sunset").font(Theme.heading(15)).foregroundColor(Theme.textPrimary)
                        Text("Bring the flock in before predator hours").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                    }
                }
                .toggleStyle(SwitchToggleStyle(tint: Theme.grass))

                if sunsetEnabled {
                    StepperRow(label: "Time", value: Binding(get: { sunsetHour },
                                                             set: { sunsetHour = $0; if sunsetEnabled { applySunset() } }),
                               range: 12...23, suffix: ":00")
                    HStack(spacing: 6) {
                        Image(systemName: "shield.lefthalf.filled").foregroundColor(Theme.grass)
                        Text("Safe window ends around \(Formatters.hour(store.safeWindow()?.end ?? sunsetHour)).")
                            .font(Theme.caption(11)).foregroundColor(Theme.textDisabled)
                    }
                }
            }
        }
    }

    // MARK: Ripe

    private var ripeCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "Ripe paddock alerts", subtitle: "Fires when a paddock finishes resting", systemImage: "checkmark.seal.fill")
                Text("Scheduled automatically when you move the flock. \(store.restingPaddocks.count) paddock(s) currently resting.")
                    .font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                HStack(spacing: 10) {
                    ActionButton(title: "Reschedule alerts", systemImage: "arrow.clockwise", kind: .secondary) {
                        notifications.requestAuthorization { ok in if ok { store.refreshRipeNotifications(); flash("Ripe alerts scheduled") } }
                    }
                    ActionButton(title: "Test", systemImage: "bell.badge", kind: .earth) {
                        notifications.requestAuthorization { ok in if ok { notifications.sendTest(); flash("Test sent (3s)") } }
                    }
                }
            }
        }
    }

    // MARK: Actions

    private func setDigest(_ on: Bool) {
        digestEnabled = on
        if on { notifications.requestAuthorization { ok in if ok { applyDigest() } else { digestEnabled = false } } }
        else { notifications.cancelDigest(); flash("Digest off") }
    }
    private func applyDigest() {
        notifications.scheduleDigest(hour: reminderHour, body: store.digestBody())
        flash("Digest at \(Formatters.hour(reminderHour))")
    }

    private func setSunset(_ on: Bool) {
        sunsetEnabled = on
        if on { notifications.requestAuthorization { ok in if ok { applySunset() } else { sunsetEnabled = false } } }
        else { notifications.cancelSunsetReminder(); flash("Sunset reminder off") }
    }
    private func applySunset() {
        notifications.scheduleSunsetReminder(hour: sunsetHour)
        flash("Sunset reminder at \(Formatters.hour(sunsetHour))")
    }

    private func flash(_ msg: String) {
        withAnimation { toast = msg }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { withAnimation { if toast == msg { toast = nil } } }
    }
}
