import SwiftUI

struct PackCatalogView: View {
    @StateObject private var viewModel = PackCatalogViewModel()

    var body: some View {
        NavigationStack {
            List {
                if viewModel.containerUnavailable {
                    Section {
                        Label(
                            "Shared storage isn't available yet — make sure the App Group entitlement is configured.",
                            systemImage: "exclamationmark.triangle"
                        )
                        .foregroundStyle(.orange)
                    }
                }
                ForEach(viewModel.filteredRows) { row in
                    PackRowView(
                        row: row,
                        onInstall: { viewModel.install(row.manifest) },
                        onDelete: { viewModel.delete(row.manifest) }
                    )
                }
            }
            .searchable(text: $viewModel.searchText, prompt: "Search domain packs")
            .navigationTitle("Domain Packs")
            .onAppear { viewModel.reload() }
        }
    }
}
