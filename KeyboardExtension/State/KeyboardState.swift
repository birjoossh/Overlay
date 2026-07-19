import Foundation
import OverlayCore

/// Observable state for the suggestion strip; key rendering, shift state, and
/// layout paging are all handled by KeyboardKit now.
final class OverlaySuggestionsModel: ObservableObject {
    @Published var suggestions: [TaggedSuggestion] = []
    @Published var hasFullAccess = false
    /// Until this instant the space key shows the keyboard's name ("Overlay"),
    /// like stock keyboards do briefly after every keyboard switch. Refreshed
    /// in viewWillAppear so it re-triggers on each appearance, not once per
    /// extension process.
    @Published var spaceNameDeadline = Date.distantPast
}
