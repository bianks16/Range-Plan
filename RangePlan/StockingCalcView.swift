//
//  StockingCalcView.swift
//  RangePlan
//
//  Feature 09 — stocking density calculator (MVVM).
//

import SwiftUI

final class StockingCalcViewModel: ObservableObject {
    @Published var area: Double
    @Published var flock: Double

    init(area: Double, flock: Int) {
        self.area = area
        self.flock = Double(flock)
    }

    var recommendedFlock: Int { Int((area * AppStore.sustainableDensity).rounded()) }
    var recommendedArea: Double { flock / AppStore.sustainableDensity }
    var ratio: Double {
        let rec = max(1.0, area * AppStore.sustainableDensity)
        return flock / rec
    }
    var perBirdArea: Double { flock <= 0 ? 0 : area / flock }

    var rating: (label: String, color: Color, advice: String) {
        switch ratio {
        case ..<0.8:
            return ("Understocked", Color(hex: 0x38BDF8), "Grass is under-used — you could run more birds or smaller paddocks.")
        case 0.8..<1.1:
            return ("Optimal", Theme.ready, "Right in the sustainable band. Rotate on schedule.")
        case 1.1..<1.5:
            return ("Heavy", Theme.tired, "A bit dense — shorten grazing days and watch grass health.")
        default:
            return ("Overstocked", Theme.overgraze, "Too many birds for this area. Split the flock or add paddocks.")
        }
    }
}

struct StockingCalcView: View {
    @EnvironmentObject var store: AppStore
    @StateObject private var vm: StockingCalcViewModel

    init() {
        // Seed with a sensible default; real values are pulled in onAppear.
        _vm = StateObject(wrappedValue: StockingCalcViewModel(area: 200, flock: 20))
    }

    var body: some View {
        ScreenScaffold("Stocking Calculator", subtitle: "Recommended birds per area", bottomInset: 40) {
            resultCard
            inputCard
            paddockPresets
            CardView {
                VStack(alignment: .leading, spacing: 8) {
                    SectionHeader(title: "How it works", systemImage: "info.circle.fill")
                    Text("Sustainable free-range density is about 1 bird per 10 m². The ratio compares your flock to what the area supports at that density.")
                        .font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                }
            }
        }
        .onAppear {
            vm.flock = Double(store.flockSize)
            if let a = store.activePaddock?.area ?? store.paddocks.first?.area { vm.area = a }
        }
    }

    private var resultCard: some View {
        let r = vm.rating
        return CardView {
            VStack(spacing: Theme.Space.m) {
                ZStack {
                    Circle().stroke(Theme.surfaceAlt, lineWidth: 16).frame(width: 150, height: 150)
                    Circle()
                        .trim(from: 0, to: CGFloat(min(vm.ratio / 2, 1)))
                        .stroke(r.color, style: StrokeStyle(lineWidth: 16, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .frame(width: 150, height: 150)
                    VStack(spacing: 0) {
                        Text(Formatters.decimal(vm.ratio, digits: 2) + "×").font(Theme.title(26)).foregroundColor(Theme.textPrimary)
                        Text("of sustainable").font(Theme.caption(10)).foregroundColor(Theme.textSecondary)
                    }
                }
                TagChip(text: r.label, color: r.color, filled: true)
                Text(r.advice).font(Theme.caption(12)).foregroundColor(Theme.textSecondary).multilineTextAlignment(.center)
                HStack(spacing: 10) {
                    miniStat("\(vm.recommendedFlock)", "Rec. birds")
                    miniStat(Formatters.decimal(vm.recommendedArea, digits: 0) + " m²", "Rec. area")
                    miniStat(Formatters.decimal(vm.perBirdArea, digits: 1) + " m²", "Per bird")
                }
            }
        }
    }

    private var inputCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: Theme.Space.m) {
                SectionHeader(title: "Inputs", systemImage: "slider.horizontal.3")
                LabeledNumberField(label: "Area", value: $vm.area, suffix: "m²")
                LabeledNumberField(label: "Flock size", value: $vm.flock, suffix: "birds")
            }
        }
    }

    private var paddockPresets: some View {
        Group {
            if !store.paddocks.isEmpty {
                CardView {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeader(title: "Use a paddock's area", systemImage: "square.grid.2x2")
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(store.paddocks) { p in
                                    Button(action: { withAnimation { vm.area = p.area } }) {
                                        VStack(spacing: 2) {
                                            Text(p.name).font(.system(size: 12, weight: .semibold, design: .rounded))
                                            Text(store.areaString(p.area)).font(.system(size: 10)).foregroundColor(Theme.textSecondary)
                                        }
                                        .foregroundColor(Theme.textPrimary)
                                        .padding(.horizontal, 12).padding(.vertical, 8)
                                        .background(RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.surfaceAlt))
                                        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.s).stroke(Theme.stroke, lineWidth: 1))
                                    }
                                    .buttonStyle(PlainButtonStyle())
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private func miniStat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(Theme.heading(15)).foregroundColor(Theme.textPrimary)
            Text(label).font(Theme.caption(10)).foregroundColor(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.surfaceAlt))
    }
}
