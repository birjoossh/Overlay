import SwiftUI
import UIKit
import OverlayCore

struct SuggestionChipView: View {
    let suggestion: TaggedSuggestion
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 1) {
                Text(suggestion.word)
                    .font(.subheadline.weight(.semibold))
                // System-dictionary suggestions have no source pack and render
                // untagged, like stock QuickType.
                if let badgeText {
                    Text(badgeText)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(RoundedRectangle(cornerRadius: 8).fill(Color(uiColor: .systemBackground)))
        }
        .buttonStyle(.plain)
    }

    private var badgeText: String? {
        if suggestion.sourcePackDisplayNames.count > 1 {
            return "+\(suggestion.sourcePackDisplayNames.count) packs"
        }
        return suggestion.sourcePackDisplayNames.first
    }
}
