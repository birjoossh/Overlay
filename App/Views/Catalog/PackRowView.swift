import SwiftUI
import OverlayCore

struct PackRowView: View {
    let row: PackCatalogViewModel.Row
    let onInstall: () -> Void
    let onDelete: () -> Void

    var body: some View {
        NavigationLink {
            PackDetailView(row: row, onInstall: onInstall, onDelete: onDelete)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: row.manifest.iconSystemName)
                    .font(.title2)
                    .frame(width: 32)
                    .foregroundStyle(.tint)

                VStack(alignment: .leading, spacing: 2) {
                    Text(row.manifest.displayName)
                        .font(.headline)
                    Text(row.manifest.description)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                    Text("\(row.manifest.wordCount) words · \(row.manifest.category.capitalized)")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }

                Spacer()

                Button(row.isInstalled ? "Delete" : "Install") {
                    row.isInstalled ? onDelete() : onInstall()
                }
                .buttonStyle(.bordered)
                .tint(row.isInstalled ? .red : .accentColor)
                .controlSize(.small)
            }
            .padding(.vertical, 4)
        }
        .buttonStyle(.plain)
    }
}
