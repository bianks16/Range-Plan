//
//  PhotoMapView.swift
//  RangePlan
//
//  Feature 10 — before/after photos across all paddocks.
//

import SwiftUI

struct PhotoMapView: View {
    @EnvironmentObject var store: AppStore
    @State private var paddockID: UUID? = nil
    @State private var isAfter = false
    @State private var showSource = false
    @State private var showCamera = false
    @State private var showLibrary = false

    private let cols = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        ScreenScaffold("Photo Map", subtitle: "Document each paddock before & after", bottomInset: 40) {
            addCard
            if store.photoNotes.isEmpty {
                EmptyStateView(icon: "photo.on.rectangle", title: "No photos yet",
                               message: "Capture paddocks to compare grass before and after grazing.")
            } else {
                LazyVGrid(columns: cols, spacing: 12) {
                    ForEach(store.photoNotes) { n in thumb(n) }
                }
            }
        }
        .sheet(isPresented: $showCamera) { CameraPicker { img in handle(img) } }
        .sheet(isPresented: $showLibrary) { PhotoLibraryPicker { img in handle(img) } }
        .actionSheet(isPresented: $showSource) {
            ActionSheet(title: Text("Add photo"), buttons: [
                .default(Text("Camera")) { showCamera = true },
                .default(Text("Photo Library")) { showLibrary = true },
                .cancel()
            ])
        }
    }

    private var addCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: Theme.Space.m) {
                SectionHeader(title: "New photo", systemImage: "camera.fill")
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
                SegmentedSelector(items: [false, true], selection: $isAfter,
                                  label: { $0 ? "After" : "Before" },
                                  icon: { $0 ? "leaf.fill" : "circle.dotted" })
                ActionButton(title: "Add photo", systemImage: "plus") { showSource = true }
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

    private func thumb(_ n: PhotoNote) -> some View {
        ZStack(alignment: .topTrailing) {
            Group {
                if let img = PhotoStore.shared.loadImage(named: n.imageFileName) {
                    Image(uiImage: img).resizable().scaledToFill()
                } else {
                    Rectangle().fill(Theme.surfaceAlt).overlay(Image(systemName: "photo").foregroundColor(Theme.textDisabled))
                }
            }
            .frame(height: 150).frame(maxWidth: .infinity)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.m))
            .overlay(
                HStack {
                    TagChip(text: n.isAfter ? "AFTER" : "BEFORE", color: n.isAfter ? Theme.grassDeep : Theme.earth, filled: true)
                    Spacer()
                    Text(store.paddockName(n.paddockID)).font(.system(size: 10, weight: .bold))
                        .foregroundColor(.white).padding(.horizontal, 6).padding(.vertical, 3)
                        .background(Capsule().fill(Color.black.opacity(0.4)))
                }
                .padding(6),
                alignment: .bottom
            )
            Button(action: { store.deletePhotoNote(n) }) {
                Image(systemName: "xmark.circle.fill").foregroundColor(.white)
                    .background(Circle().fill(Color.black.opacity(0.4)))
            }
            .padding(6)
        }
    }

    private func handle(_ image: UIImage) {
        guard let fn = PhotoStore.shared.save(image) else { return }
        store.savePhotoNote(PhotoNote(paddockID: paddockID, imageFileName: fn, caption: "", isAfter: isAfter))
    }
}
