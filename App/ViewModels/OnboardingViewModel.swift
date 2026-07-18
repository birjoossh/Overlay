import Foundation
import OverlayCore
import SwiftUI

@MainActor
final class OnboardingViewModel: ObservableObject {
    @Published private(set) var isKeyboardConfirmedActive = false
    @Published var hasCompletedOnboarding: Bool {
        didSet { UserDefaults.standard.set(hasCompletedOnboarding, forKey: Self.completedKey) }
    }

    private static let completedKey = "onboarding.hasCompleted"

    init() {
        hasCompletedOnboarding = UserDefaults.standard.bool(forKey: Self.completedKey)
        refreshHandshakeStatus()
    }

    /// Called when the app returns to foreground (e.g. after the user visits
    /// Settings to enable the keyboard/Full Access), since there's no public
    /// API to query keyboard-enabled state directly.
    func refreshHandshakeStatus() {
        guard let root = AppGroupConstants.domainPacksRoot() else {
            isKeyboardConfirmedActive = false
            return
        }
        isKeyboardConfirmedActive = HandshakeFile(domainPacksRoot: root).isRecentlyActive()
    }

    func openSystemSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }

    func restartOnboarding() {
        hasCompletedOnboarding = false
    }
}
