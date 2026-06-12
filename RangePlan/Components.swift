//
//  Components.swift
//  RangePlan
//
//  Reusable UI kit — buttons, cards, chips, meters, inputs, scaffolds. iOS 14 safe.
//

import SwiftUI

// MARK: - Buttons

struct MeadowButtonStyle: ButtonStyle {
    enum Kind { case primary, secondary, earth, danger }
    var kind: Kind = .primary
    var fullWidth: Bool = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.heading(15))
            .foregroundColor(textColor)
            .padding(.vertical, 14)
            .padding(.horizontal, 18)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .background(background)
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Radius.m)
                    .stroke(kind == .secondary ? Theme.grass.opacity(0.4) : Color.clear, lineWidth: 1.4)
            )
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.m))
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.7))
    }

    private var textColor: Color {
        switch kind {
        case .primary: return Theme.textOnGrass
        case .secondary: return Color(hex: 0x1F3311)
        case .earth: return Theme.textOnEarth
        case .danger: return .white
        }
    }
    @ViewBuilder private var background: some View {
        switch kind {
        case .primary: Theme.grassGradient
        case .secondary: Theme.surfaceAlt
        case .earth: Theme.earthGradient
        case .danger: LinearGradient(colors: [Theme.overgraze, Theme.overgraze.opacity(0.82)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }
}

struct ActionButton: View {
    let title: String
    var systemImage: String? = nil
    var kind: MeadowButtonStyle.Kind = .primary
    var fullWidth: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let img = systemImage { Image(systemName: img).font(.system(size: 15, weight: .bold)) }
                Text(title)
            }
        }
        .buttonStyle(MeadowButtonStyle(kind: kind, fullWidth: fullWidth))
    }
}

// MARK: - Card

struct CardView<Content: View>: View {
    var padding: CGFloat = Theme.Space.m
    let content: () -> Content
    init(padding: CGFloat = Theme.Space.m, @ViewBuilder content: @escaping () -> Content) {
        self.padding = padding; self.content = content
    }
    var body: some View {
        content()
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: Theme.Radius.m).fill(Theme.surface))
            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m).stroke(Theme.stroke, lineWidth: 1))
            .shadow(color: Theme.shadowCol, radius: 8, x: 0, y: 4)
    }
}

// MARK: - Chips & tags

struct TagChip: View {
    let text: String
    var color: Color = Theme.grass
    var systemImage: String? = nil
    var filled: Bool = false

    var body: some View {
        HStack(spacing: 4) {
            if let img = systemImage { Image(systemName: img).font(.system(size: 10, weight: .bold)) }
            Text(text).font(.system(size: 11, weight: .bold, design: .rounded))
        }
        .foregroundColor(filled ? .white : color)
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(
            Capsule().fill(filled ? color : color.opacity(0.14))
        )
    }
}

struct PhaseBadge: View {
    let phase: PaddockPhase
    var detail: String? = nil
    var body: some View {
        TagChip(text: detail ?? phase.displayName, color: phase.color, systemImage: phase.icon, filled: true)
    }
}

// MARK: - Stat tile

struct StatTile: View {
    let value: String
    let label: String
    var systemImage: String
    var tint: Color = Theme.grass

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: systemImage)
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(tint)
            Text(value).font(Theme.title(22)).foregroundColor(Theme.textPrimary)
            Text(label).font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(Theme.Space.m)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.m).fill(Theme.surface))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m).stroke(tint.opacity(0.25), lineWidth: 1))
    }
}

// MARK: - Grass health meter

struct GrassHealthMeter: View {
    let score: Int          // 1...5
    var size: CGFloat = 16
    var body: some View {
        HStack(spacing: 3) {
            ForEach(1...5, id: \.self) { i in
                Image(systemName: "leaf.fill")
                    .font(.system(size: size, weight: .bold))
                    .foregroundColor(i <= score ? leafColor : Theme.stroke)
            }
        }
    }
    private var leafColor: Color {
        switch score {
        case ...2: return Theme.overgraze
        case 3: return Theme.tired
        default: return Theme.grass
        }
    }
}

struct GrassHealthPicker: View {
    @Binding var score: Int
    var body: some View {
        HStack(spacing: 8) {
            ForEach(1...5, id: \.self) { i in
                Button(action: {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { score = i }
                }) {
                    Image(systemName: "leaf.fill")
                        .font(.system(size: 26, weight: .bold))
                        .foregroundColor(i <= score ? color : Theme.stroke)
                        .scaleEffect(i == score ? 1.18 : 1)
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
    }
    private var color: Color {
        switch score { case ...2: return Theme.overgraze; case 3: return Theme.tired; default: return Theme.grass }
    }
}

// MARK: - Progress bar

struct MeadowProgressBar: View {
    var value: Double    // 0...1
    var tint: Color = Theme.grass
    var height: CGFloat = 10
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.surfaceAlt)
                Capsule().fill(tint)
                    .frame(width: max(0, min(1, value)) * geo.size.width)
            }
            .overlay(Capsule().stroke(Theme.stroke, lineWidth: 1))
        }
        .frame(height: height)
    }
}

// MARK: - Inputs

struct LabeledField: View {
    let label: String
    @Binding var text: String
    var placeholder: String = ""
    var keyboard: UIKeyboardType = .default

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label.uppercased()).font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
            TextField(placeholder, text: $text)
                .font(Theme.body())
                .foregroundColor(Theme.textPrimary)
                .keyboardType(keyboard)
                .padding(12)
                .background(RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.surfaceAlt))
                .overlay(RoundedRectangle(cornerRadius: Theme.Radius.s).stroke(Theme.stroke, lineWidth: 1))
        }
    }
}

struct LabeledNumberField: View {
    let label: String
    @Binding var value: Double
    var suffix: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label.uppercased()).font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
            HStack {
                TextField("0", text: Binding(
                    get: { value == 0 ? "" : Formatters.decimal(value, digits: 2) },
                    set: { value = Double($0.replacingOccurrences(of: ",", with: ".")) ?? 0 }
                ))
                .keyboardType(.decimalPad)
                .font(Theme.body())
                .foregroundColor(Theme.textPrimary)
                if !suffix.isEmpty { Text(suffix).font(Theme.caption()).foregroundColor(Theme.textSecondary) }
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.surfaceAlt))
            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.s).stroke(Theme.stroke, lineWidth: 1))
        }
    }
}

struct StepperRow: View {
    let label: String
    @Binding var value: Int
    var range: ClosedRange<Int> = 1...99
    var suffix: String = ""

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(Theme.heading(15)).foregroundColor(Theme.textPrimary)
                Text("\(value)\(suffix.isEmpty ? "" : " " + suffix)")
                    .font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
            }
            Spacer()
            HStack(spacing: 0) {
                stepButton("minus") { if value > range.lowerBound { value -= 1 } }
                Text("\(value)")
                    .font(Theme.heading(16)).foregroundColor(Theme.textPrimary)
                    .frame(minWidth: 44)
                stepButton("plus") { if value < range.upperBound { value += 1 } }
            }
            .background(RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.surfaceAlt))
            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.s).stroke(Theme.stroke, lineWidth: 1))
        }
    }

    private func stepButton(_ icon: String, _ action: @escaping () -> Void) -> some View {
        Button(action: { withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { action() } }) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(Theme.grass)
                .frame(width: 42, height: 40)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Section header

struct SectionHeader: View {
    let title: String
    var subtitle: String? = nil
    var systemImage: String? = nil
    var body: some View {
        HStack(spacing: 8) {
            if let img = systemImage {
                Image(systemName: img).font(.system(size: 14, weight: .bold)).foregroundColor(Theme.grass)
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(Theme.heading(16)).foregroundColor(Theme.textPrimary)
                if let s = subtitle { Text(s).font(Theme.caption(11)).foregroundColor(Theme.textSecondary) }
            }
            Spacer()
        }
    }
}

// MARK: - Empty state

struct EmptyStateView: View {
    let icon: String
    let title: String
    let message: String
    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 40, weight: .regular))
                .foregroundColor(Theme.grass.opacity(0.55))
            Text(title).font(Theme.heading(16)).foregroundColor(Theme.textPrimary)
            Text(message).font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 30)
    }
}

// MARK: - Screen scaffold

struct ScreenScaffold<Content: View>: View {
    let title: String
    var subtitle: String? = nil
    var bottomInset: CGFloat = 110
    let content: () -> Content

    init(_ title: String, subtitle: String? = nil, bottomInset: CGFloat = 110,
         @ViewBuilder content: @escaping () -> Content) {
        self.title = title; self.subtitle = subtitle
        self.bottomInset = bottomInset; self.content = content
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.m) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(Theme.title(27)).foregroundColor(Theme.textPrimary)
                    if let s = subtitle { Text(s).font(Theme.caption(13)).foregroundColor(Theme.textSecondary) }
                }
                .padding(.top, 6)
                content()
            }
            .padding(Theme.Space.m)
            .padding(.bottom, bottomInset)
        }
        .meadowScreen()
    }
}

// MARK: - Navigation row

struct NavRow<Destination: View>: View {
    let icon: String
    let title: String
    var subtitle: String = ""
    var tint: Color = Theme.grass
    var badge: Int = 0
    let destination: Destination

    init(icon: String, title: String, subtitle: String = "", tint: Color = Theme.grass,
         badge: Int = 0, @ViewBuilder destination: () -> Destination) {
        self.icon = icon; self.title = title; self.subtitle = subtitle
        self.tint = tint; self.badge = badge; self.destination = destination()
    }

    var body: some View {
        NavigationLink(destination: destination) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12).fill(tint.opacity(0.16)).frame(width: 44, height: 44)
                    Image(systemName: icon).foregroundColor(tint).font(.system(size: 18, weight: .semibold))
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(Theme.heading(15)).foregroundColor(Theme.textPrimary)
                    if !subtitle.isEmpty {
                        Text(subtitle).font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                    }
                }
                Spacer()
                if badge > 0 { TagChip(text: "\(badge)", color: Theme.overgraze, filled: true) }
                Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Theme.textSecondary)
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: Theme.Radius.m).fill(Theme.surface))
            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m).stroke(Theme.stroke, lineWidth: 1))
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Keyboard dismissal helper

extension View {
    func dismissKeyboardOnTap() -> some View {
        onTapGesture {
            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        }
    }
}
