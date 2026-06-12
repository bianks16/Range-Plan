//
//  SettingsView.swift
//  RangePlan
//
//  Feature 14 — paddocks, rest rule, units, theme, backup & data.
//

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var store: AppStore
    @AppStorage(DefaultsKey.themeMode) private var themeModeRaw = ThemeMode.light.rawValue
    @AppStorage(DefaultsKey.areaUnit) private var areaUnitRaw = AreaUnit.squareMeters.rawValue
    @AppStorage(DefaultsKey.hasCompletedOnboarding) private var hasCompletedOnboarding = true

    @State private var exportItem: ShareItem?
    @State private var confirmSample = false
    @State private var confirmWipe = false
    @State private var toast: String?

    struct ShareItem: Identifiable { let id = UUID(); let url: URL }

    private var themeMode: Binding<ThemeMode> {
        Binding(get: { ThemeMode(rawValue: themeModeRaw) ?? .light }, set: { themeModeRaw = $0.rawValue })
    }
    private var areaUnit: Binding<AreaUnit> {
        Binding(get: { AreaUnit(rawValue: areaUnitRaw) ?? .squareMeters },
                set: { areaUnitRaw = $0.rawValue; store.objectWillChange.send() })
    }

    var body: some View {
        ScreenScaffold("Settings", subtitle: "Tune the rotation & app", bottomInset: 40) {
            flockCard
            themeCard
            unitsCard
            backupCard
            dataCard
            if let t = toast {
                Text(t).font(Theme.caption(12)).foregroundColor(Theme.grassDeep).frame(maxWidth: .infinity)
            }
        }
        .sheet(item: $exportItem) { item in ShareSheet(items: [item.url]) }
        .actionSheet(isPresented: $confirmSample) {
            ActionSheet(title: Text("Load sample data?"),
                        message: Text("Replaces current paddocks with a demo range."),
                        buttons: [.default(Text("Load Sample")) { store.loadSampleData(); flash("Sample loaded") }, .cancel()])
        }
        .actionSheet(isPresented: $confirmWipe) {
            ActionSheet(title: Text("Erase all data?"),
                        message: Text("Removes every paddock, log and photo. This can't be undone."),
                        buttons: [.destructive(Text("Erase Everything")) { store.wipeAll(); flash("All data erased") }, .cancel()])
        }
    }

    // MARK: Cards

    private var flockCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: Theme.Space.m) {
                SectionHeader(title: "Rotation rules", systemImage: "arrow.triangle.2.circlepath")
                StepperRow(label: "Flock size",
                           value: Binding(get: { store.flockSize }, set: { store.setFlockSize($0) }),
                           range: 1...500, suffix: "birds")
                StepperRow(label: "Rest rule",
                           value: Binding(get: { store.restRuleDays }, set: { store.setRestRuleDays($0) }),
                           range: 1...60, suffix: "days")
                HStack(spacing: 8) {
                    Image(systemName: "info.circle.fill").foregroundColor(Theme.grass)
                    Text("Paddocks must rest \(store.restRuleDays) days before the flock can return.")
                        .font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                }
            }
        }
    }

    private var themeCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Appearance", systemImage: "paintbrush.fill")
                SegmentedSelector(items: ThemeMode.allCases, selection: themeMode,
                                  label: { $0.displayName }, icon: { $0.icon })
                Text("Changes the whole app instantly and is remembered.")
                    .font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
            }
        }
    }

    private var unitsCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Area units", systemImage: "ruler.fill")
                SegmentedSelector(items: AreaUnit.allCases, selection: areaUnit, label: { $0.displayName })
                Text("Example paddock: \(store.areaString(store.paddocks.first?.area ?? 200))")
                    .font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
            }
        }
    }

    private var backupCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Backup & export", systemImage: "tray.and.arrow.up.fill")
                ActionButton(title: "Export data (JSON)", systemImage: "square.and.arrow.up", kind: .secondary) { exportJSON() }
                NavigationLink(destination: ReportBuilderView()) {
                    HStack {
                        Image(systemName: "doc.text.fill").foregroundColor(Theme.earth)
                        Text("Build PDF report").font(Theme.heading(14)).foregroundColor(Theme.textPrimary)
                        Spacer()
                        Image(systemName: "chevron.right").font(.system(size: 12, weight: .bold)).foregroundColor(Theme.textSecondary)
                    }
                    .padding(.vertical, 4)
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
    }

    private var dataCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Data", systemImage: "externaldrive.fill")
                ActionButton(title: "Load sample range", systemImage: "sparkles", kind: .earth) { confirmSample = true }
                ActionButton(title: "Erase all data", systemImage: "trash", kind: .danger) { confirmWipe = true }
            }
        }
    }

    // MARK: Actions

    private func exportJSON() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted]
        guard let data = try? encoder.encode(store.data) else { flash("Export failed"); return }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("RangePlan-Backup.json")
        do {
            try data.write(to: url, options: [.atomic])
            exportItem = ShareItem(url: url)
        } catch { flash("Export failed") }
    }

    private func flash(_ msg: String) {
        withAnimation { toast = msg }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { withAnimation { if toast == msg { toast = nil } } }
    }
}
