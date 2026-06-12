//
//  PaddockDetailView.swift
//  RangePlan
//
//  Feature 04 (grass health + trend) and 10 (before/after photos), plus rotation
//  actions and per-paddock history.
//

import SwiftUI

struct PaddockDetailView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.presentationMode) private var presentationMode
    let paddockID: UUID

    @State private var health = 4
    @State private var showEdit = false
    @State private var showDeleteConfirm = false
    @State private var showSource = false
    @State private var showCamera = false
    @State private var showLibrary = false
    @State private var pendingIsAfter = false
    @State private var toast: String?

    private var paddock: Paddock? { store.paddock(paddockID) }

    var body: some View {
        Group {
            if let p = paddock {
                content(p)
            } else {
                Color.clear.onAppear { presentationMode.wrappedValue.dismiss() }
            }
        }
        .meadowScreen()
        .navigationBarTitle(paddock?.name ?? "Paddock", displayMode: .inline)
        .navigationBarItems(trailing: Button(action: { showEdit = true }) {
            Image(systemName: "square.and.pencil").foregroundColor(Theme.grassDeep)
        })
        .sheet(isPresented: $showEdit) { if let p = paddock { AddPaddockView(editing: p) } }
        .sheet(isPresented: $showCamera) { CameraPicker { img in handlePicked(img) } }
        .sheet(isPresented: $showLibrary) { PhotoLibraryPicker { img in handlePicked(img) } }
        .actionSheet(isPresented: $showSource) {
            ActionSheet(title: Text("Add \(pendingIsAfter ? "after" : "before") photo"), buttons: [
                .default(Text("Camera")) { showCamera = true },
                .default(Text("Photo Library")) { showLibrary = true },
                .cancel()
            ])
        }
        .actionSheet(isPresented: $showDeleteConfirm) {
            ActionSheet(title: Text("Delete paddock?"),
                        message: Text("This removes its readings, photos and history."),
                        buttons: [
                            .destructive(Text("Delete")) {
                                if let p = paddock { store.deletePaddock(p); presentationMode.wrappedValue.dismiss() }
                            },
                            .cancel()
                        ])
        }
        .onAppear { health = paddock?.grassHealth ?? 4 }
    }

    private func content(_ p: Paddock) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.m) {
                statusCard(p)
                grassCard(p)
                photosCard(p)
                forageCard(p)
                historyCard(p)
                ActionButton(title: "Delete Paddock", systemImage: "trash", kind: .danger) { showDeleteConfirm = true }
                if let t = toast {
                    Text(t).font(Theme.caption(12)).foregroundColor(Theme.grassDeep).frame(maxWidth: .infinity)
                }
            }
            .padding(Theme.Space.m)
            .padding(.bottom, 40)
        }
    }

    // MARK: Status

    private func statusCard(_ p: Paddock) -> some View {
        let phase = store.phase(p)
        return CardView {
            VStack(alignment: .leading, spacing: Theme.Space.s) {
                HStack {
                    PhaseBadge(phase: phase)
                    Spacer()
                    Label(p.coverType.displayName, systemImage: p.coverType.icon)
                        .font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                }
                HStack(spacing: 10) {
                    miniStat("\(store.areaString(p.area))", "Area")
                    miniStat("\(store.maxGrazeDays(p))d", "Graze limit")
                    miniStat(Formatters.decimal(store.stockingRatio(forArea: p.area, flock: store.flockSize), digits: 2) + "×", "Stocking")
                }
                if phase == .resting {
                    MeadowProgressBar(value: store.recoveryFraction(p), tint: store.isTired(p) ? Theme.tired : Theme.resting)
                    Text("\(store.restElapsedDays(p)) of \(store.restRuleDays) rest days · \(store.daysUntilReady(p)) to go")
                        .font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                }
                actionRow(p, phase)
            }
        }
    }

    private func actionRow(_ p: Paddock, _ phase: PaddockPhase) -> some View {
        Group {
            if phase == .ready {
                ActionButton(title: "Move flock here", systemImage: "arrow.down.to.line") {
                    store.moveFlock(to: p); flash("Flock moved in")
                }
            } else if phase == .resting {
                ActionButton(title: "Mark rested", systemImage: "checkmark.seal.fill", kind: .earth) {
                    store.markRested(p); flash("Marked rested")
                }
            } else {
                Text("Flock is grazing here · day \(store.daysOnPaddock(p)) of \(store.maxGrazeDays(p))")
                    .font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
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

    // MARK: Grass health + trend

    private func grassCard(_ p: Paddock) -> some View {
        let readings = store.grassReadings(for: p.id)
        return CardView {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Grass health", subtitle: "Rate greenery and log it to build a trend", systemImage: "leaf.fill")
                GrassHealthPicker(score: $health)
                ActionButton(title: "Log reading (\(health)/5)", systemImage: "plus.circle.fill", kind: .secondary) {
                    store.recordGrassReading(paddockID: p.id, score: health); flash("Reading logged")
                }
                if readings.count >= 2 {
                    Text("Recovery trend").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                    LineChartView(values: readings.map { Double($0.score) }, tint: Theme.grass, height: 110, yMax: 5)
                } else {
                    Text("Log a few readings to see the recovery trend.")
                        .font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                }
            }
        }
    }

    // MARK: Photos

    private func photosCard(_ p: Paddock) -> some View {
        let notes = store.photoNotes(for: p.id)
        return CardView {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Photo map", subtitle: "Before / after rotation", systemImage: "camera.fill")
                if notes.isEmpty {
                    Text("No photos yet. Capture the paddock before and after grazing.")
                        .font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                } else {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(notes) { n in photoThumb(n) }
                        }
                    }
                }
                HStack(spacing: 10) {
                    ActionButton(title: "Add before", systemImage: "camera", kind: .secondary) {
                        pendingIsAfter = false; showSource = true
                    }
                    ActionButton(title: "Add after", systemImage: "camera.fill", kind: .earth) {
                        pendingIsAfter = true; showSource = true
                    }
                }
            }
        }
    }

    private func photoThumb(_ n: PhotoNote) -> some View {
        ZStack(alignment: .topTrailing) {
            Group {
                if let img = PhotoStore.shared.loadImage(named: n.imageFileName) {
                    Image(uiImage: img).resizable().scaledToFill()
                } else {
                    Rectangle().fill(Theme.surfaceAlt)
                }
            }
            .frame(width: 120, height: 120)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.s))
            .overlay(
                Text(n.isAfter ? "AFTER" : "BEFORE")
                    .font(.system(size: 9, weight: .heavy)).foregroundColor(.white)
                    .padding(.horizontal, 6).padding(.vertical, 3)
                    .background(Capsule().fill(n.isAfter ? Theme.grassDeep : Theme.earth)),
                alignment: .bottomLeading
            )
            Button(action: { store.deletePhotoNote(n) }) {
                Image(systemName: "xmark.circle.fill")
                    .foregroundColor(.white).background(Circle().fill(Color.black.opacity(0.4)))
            }
            .padding(4)
        }
    }

    // MARK: Forage

    private func forageCard(_ p: Paddock) -> some View {
        let points = store.foragePoints(for: p.id)
        return CardView {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "Forage & water", subtitle: "Resources in this paddock", systemImage: "drop.fill")
                if points.isEmpty {
                    Text("No water / shade / feed points logged. Add them in the Grazing tab.")
                        .font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                } else {
                    ForEach(points) { f in
                        HStack(spacing: 10) {
                            Image(systemName: f.kind.icon).foregroundColor(f.kind.color).frame(width: 22)
                            Text(f.label.isEmpty ? f.kind.displayName : f.label)
                                .font(Theme.body(14)).foregroundColor(Theme.textPrimary)
                            Spacer()
                            Button(action: { store.toggleForageReady(f) }) {
                                Image(systemName: f.isReady ? "checkmark.circle.fill" : "circle")
                                    .foregroundColor(f.isReady ? Theme.ready : Theme.textDisabled)
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: History

    private func historyCard(_ p: Paddock) -> some View {
        let events = store.moveEvents(for: p.id)
        return CardView {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "History", systemImage: "clock.arrow.circlepath")
                if events.isEmpty {
                    Text("No rotation history yet.").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                } else {
                    ForEach(events.prefix(6).map { $0 }) { e in
                        HStack(spacing: 10) {
                            Image(systemName: e.kind.icon).foregroundColor(e.kind.color).frame(width: 20)
                            Text(e.kind.displayName).font(Theme.body(14)).foregroundColor(Theme.textPrimary)
                            Spacer()
                            Text(Formatters.dayMonth(e.date)).font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                        }
                    }
                }
            }
        }
    }

    // MARK: Helpers

    private func handlePicked(_ image: UIImage) {
        guard let p = paddock, let fn = PhotoStore.shared.save(image) else { return }
        store.savePhotoNote(PhotoNote(paddockID: p.id, imageFileName: fn, caption: "", isAfter: pendingIsAfter))
        flash("Photo added")
    }

    private func flash(_ msg: String) {
        withAnimation { toast = msg }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            withAnimation { if toast == msg { toast = nil } }
        }
    }
}
