//
//  Charts.swift
//  RangePlan
//
//  Hand-drawn charts (no SwiftUI Charts) + a reusable segmented selector.
//

import SwiftUI

struct ChartDatum: Identifiable {
    let id = UUID()
    let label: String
    let value: Double
    var color: Color = Theme.grass
}

// MARK: - Bar chart

struct BarChartView: View {
    let data: [ChartDatum]
    var height: CGFloat = 150
    private var maxValue: Double { max(data.map { $0.value }.max() ?? 1, 1) }

    var body: some View {
        HStack(alignment: .bottom, spacing: 10) {
            ForEach(data) { d in
                VStack(spacing: 6) {
                    Text(Formatters.decimal(d.value, digits: 0))
                        .font(Theme.caption(10)).foregroundColor(Theme.textSecondary)
                    RoundedRectangle(cornerRadius: 6)
                        .fill(LinearGradient(colors: [d.color, d.color.opacity(0.55)],
                                             startPoint: .top, endPoint: .bottom))
                        .frame(height: max(CGFloat(d.value / maxValue) * height, 4))
                    Text(d.label)
                        .font(Theme.caption(10)).foregroundColor(Theme.textSecondary)
                        .lineLimit(1).minimumScaleFactor(0.7)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .frame(height: height + 38)
    }
}

// MARK: - Line chart (e.g. grass-health trend)

struct LineChartView: View {
    let values: [Double]
    var tint: Color = Theme.grass
    var height: CGFloat = 150
    var yMax: Double? = nil

    private var maxValue: Double { max(yMax ?? (values.max() ?? 1), 1) }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let step = values.count > 1 ? w / CGFloat(values.count - 1) : w
            ZStack {
                Path { p in
                    for i in 0...4 {
                        let y = h * CGFloat(i) / 4
                        p.move(to: CGPoint(x: 0, y: y)); p.addLine(to: CGPoint(x: w, y: y))
                    }
                }
                .stroke(Theme.stroke.opacity(0.6), lineWidth: 0.5)

                if values.count > 1 {
                    Path { p in
                        p.move(to: CGPoint(x: 0, y: h))
                        for (i, v) in values.enumerated() {
                            p.addLine(to: CGPoint(x: CGFloat(i) * step, y: h - CGFloat(v / maxValue) * h))
                        }
                        p.addLine(to: CGPoint(x: CGFloat(values.count - 1) * step, y: h))
                        p.closeSubpath()
                    }
                    .fill(LinearGradient(colors: [tint.opacity(0.30), tint.opacity(0.02)],
                                         startPoint: .top, endPoint: .bottom))

                    Path { p in
                        p.move(to: CGPoint(x: 0, y: h - CGFloat(values[0] / maxValue) * h))
                        for (i, v) in values.enumerated() {
                            p.addLine(to: CGPoint(x: CGFloat(i) * step, y: h - CGFloat(v / maxValue) * h))
                        }
                    }
                    .stroke(tint, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                }

                ForEach(Array(values.enumerated()), id: \.offset) { i, v in
                    Circle().fill(tint)
                        .frame(width: 7, height: 7)
                        .position(x: values.count > 1 ? CGFloat(i) * step : w / 2,
                                  y: h - CGFloat(v / maxValue) * h)
                }
            }
        }
        .frame(height: height)
    }
}

// MARK: - Donut chart

struct DonutChartView: View {
    let data: [ChartDatum]
    var size: CGFloat = 150
    var lineWidth: CGFloat = 24
    var centerTitle: String = ""
    var centerSubtitle: String = ""

    private var total: Double { max(data.reduce(0) { $0 + $1.value }, 0.0001) }

    var body: some View {
        ZStack {
            ForEach(Array(segments().enumerated()), id: \.offset) { _, seg in
                Circle()
                    .trim(from: seg.start, to: seg.end)
                    .stroke(seg.color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .butt))
                    .rotationEffect(.degrees(-90))
            }
            VStack(spacing: 0) {
                Text(centerTitle).font(Theme.title(20)).foregroundColor(Theme.textPrimary)
                Text(centerSubtitle).font(Theme.caption(10)).foregroundColor(Theme.textSecondary)
            }
        }
        .frame(width: size, height: size)
    }

    private func segments() -> [(start: CGFloat, end: CGFloat, color: Color)] {
        var result: [(CGFloat, CGFloat, Color)] = []
        var running: Double = 0
        for d in data {
            let start = running / total
            running += d.value
            result.append((CGFloat(start), CGFloat(running / total), d.color))
        }
        return result
    }
}

struct LegendRow: View {
    let color: Color
    let label: String
    let value: String
    var body: some View {
        HStack(spacing: 8) {
            Circle().fill(color).frame(width: 10, height: 10)
            Text(label).font(Theme.caption(12)).foregroundColor(Theme.textPrimary)
            Spacer()
            Text(value).font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
        }
    }
}

// MARK: - Reusable segmented selector

struct SegmentedSelector<T: Hashable>: View {
    let items: [T]
    @Binding var selection: T
    let label: (T) -> String
    var icon: ((T) -> String)? = nil

    var body: some View {
        HStack(spacing: 6) {
            ForEach(items, id: \.self) { item in
                Button(action: {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) { selection = item }
                }) {
                    HStack(spacing: 5) {
                        if let icon = icon {
                            Image(systemName: icon(item)).font(.system(size: 12, weight: .bold))
                        }
                        Text(label(item)).font(.system(size: 13, weight: .semibold, design: .rounded))
                    }
                    .foregroundColor(selection == item ? .white : Theme.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: Theme.Radius.s)
                            .fill(selection == item ? Theme.grass : Color.clear)
                    )
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding(4)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.m).fill(Theme.surfaceAlt))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m).stroke(Theme.stroke, lineWidth: 1))
    }
}
