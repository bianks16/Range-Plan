//
//  SplashView.swift
//  RangePlan
//
//  Thematic splash: a ring of meadow sectors recovers from trampled to green
//  (the rotation metaphor). Single coordinator timer; all loops torn down on exit.
//

import SwiftUI

struct SplashView: View {
    let onFinish: () -> Void

    private let sectorCount = 6

    // teardown flag
    @State private var isVisible = true

    // staged reveals
    @State private var showGrid = false
    @State private var showRing = false
    @State private var showLogo = false
    @State private var exiting = false

    // looping layers (must reset on teardown)
    @State private var sweep: CGFloat = 0
    @State private var bladeSway = false
    @State private var shimmer = false

    // coordinator
    @State private var timer: Timer?
    @State private var elapsed: Double = 0

    var body: some View {
        ZStack {
            // L1 — background + furrow grid + shimmer
            Theme.background.ignoresSafeArea()

            MeadowGrid(spacing: 32)
                .stroke(Theme.grass.opacity(showGrid ? 0.12 : 0), lineWidth: 0.8)
                .ignoresSafeArea()

            LinearGradient(colors: [.clear, Theme.lime.opacity(0.18), .clear],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
                .frame(width: 260)
                .rotationEffect(.degrees(22))
                .offset(x: shimmer ? 300 : -300, y: shimmer ? 220 : -220)
                .ignoresSafeArea()
                .opacity(showGrid ? 1 : 0)

            // L2 — recovering sector ring
            ZStack {
                ForEach(0..<sectorCount, id: \.self) { i in
                    sectorView(i)
                }
                // central grass blades growing
                GrassBladeMark()
                    .stroke(Theme.grassDeep, style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                    .frame(width: 44, height: 58)
                    .rotationEffect(.degrees(bladeSway ? 5 : -5), anchor: .bottom)
                    .opacity(showRing ? 1 : 0)
            }
            .frame(width: 210, height: 210)
            .opacity(showRing ? 1 : 0)
            .scaleEffect(showRing ? (exiting ? 1.7 : 1) : 0.6)
            .opacity(exiting ? 0 : 1)
            .offset(y: -40)

            // L3 — logo + title
            VStack(spacing: 16) {
                Spacer()
                logoMark
                    .scaleEffect(showLogo ? (exiting ? 1.4 : 1) : 0.4)
                    .opacity(showLogo ? (exiting ? 0 : 1) : 0)

                VStack(spacing: 5) {
                    Text("RANGE PLAN")
                        .font(.system(size: 30, weight: .heavy, design: .rounded))
                        .foregroundColor(Theme.textPrimary)
                        .tracking(2)
                    Text("Rotate the range, rest the grass.")
                        .font(Theme.caption(13))
                        .foregroundColor(Theme.textSecondary)
                }
                .opacity(showLogo ? (exiting ? 0 : 1) : 0)
                .offset(y: showLogo ? 0 : 16)
            }
            .padding(.bottom, 70)
        }
        .onAppear { start() }
        .onDisappear { teardown() }
    }

    // MARK: Sector ring piece

    private func sectorView(_ i: Int) -> some View {
        let span = 360.0 / Double(sectorCount)
        let start = Angle.degrees(-90 + Double(i) * span + 2)
        let end = Angle.degrees(-90 + Double(i + 1) * span - 2)
        // sector turns green as the recovery sweep passes it
        let threshold = CGFloat(i) / CGFloat(sectorCount)
        let recovered = sweep >= threshold
        let color = recovered ? Theme.grass : Theme.earth.opacity(0.7)
        return PaddockSector(startAngle: start, endAngle: end, innerRatio: 0.5)
            .fill(LinearGradient(colors: [color, color.opacity(0.65)], startPoint: .top, endPoint: .bottom))
            .overlay(PaddockSector(startAngle: start, endAngle: end, innerRatio: 0.5)
                .stroke(Color.white.opacity(0.5), lineWidth: 1.2))
            .animation(.easeInOut(duration: 0.4))
    }

    private var logoMark: some View {
        ZStack {
            ForEach(0..<sectorCount, id: \.self) { i in
                let span = 360.0 / Double(sectorCount)
                let start = Angle.degrees(-90 + Double(i) * span + 4)
                let end = Angle.degrees(-90 + Double(i + 1) * span - 4)
                PaddockSector(startAngle: start, endAngle: end, innerRatio: 0.55)
                    .fill(i % 2 == 0 ? Theme.grass : Theme.grassDeep)
            }
            LeafMark()
                .stroke(.white, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                .frame(width: 22, height: 30)
        }
        .frame(width: 92, height: 92)
        .shadow(color: Theme.grassGlow, radius: 14)
    }

    // MARK: Coordinator

    private func start() {
        isVisible = true
        withAnimation(.easeInOut(duration: 2.0).repeatForever(autoreverses: true)) { sweep = 1 }
        withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) { bladeSway = true }
        withAnimation(.linear(duration: 2.6).repeatForever(autoreverses: false)) { shimmer = true }

        elapsed = 0
        let t = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { _ in
            elapsed += 0.05
            tick()
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    private func tick() {
        guard isVisible else { return }
        if elapsed >= 0.1 && !showGrid {
            withAnimation(.easeOut(duration: 0.6)) { showGrid = true }
        }
        if elapsed >= 0.5 && !showRing {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) { showRing = true }
        }
        if elapsed >= 1.4 && !showLogo {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.6)) { showLogo = true }
        }
        if elapsed >= 2.2 && !exiting {
            withAnimation(.easeIn(duration: 0.55)) { exiting = true }
        }
        if elapsed >= 2.8 {
            timer?.invalidate(); timer = nil
            onFinish()
        }
    }

    private func teardown() {
        isVisible = false
        timer?.invalidate(); timer = nil
        sweep = 0
        bladeSway = false
        shimmer = false
        showGrid = false
        showRing = false
        showLogo = false
        exiting = false
    }
}
