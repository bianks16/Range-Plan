//
//  MeadowBackground.swift
//  RangePlan
//
//  Reusable meadow backdrop + shared vector shapes (sector wedge, grass blade, leaf).
//

import SwiftUI

// MARK: - Field furrow grid

struct MeadowGrid: Shape {
    var spacing: CGFloat = 30
    func path(in rect: CGRect) -> Path {
        var p = Path()
        var x: CGFloat = 0
        while x <= rect.width {
            p.move(to: CGPoint(x: x, y: 0))
            p.addLine(to: CGPoint(x: x, y: rect.height))
            x += spacing
        }
        var y: CGFloat = 0
        while y <= rect.height {
            p.move(to: CGPoint(x: 0, y: y))
            p.addLine(to: CGPoint(x: rect.width, y: y))
            y += spacing
        }
        return p
    }
}

// MARK: - Annular sector wedge (the paddock-map building block)

struct PaddockSector: Shape {
    var startAngle: Angle
    var endAngle: Angle
    var innerRatio: CGFloat = 0.42

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let outer = min(rect.width, rect.height) / 2
        let inner = outer * innerRatio
        var p = Path()
        p.addArc(center: center, radius: outer, startAngle: startAngle, endAngle: endAngle, clockwise: false)
        p.addArc(center: center, radius: inner, startAngle: endAngle, endAngle: startAngle, clockwise: true)
        p.closeSubpath()
        return p
    }
}

// MARK: - Grass blade cluster (drawn, used decoratively)

struct GrassBladeMark: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height
        // three blades fanning out from a base
        p.move(to: CGPoint(x: w * 0.5, y: h))
        p.addQuadCurve(to: CGPoint(x: w * 0.18, y: h * 0.05),
                       control: CGPoint(x: w * 0.25, y: h * 0.5))
        p.move(to: CGPoint(x: w * 0.5, y: h))
        p.addQuadCurve(to: CGPoint(x: w * 0.5, y: h * -0.02),
                       control: CGPoint(x: w * 0.5, y: h * 0.45))
        p.move(to: CGPoint(x: w * 0.5, y: h))
        p.addQuadCurve(to: CGPoint(x: w * 0.82, y: h * 0.05),
                       control: CGPoint(x: w * 0.75, y: h * 0.5))
        return p
    }
}

// MARK: - Leaf mark (logo accent)

struct LeafMark: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height
        p.move(to: CGPoint(x: w * 0.5, y: h))
        p.addQuadCurve(to: CGPoint(x: w * 0.5, y: 0),
                       control: CGPoint(x: w * 0.02, y: h * 0.35))
        p.addQuadCurve(to: CGPoint(x: w * 0.5, y: h),
                       control: CGPoint(x: w * 0.98, y: h * 0.35))
        p.closeSubpath()
        // mid vein
        p.move(to: CGPoint(x: w * 0.5, y: h * 0.92))
        p.addLine(to: CGPoint(x: w * 0.5, y: h * 0.1))
        return p
    }
}

// MARK: - Background view + modifier

struct MeadowBackground: View {
    var showBlades: Bool = true

    var body: some View {
        ZStack {
            Theme.background
            MeadowGrid(spacing: 30)
                .stroke(Theme.grass.opacity(0.06), lineWidth: 0.6)
            MeadowGrid(spacing: 150)
                .stroke(Theme.grass.opacity(0.10), lineWidth: 1)

            if showBlades {
                GrassBladeMark()
                    .stroke(Theme.grass.opacity(0.16),
                            style: StrokeStyle(lineWidth: 2, lineCap: .round))
                    .frame(width: 70, height: 90)
                    .position(x: 44, y: UIScreen.main.bounds.height - 120)
                GrassBladeMark()
                    .stroke(Theme.grass.opacity(0.12),
                            style: StrokeStyle(lineWidth: 2, lineCap: .round))
                    .frame(width: 54, height: 70)
                    .position(x: UIScreen.main.bounds.width - 40, y: UIScreen.main.bounds.height - 90)
            }
        }
        .ignoresSafeArea()
    }
}

extension View {
    func meadowScreen(showBlades: Bool = true) -> some View {
        ZStack {
            MeadowBackground(showBlades: showBlades)
            self
        }
    }
}
