import SwiftUI

struct RootTabView: View {
    @StateObject private var onboardingViewModel = OnboardingViewModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        TabView {
            PackCatalogView()
                .tabItem { Label("Packs", systemImage: "text.book.closed") }

            SettingsStatusView()
                .environmentObject(onboardingViewModel)
                .tabItem { Label("Settings", systemImage: "gearshape") }
        }
        .fullScreenCover(isPresented: .init(
            get: { !onboardingViewModel.hasCompletedOnboarding },
            set: { onboardingViewModel.hasCompletedOnboarding = !$0 }
        )) {
            OnboardingFlowView()
                .environmentObject(onboardingViewModel)
        }
        .onChange(of: scenePhase) { newPhase in
            if newPhase == .active {
                onboardingViewModel.refreshHandshakeStatus()
            }
        }
    }
}
