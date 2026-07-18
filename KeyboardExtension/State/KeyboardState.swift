import Foundation
import OverlayCore

/// Observable state for the suggestion strip; key rendering, shift state, and
/// layout paging are all handled by KeyboardKit now.
final class OverlaySuggestionsModel: ObservableObject {
    @Published var suggestions: [TaggedSuggestion] = []
    @Published var hasFullAccess = false
}
