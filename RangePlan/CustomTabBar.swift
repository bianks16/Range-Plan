//
//  CustomTabBar.swift
//  RangePlan
//
//  Themed bottom tab bar (not system TabView).
//

import SwiftUI

enum AppTab: Int, CaseIterable, Identifiable {
    case rotation, paddocks, grazing, insights, more
    var id: Int { rawValue }

    var title: String {
        switch self {
        case .rotation: return "Rotation"
        case .paddocks: return "Paddocks"
        case .grazing: return "Grazing"
        case .insights: return "Insights"
        case .more: return "More"
        }
    }
    var icon: String {
        switch self {
        case .rotation: return "arrow.triangle.2.circlepath"
        case .paddocks: return "square.grid.2x2.fill"
        case .grazing: return "leaf.fill"
        case .insights: return "chart.bar.fill"
        case .more: return "ellipsis.circle.fill"
        }
    }
}

struct CustomTabBar: View {
    @Binding var selection: AppTab
    var badge: Int = 0   // overgraze count, shown on Rotation

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases) { tab in
                Button(action: {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { selection = tab }
                }) {
                    VStack(spacing: 4) {
                        ZStack {
                            Image(systemName: tab.icon)
                                .font(.system(size: 19, weight: .semibold))
                                .foregroundColor(selection == tab ? Theme.grassDeep : Theme.textDisabled)
                                .scaleEffect(selection == tab ? 1.14 : 1)
                            if tab == .rotation && badge > 0 {
                                Text("\(badge)")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundColor(.white)
                                    .padding(4)
                                    .background(Circle().fill(Theme.overgraze))
                                    .offset(x: 13, y: -10)
                            }
                        }
                        Text(tab.title)
                            .font(.system(size: 10, weight: selection == tab ? .bold : .medium, design: .rounded))
                            .foregroundColor(selection == tab ? Theme.grassDeep : Theme.textDisabled)
                    }
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding(.top, 10)
        .padding(.bottom, 6)
        .padding(.horizontal, 6)
        .background(
            BlurView(style: .systemThinMaterial)
                .overlay(Theme.surface.opacity(0.65))
                .overlay(Rectangle().fill(Theme.stroke).frame(height: 1), alignment: .top)
                .edgesIgnoringSafeArea(.bottom)
        )
    }
}
