import SwiftUI

struct OnboardingFullAccessExplainerView: View {
    let onFinish: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("About Full Access")
                .font(.title.bold())

            Text("iOS only lets a keyboard read files it shares with this app — like your installed domain packs — if you grant \"Full Access.\" Overlay uses it for exactly that, and nothing more.")
                .font(.body)

            VStack(alignment: .leading, spacing: 12) {
                bullet("No network access. Overlay has no networking entitlement — it cannot send anything anywhere.")
                bullet("Nothing leaves your device. All matching happens locally, using only the domain packs you install.")
                bullet("Full Access exists purely so the keyboard extension can read the shared, on-device storage where your installed packs live.")
            }
            .padding()
            .background(RoundedRectangle(cornerRadius: 12).fill(Color.secondary.opacity(0.08)))

            Spacer()

            Button(action: onFinish) {
                Text("Done")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .padding()
    }

    private func bullet(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "lock.shield")
                .foregroundStyle(.tint)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }
}
