//
//  ForageWaterView.swift
//  RangePlan
//
//  Feature 07 — water / shade / feed points and a readiness checklist.
//

import SwiftUI

struct ForageWaterView: View {
    @EnvironmentObject var store: AppStore
    @State private var kind: ForageKind = .water
    @State private var label = ""
    @State private var paddockID: UUID? = nil

    var body: some View {
        ScreenScaffold("Forage & Water", subtitle: "Check resources before letting the flock out", bottomInset: 40) {
            progressCard
            addCard
            list
        }
    }

    private var readyCount: Int { store.foragePoints.filter { $0.isReady }.count }

    private var progressCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    SectionHeader(title: "Checklist", systemImage: "checklist")
                    Spacer()
                    Text("\(readyCount)/\(store.foragePoints.count)").font(Theme.heading(15)).foregroundColor(Theme.grassDeep)
                }
                MeadowProgressBar(value: store.foragePoints.isEmpty ? 0 : Double(readyCount) / Double(store.foragePoints.count))
            }
        }
    }

    private var addCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: Theme.Space.m) {
                SectionHeader(title: "Add resource point", systemImage: "plus.circle.fill")
                SegmentedSelector(items: ForageKind.allCases, selection: $kind,
                                  label: { $0.displayName }, icon: { $0.icon })
                LabeledField(label: "Label", text: $label, placeholder: "e.g. Trough by the gate")
                VStack(alignment: .leading, spacing: 6) {
                    Text("PADDOCK").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            chip("Whole range", selected: paddockID == nil) { paddockID = nil }
                            ForEach(store.paddocks) { p in
                                chip(p.name, selected: paddockID == p.id) { paddockID = p.id }
                            }
                        }
                    }
                }
                ActionButton(title: "Add point", systemImage: "checkmark") {
                    store.saveForagePoint(ForagePoint(paddockID: paddockID, kind: kind,
                                                      label: label.trimmingCharacters(in: .whitespaces), isReady: false))
                    label = ""
                }
                .opacity(label.trimmingCharacters(in: .whitespaces).isEmpty ? 0.5 : 1)
                .disabled(label.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
    }

    private func chip(_ text: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(text)
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundColor(selected ? .white : Theme.textSecondary)
                .padding(.horizontal, 12).padding(.vertical, 7)
                .background(Capsule().fill(selected ? Theme.grass : Theme.surfaceAlt))
                .overlay(Capsule().stroke(Theme.stroke, lineWidth: selected ? 0 : 1))
        }
        .buttonStyle(PlainButtonStyle())
    }

    private var list: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Resource points", systemImage: "drop.fill")
            if store.foragePoints.isEmpty {
                EmptyStateView(icon: "drop", title: "No resources yet", message: "Add water, shade and feed points per paddock.")
            } else {
                ForEach(store.foragePoints) { f in row(f) }
            }
        }
    }

    private func row(_ f: ForagePoint) -> some View {
        CardView {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10).fill(f.kind.color.opacity(0.16)).frame(width: 40, height: 40)
                    Image(systemName: f.kind.icon).foregroundColor(f.kind.color)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(f.label.isEmpty ? f.kind.displayName : f.label)
                        .font(Theme.heading(14)).foregroundColor(Theme.textPrimary)
                    Text("\(f.kind.displayName) · \(store.paddockName(f.paddockID))")
                        .font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                }
                Spacer()
                Button(action: { store.toggleForageReady(f) }) {
                    Image(systemName: f.isReady ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 22)).foregroundColor(f.isReady ? Theme.ready : Theme.textDisabled)
                }
                Button(action: { store.deleteForagePoint(f) }) {
                    Image(systemName: "trash").font(.system(size: 13)).foregroundColor(Theme.textDisabled)
                }
            }
        }
    }
}
