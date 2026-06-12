//
//  MoreView.swift
//  RangePlan
//
//  Tab 5 — reminders, photo map, settings, about.
//

import SwiftUI

struct MoreView: View {
    @EnvironmentObject var store: AppStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.m) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("More").font(Theme.title(27)).foregroundColor(Theme.textPrimary)
                    Text("Reminders, photos & settings").font(Theme.caption(13)).foregroundColor(Theme.textSecondary)
                }
                .padding(.top, 6)

                brandCard

                NavRow(icon: "bell.badge.fill", title: "Reminders",
                       subtitle: "Ripe paddocks, rotation, sunset", tint: Theme.tired) { RemindersView() }
                NavRow(icon: "photo.on.rectangle.angled", title: "Photo Map",
                       subtitle: "Before / after across paddocks", tint: Color(hex: 0x38BDF8)) { PhotoMapView() }
                NavRow(icon: "gearshape.fill", title: "Settings",
                       subtitle: "Units, theme, rest rule, backup", tint: Theme.grass) { SettingsView() }
                NavRow(icon: "info.circle.fill", title: "About",
                       subtitle: "How Range Plan works", tint: Theme.earth) { AboutView() }
            }
            .padding(Theme.Space.m)
            .padding(.bottom, 120)
        }
        .meadowScreen()
        .navigationBarHidden(true)
    }

    private var brandCard: some View {
        CardView {
            HStack(spacing: 14) {
                ZStack {
                    ForEach(0..<6, id: \.self) { i in
                        let span = 360.0 / 6.0
                        let start = Angle.degrees(-90 + Double(i) * span + 3)
                        let end = Angle.degrees(-90 + Double(i + 1) * span - 3)
                        PaddockSector(startAngle: start, endAngle: end, innerRatio: 0.5)
                            .fill(i % 2 == 0 ? Theme.grass : Theme.grassDeep)
                    }
                }
                .frame(width: 50, height: 50)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Range Plan").font(Theme.heading(17)).foregroundColor(Theme.textPrimary)
                    Text("\(store.paddocks.count) paddocks · \(store.flockSize) birds")
                        .font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                }
                Spacer()
            }
        }
    }
}

struct AboutView: View {
    var body: some View {
        ScreenScaffold("About", subtitle: "Rotate the range, rest the grass", bottomInset: 40) {
            CardView {
                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: "What it does", systemImage: "leaf.fill")
                    aboutLine("square.grid.2x2.fill", "Split your land into paddocks and rotate the flock around them.")
                    aboutLine("hourglass", "Each paddock rests a set number of days before the flock can return.")
                    aboutLine("checkmark.seal.fill", "Ripe paddocks are highlighted; locked ones can't be grazed early.")
                    aboutLine("exclamationmark.triangle.fill", "Overgraze alerts warn when grass is pushed too long or too hard.")
                    aboutLine("shield.lefthalf.filled", "Predator hours define a safe out-time window each day.")
                }
            }
            CardView {
                VStack(alignment: .leading, spacing: 8) {
                    SectionHeader(title: "Private & offline", systemImage: "lock.fill")
                    Text("All data lives on this device. No account, no sign-in, no cloud.")
                        .font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                    Text("Version 1.0").font(Theme.caption(11)).foregroundColor(Theme.textDisabled)
                }
            }
        }
    }

    private func aboutLine(_ icon: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon).foregroundColor(Theme.grass).frame(width: 22)
            Text(text).font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
            Spacer()
        }
    }
}
