//
//  ContentView.swift
//  RangePlan
//
//  Root state machine: Splash → Onboarding (first launch only) → Main.
//

import SwiftUI

enum AppPhase {
    case splash
    case onboarding
    case main
}

struct RootView: View {
    @EnvironmentObject var store: AppStore
    @AppStorage(DefaultsKey.hasCompletedOnboarding) private var hasCompletedOnboarding = false
    @State private var phase: AppPhase = .splash

    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()

            switch phase {
            case .splash:
                SplashView {
                    withAnimation(.easeInOut(duration: 0.5)) {
                        phase = hasCompletedOnboarding ? .main : .onboarding
                    }
                }
                .transition(.opacity)

            case .onboarding:
                OnboardingView {
                    hasCompletedOnboarding = true
                    withAnimation(.easeInOut(duration: 0.5)) { phase = .main }
                }
                .transition(.opacity)

            case .main:
                RootTabView()
                    .transition(.opacity)
            }
        }
    }
}
