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
    // Lives in the extension's own container, so it works without Full Access.
    private let starterLexicon = StarterLexicon(
        directory: FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
    )
    /// The in-progress token as of the last suggestion refresh, so a token
    /// disappearing behind a fresh separator can be registered as a
    /// completed word.
    private var lastToken: String?

    /// Predictions and learning follow the device language, like stock
    /// QuickType — not the keyboard layout's locale.
    private var systemLanguage: String {
        Locale.preferredLanguages.first ?? "en"
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        services.styleService = OverlayStyleService(keyboardContext: state.keyboardContext)
        services.layoutService = OverlayEmojiLayoutService(base: services.layoutService)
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
                emojiKeyboard: { params in
                    OverlayEmojiKeyboardView(
                        style: params.style,
                        actionHandler: controller.services.actionHandler,
                        height: controller.services.layoutService
                            .keyboardLayout(for: controller.state.keyboardContext)
                            .totalHeight
                    )
                },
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
        // Replace the in-progress token if there is one; starter predictions
        // (no token) just insert.
        let context = textDocumentProxy.documentContextBeforeInput ?? ""
        var leadingContext = context
        if let token = Tokenizer.currentToken(fromContextBeforeCursor: context) {
            for _ in token.unicodeScalars {
                textDocumentProxy.deleteBackward()
            }
            leadingContext = String(context.dropLast(token.count))
        }
        textDocumentProxy.insertText(suggestion.word + " ")
        registerAccepted(word: suggestion.word, leadingContext: leadingContext)
        updateSuggestions()
    }

    /// An accepted or completed word updates the dictionary, like stock:
    /// unknown words join the system spell-check dictionary, and words at
    /// sentence starts feed the starter predictions.
    private func registerAccepted(word: String, leadingContext: String) {
        systemProvider.learn(word: word, language: state.keyboardContext.locale.identifier)
        if StarterLexicon.isSentenceStart(afterContext: leadingContext) {
            starterLexicon.recordSentenceStart(
                word: word,
                language: SystemSuggestionProvider.languageCode(from: systemLanguage)
            )
        }
    }

    /// Detects a token that just got sealed by a separator (space, period, …)
    /// and registers it as a completed word.
    private func registerCompletedWordIfNeeded(context: String?, token: String?) {
        guard token == nil, let completed = lastToken, let context, !context.isEmpty else { return }
        let beforeSeparator = String(context.dropLast())
        guard Tokenizer.currentToken(fromContextBeforeCursor: beforeSeparator) == completed else { return }
        let leadingContext = String(beforeSeparator.dropLast(completed.count))
        registerAccepted(word: completed, leadingContext: leadingContext)
    }

    private func updateSuggestions() {
        let context = textDocumentProxy.documentContextBeforeInput
        let token = context.flatMap { Tokenizer.currentToken(fromContextBeforeCursor: $0) }
        registerCompletedWordIfNeeded(context: context, token: token)
        lastToken = token

        guard let token else {
            // No in-progress word: show stock-like starter predictions
            // instead of a blank strip, as the stock keyboard does. The
            // user's own most-used sentence starters rank ahead of seeds.
            let language = systemLanguage
            model.suggestions = systemProvider.starterPredictions(
                language: language,
                learned: starterLexicon.topStarters(
                    language: SystemSuggestionProvider.languageCode(from: language),
                    limit: 3
                )
            )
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
