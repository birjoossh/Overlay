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
                        // name on the space bar on every keyboard switch.
                        OverlaySpaceContent(
                            model: self?.model ?? OverlaySuggestionsModel(),
                            standardContent: params.view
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
        model.spaceNameDeadline = Date().addingTimeInterval(3.0)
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
        guard let context = textDocumentProxy.documentContextBeforeInput,
              let token = Tokenizer.currentToken(fromContextBeforeCursor: context) else { return }
        for _ in token.unicodeScalars {
            textDocumentProxy.deleteBackward()
        }
        textDocumentProxy.insertText(suggestion.word + " ")
        updateSuggestions()
    }

    private func updateSuggestions() {
        guard let context = textDocumentProxy.documentContextBeforeInput,
              let token = Tokenizer.currentToken(fromContextBeforeCursor: context) else {
            model.suggestions = []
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

/// Space key content: shows the keyboard's name for a moment after every
/// keyboard switch (per the model's deadline), then fades to the standard
/// space content — matching stock keyboard behavior.
private struct OverlaySpaceContent<StandardContent: View>: View {
    @ObservedObject var model: OverlaySuggestionsModel
    let standardContent: StandardContent
    @State private var showName = false

    var body: some View {
        ZStack {
            Keyboard.ButtonTitle(text: "Overlay", action: .space)
                .opacity(showName ? 1 : 0)
            standardContent
                .opacity(showName ? 0 : 1)
        }
        .onAppear(perform: syncWithDeadline)
        .onChange(of: model.spaceNameDeadline) { _ in syncWithDeadline() }
    }

    private func syncWithDeadline() {
        let remaining = model.spaceNameDeadline.timeIntervalSinceNow
        guard remaining > 0 else {
            showName = false
            return
        }
        showName = true
        DispatchQueue.main.asyncAfter(deadline: .now() + remaining) {
            withAnimation { showName = false }
        }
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
