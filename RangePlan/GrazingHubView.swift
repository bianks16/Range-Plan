//
//  GrazingHubView.swift
//  RangePlan
//
//  Tab 3 — grazing logs: out-time, forage & water, weather, stocking calc.
//

import SwiftUI

struct GrazingHubView: View {
    @EnvironmentObject var store: AppStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.m) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Grazing").font(Theme.title(27)).foregroundColor(Theme.textPrimary)
                    Text("Out-time, resources, weather & density").font(Theme.caption(13)).foregroundColor(Theme.textSecondary)
                }
                .padding(.top, 6)

                safeWindowCard

                NavRow(icon: "sun.max.fill", title: "Out-Time Log",
                       subtitle: "Daily out / in hours & safe windows", tint: Theme.tired) { OutTimeLogView() }
                NavRow(icon: "drop.fill", title: "Forage & Water",
                       subtitle: "Water, shade & feed checklist", tint: Color(hex: 0x38BDF8)) { ForageWaterView() }
                NavRow(icon: "cloud.rain.fill", title: "Weather Notes",
                       subtitle: "How rain & heat affect grazing", tint: Theme.earth) { WeatherNoteView() }
                NavRow(icon: "scalemass.fill", title: "Stocking Calculator",
                       subtitle: "Recommended birds per area", tint: Theme.grass) { StockingCalcView() }
            }
            .padding(Theme.Space.m)
            .padding(.bottom, 120)
        }
        .meadowScreen()
        .navigationBarHidden(true)
    }

    private var safeWindowCard: some View {
        CardView {
            HStack(spacing: 14) {
                ZStack {
                    Circle().fill(Theme.grass.opacity(0.16)).frame(width: 50, height: 50)
                    Image(systemName: "shield.lefthalf.filled").foregroundColor(Theme.grassDeep)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Safe out-time window").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                    Text(store.safeWindowText()).font(Theme.heading(17)).foregroundColor(Theme.textPrimary)
                    Text("Low predator risk — let the flock range").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                }
                Spacer()
            }
        }
    }
}
