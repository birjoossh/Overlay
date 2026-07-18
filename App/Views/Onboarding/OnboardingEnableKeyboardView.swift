import SwiftUI

struct OnboardingEnableKeyboardView: View {
    @EnvironmentObject private var viewModel: OnboardingViewModel
    let onContinue: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Enable the Overlay Keyboard")
                .font(.title.bold())

            VStack(alignment: .leading, spacing: 14) {
                step(1, "Open Settings → General → Keyboard → Keyboards → Add New Keyboard.")
                step(2, "Choose Overlay, then tap it again in the list.")
                step(3, "Turn on Allow Full Access. This lets the keyboard read the domain packs you install — nothing else.")
            }

            Button(action: viewModel.openSystemSettings) {
                Label("Open Settings", systemImage: "gear")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)

            HStack(spacing: 8) {
                Image(systemName: viewModel.isKeyboardConfirmedActive ? "checkmark.circle.fill" : "circle.dashed")
                    .foregroundStyle(viewModel.isKeyboardConfirmedActive ? .green : .secondary)
                Text(viewModel.isKeyboardConfirmedActive
                     ? "Overlay keyboard detected"
                     : "Not detected yet — open Notes, switch to Overlay via the globe key, then come back")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button(action: onContinue) {
                Text("Continue")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .padding()
        .onAppear { viewModel.refreshHandshakeStatus() }
    }

    private func step(_ number: Int, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text("\(number)")
                .font(.headline)
                .frame(width: 24, height: 24)
                .background(Circle().fill(Color.accentColor.opacity(0.15)))
            Text(text)
                .font(.subheadline)
        }
    }
}
