import SwiftUI

struct OnboardingFlowView: View {
    @EnvironmentObject private var viewModel: OnboardingViewModel
    @State private var step = 0

    var body: some View {
        Group {
            switch step {
            case 0:
                OnboardingWelcomeView { step = 1 }
            case 1:
                OnboardingEnableKeyboardView { step = 2 }
            default:
                OnboardingFullAccessExplainerView { viewModel.hasCompletedOnboarding = true }
            }
        }
        .animation(.default, value: step)
    }
}
