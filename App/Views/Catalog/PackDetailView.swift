import SwiftUI
import OverlayCore

struct PackDetailView: View {
    let row: PackCatalogViewModel.Row
    let onInstall: () -> Void
    let onDelete: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 12) {
                    Image(systemName: row.manifest.iconSystemName)
                        .font(.system(size: 40))
                        .foregroundStyle(.tint)
                    VStack(alignment: .leading) {
                        Text(row.manifest.displayName).font(.title2.bold())
                        Text(row.manifest.category.capitalized)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Text(row.manifest.description)
                    .font(.body)

                HStack {
                    Label("\(row.manifest.wordCount) words", systemImage: "textformat.abc")
                    Spacer()
                    Label(row.manifest.domainTag, systemImage: "tag")
                }
                .font(.footnote)
                .foregroundStyle(.secondary)

                Button(row.isInstalled ? "Delete Pack" : "Install Pack") {
                    row.isInstalled ? onDelete() : onInstall()
                }
                .buttonStyle(.borderedProminent)
                .tint(row.isInstalled ? .red : .accentColor)
                .controlSize(.large)
                .frame(maxWidth: .infinity)
            }
            .padding()
        }
        .navigationTitle(row.manifest.displayName)
        .navigationBarTitleDisplayMode(.inline)
    }
}
