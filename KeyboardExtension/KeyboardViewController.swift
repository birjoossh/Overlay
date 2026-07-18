import UIKit
import SwiftUI
import KeyboardKit
import OverlayCore

/// KeyboardKit renders the system-parity keyboard (locale layouts, per-device
/// metrics, callouts, shift behavior); OverlayCore stays the suggestion engine
/// and our tagged suggestion strip is injected as the toolbar.
final class KeyboardViewController: KeyboardInputViewController {
    private let model = OverlaySuggestionsModel()
    private let sessionStore = KeyboardSessionStore()
    private let suggestionEngine = SuggestionEngine()
    private let systemProvider = SystemSuggestionProvider()

    override func viewDidLoad() {
        super.viewDidLoad()
        writeHandshake()
    }

    override func viewWillSetupKeyboardView() {
        super.viewWillSetupKeyboardView()
        setupKeyboardView { [weak self] controller in
            KeyboardView(
                state: controller.state,
                services: controller.services,
                buttonContent: { params in
                    if params.item.action == .space {
                        // Like stock keyboards, briefly show this keyboard's
                        // name on the space bar when the keyboard comes up.
                        Keyboard.SpaceContent(
                            localeText: "Overlay",
                            spaceView: params.view
                        )
                    } else {
                        params.view
                    }
                },
                buttonView: { $0.view },
                collapsedView: { $0.view },
                emojiKeyboard: { $0.view },
                toolbar: { _ in
                    OverlayToolbar(model: self?.model ?? OverlaySuggestionsModel()) { suggestion in
                        self?.applySuggestion(suggestion)
                    }
                }
            )
        }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        model.hasFullAccess = hasFullAccess
        if hasFullAccess {
            sessionStore.refreshActivePacks()
        }
        updateSuggestions()
    }

    override func textDidChange(_ textInput: UITextInput?) {
        super.textDidChange(textInput)
        updateSuggestions()
    }

    /// KeyboardKit calls this after every keyboard action — textDidChange does
    /// NOT fire for text the keyboard itself inserts, so this is the reliable
    /// per-keystroke refresh point.
    override func performAutocomplete() {
        super.performAutocomplete()
        updateSuggestions()
        // The proxy's documentContext can lag the insertion by a beat.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak self] in
            self?.updateSuggestions()
        }
    }

    private func applySuggestion(_ suggestion: TaggedSuggestion) {
        // Replace the in-progress token if there is one; starter predictions
        // (no token) just insert.
        if let context = textDocumentProxy.documentContextBeforeInput,
           let token = Tokenizer.currentToken(fromContextBeforeCursor: context) {
            for _ in token.unicodeScalars {
                textDocumentProxy.deleteBackward()
            }
        }
        textDocumentProxy.insertText(suggestion.word + " ")
        updateSuggestions()
    }

    private func updateSuggestions() {
        guard let context = textDocumentProxy.documentContextBeforeInput,
              let token = Tokenizer.currentToken(fromContextBeforeCursor: context) else {
            // No in-progress word: show stock-like starter predictions
            // instead of a blank strip, as the stock keyboard does.
            model.suggestions = systemProvider
                .starterPredictions(language: state.keyboardContext.locale.identifier)
            return
        }

        // Packs first (they're the differentiator; need Full Access for the
        // shared container), then the system dictionary fills the blanks —
        // enhancing stock behavior, never replacing it. UITextChecker runs
        // in-process, so system suggestions work even without Full Access.
        let packResults = model.hasFullAccess
            ? suggestionEngine.suggestions(for: token, activePacks: sessionStore.activeIndices)
            : []
        let packWords = Set(packResults.map { $0.word.lowercased() })
        let systemResults = systemProvider
            .suggestions(for: token, language: state.keyboardContext.locale.identifier)
            .filter { !packWords.contains($0.word.lowercased()) }
        model.suggestions = packResults + systemResults
    }

    private func writeHandshake() {
        guard let root = AppGroupConstants.domainPacksRoot() else { return }
        HandshakeFile(domainPacksRoot: root).write()
    }
}

/// Bridges the suggestion strip into KeyboardKit's toolbar slot.
private struct OverlayToolbar: View {
    @ObservedObject var model: OverlaySuggestionsModel
    let onTap: (TaggedSuggestion) -> Void

    var body: some View {
        SuggestionStripView(
            suggestions: model.suggestions,
            hasFullAccess: model.hasFullAccess,
            onTap: onTap
        )
    }
}
