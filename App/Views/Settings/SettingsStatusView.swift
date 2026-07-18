import SwiftUI

struct SettingsStatusView: View {
    @EnvironmentObject private var viewModel: OnboardingViewModel

    var body: some View {
        NavigationStack {
            List {
                Section("Keyboard Status") {
                    HStack {
                        Image(systemName: viewModel.isKeyboardConfirmedActive ? "checkmark.circle.fill" : "circle.dashed")
                            .foregroundStyle(viewModel.isKeyboardConfirmedActive ? .green : .secondary)
                        Text(viewModel.isKeyboardConfirmedActive ? "Overlay keyboard active" : "Not detected")
                    }
                    Button("Open Settings", action: viewModel.openSystemSettings)
                    Button("Refresh Status", action: viewModel.refreshHandshakeStatus)
                }

                Section("Help") {
                    Button("Re-run Setup Guide") {
                        viewModel.restartOnboarding()
                    }
                }

                Section("Privacy") {
                    Text("Overlay works fully offline. Full Access is used only to let the keyboard read domain packs you install from this app's shared, on-device storage.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Settings")
        }
    }
}
