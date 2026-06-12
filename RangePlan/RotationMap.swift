//
//  RotationMap.swift
//  RangePlan
//
//  The signature sector-ring map. Paddocks render as wedges colored by rotation
//  phase; tapping a wedge selects it. Center hub shows the flock's location.
//

import SwiftUI

struct RotationMapView: View {
    @EnvironmentObject var store: AppStore
    @Binding var selectedID: UUID?
    var diameter: CGFloat = 280

    private let innerRatio: CGFloat = 0.46
    private let gapDegrees: Double = 1.6

    var body: some View {
        let paddocks = store.paddocks
        ZStack {
            if paddocks.isEmpty {
                Circle().stroke(Theme.stroke, style: StrokeStyle(lineWidth: 2, dash: [6, 6]))
                    .frame(width: diameter, height: diameter)
                Text("No paddocks yet")
                    .font(Theme.caption()).foregroundColor(Theme.textSecondary)
            } else {
                ForEach(Array(paddocks.enumerated()), id: \.element.id) { idx, p in
                    sector(index: idx, total: paddocks.count, paddock: p)
                }
                ForEach(Array(paddocks.enumerated()), id: \.element.id) { idx, p in
                    label(index: idx, total: paddocks.count, paddock: p)
                        .allowsHitTesting(false)
                }
                centerHub
                    .allowsHitTesting(false)
            }
        }
        .frame(width: diameter, height: diameter)
    }

    // MARK: Geometry

    private func angles(_ index: Int, _ total: Int) -> (start: Angle, end: Angle) {
        let span = 360.0 / Double(total)
        let start = -90.0 + Double(index) * span + gapDegrees
        let end = -90.0 + Double(index + 1) * span - gapDegrees
        return (.degrees(start), .degrees(end))
    }

    private func midPoint(_ index: Int, _ total: Int, radiusFactor: CGFloat) -> CGPoint {
        let span = 360.0 / Double(total)
        let mid = -90.0 + (Double(index) + 0.5) * span
        let rad = mid * Double.pi / 180
        let r = Double(diameter) / 2 * Double(radiusFactor)
        let cx = Double(diameter) / 2 + cos(rad) * r
        let cy = Double(diameter) / 2 + sin(rad) * r
        return CGPoint(x: cx, y: cy)
    }

    // MARK: Sector wedge

    private func sector(index: Int, total: Int, paddock: Paddock) -> some View {
        let (start, end) = angles(index, total)
        let isSelected = paddock.id == selectedID
        let color = store.sectorColor(paddock)
        return PaddockSector(startAngle: start, endAngle: end, innerRatio: innerRatio)
            .fill(LinearGradient(colors: [color, color.opacity(0.72)],
                                 startPoint: .top, endPoint: .bottom))
            .overlay(
                PaddockSector(startAngle: start, endAngle: end, innerRatio: innerRatio)
                    .stroke(isSelected ? Theme.textPrimary : Color.white.opacity(0.5),
                            lineWidth: isSelected ? 3 : 1.4)
            )
            .scaleEffect(isSelected ? 1.04 : 1)
            .shadow(color: isSelected ? color.opacity(0.5) : .clear, radius: 8)
            .animation(.spring(response: 0.35, dampingFraction: 0.7))
            .contentShape(PaddockSector(startAngle: start, endAngle: end, innerRatio: innerRatio))
            .onTapGesture {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                    selectedID = paddock.id
                }
            }
    }

    // MARK: Wedge label

    private func label(index: Int, total: Int, paddock: Paddock) -> some View {
        let phase = store.phase(paddock)
        let detail: String
        switch phase {
        case .resting: detail = "\(store.daysUntilReady(paddock))d"
        case .ready: detail = "ripe"
        case .active: detail = "\(store.daysOnPaddock(paddock))d"
        case .overgrazed: detail = "!"
        }
        return VStack(spacing: 1) {
            Image(systemName: phase.icon).font(.system(size: 12, weight: .bold))
            Text(detail).font(.system(size: 10, weight: .heavy, design: .rounded))
        }
        .foregroundColor(.white)
        .position(midPoint(index, total, radiusFactor: 0.73))
    }

    // MARK: Center hub

    private var centerHub: some View {
        let active = store.activePaddock
        return ZStack {
            Circle().fill(Theme.surface)
                .frame(width: diameter * innerRatio - 8, height: diameter * innerRatio - 8)
                .overlay(Circle().stroke(Theme.stroke, lineWidth: 1.5))
                .shadow(color: Theme.shadowCol, radius: 6)
            VStack(spacing: 2) {
                Image(systemName: "bird.fill")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(Theme.grassDeep)
                Text("\(store.flockSize)")
                    .font(.system(size: 22, weight: .heavy, design: .rounded))
                    .foregroundColor(Theme.textPrimary)
                Text(active?.name ?? "No flock")
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .foregroundColor(Theme.textSecondary)
                    .lineLimit(1)
                    .frame(maxWidth: diameter * innerRatio - 26)
            }
        }
    }
}
