//
//  AddPaddockView.swift
//  RangePlan
//
//  Feature 02 — add / edit a paddock: name, area, cover type, color.
//

import SwiftUI

struct AddPaddockView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.presentationMode) private var presentationMode

    var editing: Paddock?

    @State private var name: String
    @State private var area: Double
    @State private var cover: CoverType
    @State private var colorHex: UInt
    @State private var grassHealth: Int

    private let palette: [UInt] = [0x4D9A2A, 0x22C55E, 0x84CC16, 0x3E7E22, 0xA16207, 0xCA8A04, 0x38BDF8, 0xF59E0B]

    init(editing: Paddock? = nil) {
        self.editing = editing
        _name = State(initialValue: editing?.name ?? "")
        _area = State(initialValue: editing?.area ?? 200)
        _cover = State(initialValue: editing?.coverType ?? .grass)
        _colorHex = State(initialValue: editing?.colorHex ?? 0x4D9A2A)
        _grassHealth = State(initialValue: editing?.grassHealth ?? 4)
    }

    private var canSave: Bool { !name.trimmingCharacters(in: .whitespaces).isEmpty && area > 0 }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Space.m) {
                    CardView {
                        VStack(alignment: .leading, spacing: Theme.Space.m) {
                            LabeledField(label: "Paddock name", text: $name, placeholder: "e.g. North Field")
                            LabeledNumberField(label: "Area", value: $area, suffix: "m²")
                            recommendation
                        }
                    }

                    CardView {
                        VStack(alignment: .leading, spacing: 10) {
                            SectionHeader(title: "Cover type", systemImage: "leaf.fill")
                            SegmentedSelector(items: CoverType.allCases, selection: $cover,
                                              label: { $0.displayName }, icon: { $0.icon })
                        }
                    }

                    CardView {
                        VStack(alignment: .leading, spacing: 10) {
                            SectionHeader(title: "Grass health", subtitle: "Current greenery (1–5)", systemImage: "chart.line.uptrend.xyaxis")
                            GrassHealthPicker(score: $grassHealth)
                        }
                    }

                    CardView {
                        VStack(alignment: .leading, spacing: 10) {
                            SectionHeader(title: "Map color", systemImage: "paintpalette.fill")
                            colorRow
                        }
                    }

                    ActionButton(title: editing == nil ? "Add Paddock" : "Save Changes",
                                 systemImage: "checkmark") { save() }
                        .opacity(canSave ? 1 : 0.5)
                        .disabled(!canSave)
                }
                .padding(Theme.Space.m)
            }
            .meadowScreen()
            .navigationBarTitle(editing == nil ? "New Paddock" : "Edit Paddock", displayMode: .inline)
            .navigationBarItems(leading: Button("Cancel") { presentationMode.wrappedValue.dismiss() }
                .foregroundColor(Theme.textSecondary))
        }
    }

    private var recommendation: some View {
        let rec = store.recommendedFlock(forArea: area)
        return HStack(spacing: 8) {
            Image(systemName: "lightbulb.fill").foregroundColor(Theme.tired)
            Text("Sustains about \(rec) birds at gentle rotation density.")
                .font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
        }
    }

    private var colorRow: some View {
        HStack(spacing: 10) {
            ForEach(palette, id: \.self) { hex in
                Button(action: { withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { colorHex = hex } }) {
                    Circle().fill(Color(hex: hex))
                        .frame(width: 30, height: 30)
                        .overlay(Circle().stroke(Theme.textPrimary, lineWidth: colorHex == hex ? 2.5 : 0))
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
    }

    private func save() {
        var p = editing ?? Paddock()
        p.name = name.trimmingCharacters(in: .whitespaces)
        p.area = area
        p.coverType = cover
        p.colorHex = colorHex
        p.grassHealth = grassHealth
        if editing == nil {
            store.addPaddock(p)
        } else {
            store.updatePaddock(p)
        }
        presentationMode.wrappedValue.dismiss()
    }
}
