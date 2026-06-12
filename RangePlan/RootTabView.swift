//
//  RootTabView.swift
//  RangePlan
//
//  Main shell: five tabs behind a custom themed tab bar.
//

import SwiftUI

struct RootTabView: View {
    @EnvironmentObject var store: AppStore
    @State private var tab: AppTab = .rotation

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch tab {
                case .rotation: stack { RotationView() }
                case .paddocks: stack { PaddockListView() }
                case .grazing:  stack { GrazingHubView() }
                case .insights: stack { InsightsHubView() }
                case .more:     stack { MoreView() }
                }
            }
            CustomTabBar(selection: $tab, badge: store.overgrazeCount)
        }
    }

    private func stack<C: View>(@ViewBuilder _ content: () -> C) -> some View {
        NavigationView { content() }
            .navigationViewStyle(StackNavigationViewStyle())
    }
}
