import SwiftUI
import OverlayCore

struct SuggestionStripView: View {
    let suggestions: [TaggedSuggestion]
    let hasFullAccess: Bool
    let onTap: (TaggedSuggestion) -> Void

    var body: some View {
        // Always occupy the strip's full height so key rows don't shift when
        // suggestions appear or disappear. System-dictionary suggestions work
        // without Full Access, so the banner only shows when there is nothing
        // else to display.
        Group {
            if !hasFullAccess && suggestions.isEmpty {
                fullAccessBanner
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(Array(suggestions.enumerated()), id: \.offset) { _, suggestion in
                            SuggestionChipView(suggestion: suggestion) { onTap(suggestion) }
                        }
                    }
                    .padding(.horizontal, 8)
                }
            }
        }
        .frame(height: 44)
    }

    private var fullAccessBanner: some View {
        Text("Enable Full Access in Settings to use domain-pack suggestions")
            .font(.footnote)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 8)
    }
}
