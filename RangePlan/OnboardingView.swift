//
//  OnboardingView.swift
//  RangePlan
//
//  Four interactive setup pages (O1–O4). Each page has a distinct gesture.
//  Looping animations are reset on disappear.
//

import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject var store: AppStore
    let onComplete: () -> Void

    @State private var page = 0
    @State private var paddockCount = 4
    @State private var areaEach: Double = 200
    @State private var flock = 20
    @State private var restDays = 21
    @State private var predator: Set<Int> = [5, 6, 20, 21, 22, 23]

    var body: some View {
        ZStack {
            MeadowBackground(showBlades: true)

            VStack(spacing: 0) {
                HStack {
                    Spacer()
                    Button("Skip") { finish() }
                        .font(Theme.caption(14))
                        .foregroundColor(Theme.textSecondary)
                        .padding(.horizontal, Theme.Space.m)
                        .padding(.top, Theme.Space.m)
                }

                TabView(selection: $page) {
                    PaddocksPage(count: $paddockCount, areaEach: $areaEach).tag(0)
                    FlockPage(flock: $flock, areaEach: areaEach, count: paddockCount).tag(1)
                    RestPage(restDays: $restDays).tag(2)
                    PredatorPage(predator: $predator).tag(3)
                }
                .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))

                HStack(spacing: 8) {
                    ForEach(0..<4) { i in
                        Capsule()
                            .fill(i == page ? Theme.grassDeep : Theme.stroke)
                            .frame(width: i == page ? 22 : 8, height: 8)
                            .animation(.spring(response: 0.4, dampingFraction: 0.7))
                    }
                }
                .padding(.vertical, 12)

                ActionButton(title: primaryTitle,
                             systemImage: page == 3 ? "play.circle.fill" : "arrow.right") {
                    advance()
                }
                .padding(.horizontal, Theme.Space.l)
                .padding(.bottom, Theme.Space.l)
            }
        }
    }

    private var primaryTitle: String {
        switch page {
        case 0: return "Set Paddocks"
        case 1: return "Set Flock"
        case 2: return "Set Rest"
        default: return "Start Rotation"
        }
    }

    private func advance() {
        if page < 3 {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) { page += 1 }
        } else {
            finish()
        }
    }

    private func finish() {
        store.setupFromOnboarding(paddockCount: paddockCount, areaEach: areaEach,
                                  flock: flock, restDays: restDays)
        store.setPredatorHours(predator)
        onComplete()
    }
}

// MARK: - O1 Paddocks (tap to add)

private struct PaddocksPage: View {
    @Binding var count: Int
    @Binding var areaEach: Double

    @State private var bursts: [Burst] = []
    @State private var pulse = false
    @State private var isVisible = true

    struct Burst: Identifiable { let id = UUID(); let angle: Double; var go = false }

    var body: some View {
        ScrollView {
            VStack(spacing: Theme.Space.l) {
                header("Divide the range", "Tap the meadow to add paddocks. More paddocks means longer rest between grazings.")

                ZStack {
                    ForEach(bursts) { b in
                        Circle().fill(Theme.grass)
                            .frame(width: 8, height: 8)
                            .offset(x: b.go ? CGFloat(cos(b.angle)) * 95 : 0,
                                    y: b.go ? CGFloat(sin(b.angle)) * 95 : 0)
                            .opacity(b.go ? 0 : 1)
                    }
                    ForEach(0..<count, id: \.self) { i in
                        let span = 360.0 / Double(count)
                        let start = Angle.degrees(-90 + Double(i) * span + 2)
                        let end = Angle.degrees(-90 + Double(i + 1) * span - 2)
                        PaddockSector(startAngle: start, endAngle: end, innerRatio: 0.5)
                            .fill(i % 2 == 0 ? Theme.grass : Theme.grassDeep)
                            .overlay(PaddockSector(startAngle: start, endAngle: end, innerRatio: 0.5)
                                .stroke(.white.opacity(0.5), lineWidth: 1.2))
                    }
                    Text("\(count)")
                        .font(.system(size: 30, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                }
                .frame(width: 180, height: 180)
                .scaleEffect(pulse ? 1.03 : 0.98)
                .contentShape(Circle())
                .onTapGesture { addPaddock() }

                CardView {
                    VStack(spacing: Theme.Space.m) {
                        StepperRow(label: "Paddocks", value: $count, range: 1...8, suffix: "zones")
                        LabeledNumberField(label: "Area per paddock", value: $areaEach, suffix: "m²")
                        HStack(spacing: 8) {
                            Image(systemName: "square.grid.3x3.fill").foregroundColor(Theme.grass)
                            Text("Rotation grid: \(count) paddocks · \(Formatters.decimal(areaEach, digits: 0)) m² each")
                                .font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                        }
                    }
                }
                .padding(.horizontal, Theme.Space.l)

                Spacer(minLength: 20)
            }
            .padding(.top, Theme.Space.m)
        }
        .onAppear {
            isVisible = true
            withAnimation(.easeInOut(duration: 1.3).repeatForever(autoreverses: true)) { pulse = true }
        }
        .onDisappear { isVisible = false; pulse = false }
    }

    private func addPaddock() {
        if count < 8 { withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) { count += 1 } }
        bursts = (0..<12).map { Burst(angle: Double($0) / 12 * 2 * .pi) }
        DispatchQueue.main.async {
            withAnimation(.easeOut(duration: 0.6)) { for i in bursts.indices { bursts[i].go = true } }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { bursts.removeAll() }
    }
}

// MARK: - O2 Flock (vertical drag)

private struct FlockPage: View {
    @Binding var flock: Int
    let areaEach: Double
    let count: Int

    @State private var dragStart: Int? = nil

    private var perPaddock: Double { Double(flock) / Double(max(1, count)) }

    var body: some View {
        ScrollView {
            VStack(spacing: Theme.Space.l) {
                header("Flock size", "Drag up or down to set how many birds you run. This drives stocking load on each paddock.")

                ZStack {
                    Circle().fill(Theme.surface)
                        .frame(width: 190, height: 190)
                        .overlay(Circle().stroke(Theme.stroke, lineWidth: 1.5))
                        .shadow(color: Theme.shadowCol, radius: 8)
                    Circle()
                        .trim(from: 0, to: CGFloat(min(1, Double(flock) / 200)))
                        .stroke(Theme.grassGradient, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .frame(width: 190, height: 190)
                    VStack(spacing: 2) {
                        Image(systemName: "bird.fill").font(.system(size: 22, weight: .bold))
                            .foregroundColor(Theme.grassDeep)
                        Text("\(flock)").font(.system(size: 40, weight: .heavy, design: .rounded))
                            .foregroundColor(Theme.textPrimary)
                        Text("birds").font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                    }
                    Image(systemName: "chevron.up").font(.system(size: 13, weight: .bold))
                        .foregroundColor(Theme.textDisabled).offset(y: -82)
                    Image(systemName: "chevron.down").font(.system(size: 13, weight: .bold))
                        .foregroundColor(Theme.textDisabled).offset(y: 82)
                }
                .contentShape(Circle())
                .gesture(
                    DragGesture()
                        .onChanged { v in
                            if dragStart == nil { dragStart = flock }
                            let delta = Int((-v.translation.height / 6).rounded())
                            flock = min(300, max(1, (dragStart ?? flock) + delta))
                        }
                        .onEnded { _ in dragStart = nil }
                )

                CardView {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeader(title: "Load preview", systemImage: "scalemass.fill")
                        birdDots
                        Text("≈ \(Formatters.decimal(perPaddock, digits: 0)) birds per paddock across \(count) zones")
                            .font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                    }
                }
                .padding(.horizontal, Theme.Space.l)
                Spacer(minLength: 20)
            }
            .padding(.top, Theme.Space.m)
        }
    }

    private var birdDots: some View {
        let shown = min(flock, 48)
        let cols = Array(repeating: GridItem(.flexible(), spacing: 6), count: 12)
        return LazyVGrid(columns: cols, spacing: 6) {
            ForEach(0..<shown, id: \.self) { _ in
                Image(systemName: "bird.fill").font(.system(size: 12)).foregroundColor(Theme.grass)
            }
            if flock > 48 {
                Text("+\(flock - 48)").font(.system(size: 11, weight: .bold)).foregroundColor(Theme.textSecondary)
            }
        }
    }
}

// MARK: - O3 Rest rule (scroll parallax + slider)

private struct RestPage: View {
    @Binding var restDays: Int
    @State private var offset: CGFloat = 0

    var body: some View {
        ScrollView {
            ZStack(alignment: .top) {
                // parallax grass that grows as you scroll
                Image(systemName: "leaf.fill")
                    .font(.system(size: 150, weight: .thin))
                    .foregroundColor(Theme.grass.opacity(0.10))
                    .scaleEffect(1 + max(0, offset) / 600)
                    .offset(x: -90, y: -offset * 0.25 + 30)

                VStack(spacing: Theme.Space.l) {
                    GeometryReader { proxy in
                        Color.clear.preference(key: ScrollOffsetKey.self,
                                               value: proxy.frame(in: .named("restScroll")).minY)
                    }
                    .frame(height: 0)

                    header("Rest rule", "Set how many days grass must rest before the flock returns. This is the gate that prevents overgrazing.")

                    ZStack {
                        Circle().fill(Theme.surfaceAlt).frame(width: 150, height: 150)
                        Circle()
                            .trim(from: 0, to: CGFloat(Double(restDays) / 45.0))
                            .stroke(Theme.grassGradient, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                            .frame(width: 150, height: 150)
                        VStack(spacing: 0) {
                            Text("\(restDays)").font(.system(size: 40, weight: .heavy, design: .rounded))
                                .foregroundColor(Theme.textPrimary)
                            Text("rest days").font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                        }
                    }

                    CardView {
                        VStack(alignment: .leading, spacing: 12) {
                            Slider(value: Binding(get: { Double(restDays) },
                                                  set: { restDays = Int($0.rounded()) }),
                                   in: 1...45, step: 1)
                                .accentColor(Theme.grass)
                            HStack {
                                Text("1 day").font(Theme.caption(11)).foregroundColor(Theme.textDisabled)
                                Spacer()
                                Text("45 days").font(Theme.caption(11)).foregroundColor(Theme.textDisabled)
                            }
                            HStack(spacing: 8) {
                                Image(systemName: "lock.shield.fill").foregroundColor(Theme.grass)
                                Text("A paddock stays locked for \(restDays) days after grazing, then turns ‘ripe’.")
                                    .font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                            }
                        }
                    }
                    .padding(.horizontal, Theme.Space.l)
                    Spacer(minLength: 40)
                }
                .padding(.top, Theme.Space.m)
            }
        }
        .coordinateSpace(name: "restScroll")
        .onPreferenceChange(ScrollOffsetKey.self) { offset = $0 }
    }
}

private struct ScrollOffsetKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = nextValue() }
}

// MARK: - O4 Predator hours (tap-toggle ring)

private struct PredatorPage: View {
    @Binding var predator: Set<Int>

    private func safeWindowText() -> String {
        var best: (Int, Int)? = nil
        var runStart: Int? = nil
        for h in 5...22 {
            let safe = h <= 21 && !predator.contains(h)
            if safe { if runStart == nil { runStart = h } }
            else if let s = runStart {
                if best == nil || (h - s) > (best!.1 - best!.0) { best = (s, h) }
                runStart = nil
            }
        }
        guard let w = best else { return "No safe window" }
        return "\(Formatters.hour(w.0))–\(Formatters.hour(w.1))"
    }

    var body: some View {
        ScrollView {
            VStack(spacing: Theme.Space.l) {
                header("Predator hours", "Tap the risky hours (dawn, dusk, night). We’ll highlight the safe window to let the flock out.")

                ZStack {
                    ForEach(0..<24, id: \.self) { h in
                        let span = 360.0 / 24.0
                        let start = Angle.degrees(-90 + Double(h) * span + 1)
                        let end = Angle.degrees(-90 + Double(h + 1) * span - 1)
                        let risky = predator.contains(h)
                        PaddockSector(startAngle: start, endAngle: end, innerRatio: 0.6)
                            .fill(risky ? Theme.overgraze : Theme.grass.opacity(0.85))
                            .overlay(PaddockSector(startAngle: start, endAngle: end, innerRatio: 0.6)
                                .stroke(.white.opacity(0.4), lineWidth: 1))
                            .contentShape(PaddockSector(startAngle: start, endAngle: end, innerRatio: 0.6))
                            .onTapGesture {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                    if risky { predator.remove(h) } else { predator.insert(h) }
                                }
                            }
                    }
                    VStack(spacing: 2) {
                        Image(systemName: "shield.lefthalf.filled").font(.system(size: 18, weight: .bold))
                            .foregroundColor(Theme.grassDeep)
                        Text("Safe").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                        Text(safeWindowText()).font(.system(size: 13, weight: .heavy, design: .rounded))
                            .foregroundColor(Theme.textPrimary)
                    }
                }
                .frame(width: 220, height: 220)

                HStack(spacing: 16) {
                    legendDot(Theme.overgraze, "Risky")
                    legendDot(Theme.grass.opacity(0.85), "Safe to graze")
                }
                Spacer(minLength: 20)
            }
            .padding(.top, Theme.Space.m)
        }
    }

    private func legendDot(_ c: Color, _ t: String) -> some View {
        HStack(spacing: 6) {
            Circle().fill(c).frame(width: 12, height: 12)
            Text(t).font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
        }
    }
}

// MARK: - Shared page header

private func header(_ title: String, _ subtitle: String) -> some View {
    VStack(spacing: 6) {
        Text(title).font(Theme.title(28)).multilineTextAlignment(.center)
            .foregroundColor(Theme.textPrimary)
        Text(subtitle).font(Theme.caption(13)).foregroundColor(Theme.textSecondary)
            .multilineTextAlignment(.center)
    }
    .padding(.horizontal, Theme.Space.l)
}
