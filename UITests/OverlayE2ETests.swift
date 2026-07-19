import XCTest

/// End-to-end verification of the full product flow, per the manual test plan:
/// grant Full Access in Settings, complete onboarding, install the Hinglish
/// pack, type "kse" on the Overlay keyboard, and confirm the tagged "kaise"
/// suggestion appears and replaces the token on tap.
///
/// Precondition (set up outside the test): com.bg.overlay.app.keyboard has been
/// added to the simulator's AppleKeyboards global default, so the keyboard is
/// already "enabled" and only Full Access needs granting via Settings UI.
final class OverlayE2ETests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testEndToEndKeyboardSuggestion() throws {
        // Launch first: the app under test is only installed on the simulator
        // when launched, and the Settings flow below needs it present.
        let app = XCUIApplication()
        app.launch()

        completeOnboardingIfNeeded(app)
        installHinglishPackIfNeeded(app)

        grantFullAccessInSettings()

        app.activate()
        let searchField = app.searchFields.firstMatch
        XCTAssertTrue(searchField.waitForExistence(timeout: 10), "Search field not found")
        searchField.tap()

        // While the name window is open, the space key's accessibility label
        // is the keyboard name itself. Only assert when Overlay came up
        // directly (it's the sim's last-used keyboard); if the system
        // keyboard shows first the window would elapse during switching.
        if overlayKeyboardVisible(app) {
            // KeyboardKit pins the space *button's* label to "space"; the name
            // shows as a StaticText inside it during the window.
            let spaceName = app.staticTexts["Overlay"]
            XCTAssertTrue(spaceName.waitForExistence(timeout: 2.5),
                          "Space key did not show the keyboard name after switch")
            let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            shot.name = "space-shows-keyboard-name"
            shot.lifetime = .keepAlways
            add(shot)
        }

        dismissKeyboardTutorialIfPresent(app)

        try switchToOverlayKeyboard(app)

        // With no word in progress the strip must show starter predictions,
        // not sit blank. Seeds show cold, learned starters take over across
        // runs (this test itself teaches "Kaise"); "I" is skipped since it
        // collides with the shifted letter key.
        let starterChip = app.buttons.matching(
            NSPredicate(format: "label IN %@", ["The", "I'm", "Kaise"])
        ).firstMatch
        XCTAssertTrue(
            starterChip.waitForExistence(timeout: 5),
            "Starter prediction chip did not appear on empty context:\n\(app.debugDescription)"
        )

        tapKey(app, "k")
        tapKey(app, "s")
        tapKey(app, "e")

        // Chip accessibility label combines the word and pack name texts.
        let chip = app.buttons.matching(
            NSPredicate(format: "label CONTAINS[c] 'kaise'")
        ).firstMatch
        XCTAssertTrue(
            chip.waitForExistence(timeout: 8),
            "Suggestion chip for 'kaise' did not appear. Hierarchy:\n\(app.debugDescription)"
        )
        XCTAssertTrue(
            chip.label.localizedCaseInsensitiveContains("Hinglish"),
            "Chip should be tagged with source pack, was: \(chip.label)"
        )

        // Keep a screenshot of the keyboard showing the tagged suggestion.
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = "keyboard-with-suggestion"
        shot.lifetime = .keepAlways
        add(shot)

        if chip.isHittable {
            chip.tap()
        } else {
            chip.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        }

        let fieldValue = (searchField.value as? String) ?? ""
        XCTAssertTrue(
            fieldValue.localizedCaseInsensitiveContains("kaise"),
            "Expected search field to contain 'kaise' after tapping chip, was: '\(fieldValue)'"
        )
    }

    /// The emoji key must be present next to the globe key, open our emoji
    /// board, insert an emoji, and return to the letter keys via ABC.
    func testEmojiKeyboard() throws {
        let app = XCUIApplication()
        app.launch()

        completeOnboardingIfNeeded(app)

        let searchField = app.searchFields.firstMatch
        XCTAssertTrue(searchField.waitForExistence(timeout: 10), "Search field not found")
        searchField.tap()
        dismissKeyboardTutorialIfPresent(app)

        try switchToOverlayKeyboard(app)

        let emojiKey = app.buttons["Keyboard Type - emojis"]
        XCTAssertTrue(
            emojiKey.waitForExistence(timeout: 5),
            "Emoji key missing from bottom row. Hierarchy:\n\(app.debugDescription)"
        )
        emojiKey.tap()

        let smiley = app.buttons["😀"]
        XCTAssertTrue(
            smiley.waitForExistence(timeout: 5),
            "Emoji grid did not appear after tapping the emoji key:\n\(app.debugDescription)"
        )

        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = "emoji-keyboard"
        shot.lifetime = .keepAlways
        add(shot)

        smiley.tap()
        let fieldValue = (searchField.value as? String) ?? ""
        XCTAssertTrue(
            fieldValue.contains("😀"),
            "Expected search field to contain the tapped emoji, was: '\(fieldValue)'"
        )

        app.buttons["ABC"].tap()
        XCTAssertTrue(
            app.buttons["q"].waitForExistence(timeout: 5) || app.buttons["Q"].exists,
            "Letter keys did not return after tapping ABC:\n\(app.debugDescription)"
        )
    }

    // MARK: - Settings: Allow Full Access

    private func grantFullAccessInSettings() {
        let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        settings.launch()

        // Root -> Apps -> Overlay -> Keyboards -> Allow Full Access
        tapWhenFound(settings, element: settings.staticTexts["Apps"], scrollIn: settings)

        // Scrolling the long Apps list to "Overlay" is flaky (swipes overshoot
        // the O section); the page's search field is deterministic.
        let searchApps = settings.searchFields["Search Apps"]
        if searchApps.waitForExistence(timeout: 5) {
            searchApps.tap()
            dismissKeyboardTutorialIfPresent(settings)
            searchApps.typeText("Overlay")
            let appRow = settings.buttons["com.bg.overlay.app"]
            XCTAssertTrue(appRow.waitForExistence(timeout: 8),
                          "Overlay app not in search results:\n\(settings.debugDescription)")
            appRow.tap()
        } else {
            tapWhenFound(settings, element: settings.staticTexts["Overlay"], scrollIn: settings)
        }

        tapWhenFound(settings, element: settings.staticTexts["Keyboards"], scrollIn: settings)

        let fullAccess = settings.switches["Allow Full Access"]
        XCTAssertTrue(fullAccess.waitForExistence(timeout: 10),
                      "Allow Full Access switch not found:\n\(settings.debugDescription)")

        if switchIsOn(fullAccess) {
            settings.terminate()
            return
        }

        // The keyboard's own toggle must be on before Full Access can be granted.
        for toggleName in ["Overlay Keyboard", "Overlay"] {
            let keyboardToggle = settings.switches[toggleName]
            if keyboardToggle.exists && !switchIsOn(keyboardToggle) {
                keyboardToggle.tap()
                sleep(1)
            }
        }

        // The row is exposed as an outer Switch spanning the whole cell with the
        // physical toggle as an inner Switch descendant; tapping the outer
        // element's center hits the label, not the toggle.
        let innerToggle = fullAccess.switches.firstMatch
        (innerToggle.exists ? innerToggle : fullAccess).tap()

        // The confirmation alert may be presented by Settings or by SpringBoard.
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let deadline = Date().addingTimeInterval(8)
        while Date() < deadline {
            let candidates = [
                settings.alerts.buttons["Allow"],
                springboard.alerts.buttons["Allow"],
                settings.buttons["Allow"],
            ]
            if let hit = candidates.first(where: { $0.exists && $0.isHittable }) {
                hit.tap()
                break
            }
            usleep(500_000)
        }

        // Give the toggle a moment to settle, then verify.
        let settled = Date().addingTimeInterval(5)
        while Date() < settled && !switchIsOn(fullAccess) {
            usleep(500_000)
        }
        XCTAssertTrue(
            switchIsOn(fullAccess),
            "Full Access toggle did not turn on. Value: \(String(describing: fullAccess.value)). Page:\n\(settings.debugDescription)"
        )
        settings.terminate()
    }

    /// The system shows a one-time swipe-typing education sheet the first time
    /// a keyboard comes up; it covers the screen until dismissed.
    private func dismissKeyboardTutorialIfPresent(_ app: XCUIApplication) {
        let cont = app.buttons["Continue"]
        if cont.waitForExistence(timeout: 2) && cont.isHittable {
            cont.tap()
        }
    }

    private func switchIsOn(_ element: XCUIElement) -> Bool {
        let value = (element.value as? String)?.lowercased() ?? ""
        return value == "1" || value == "on" || value == "true"
    }

    // MARK: - Overlay app flows

    private func completeOnboardingIfNeeded(_ app: XCUIApplication) {
        let getStarted = app.buttons["Get Started"]
        guard getStarted.waitForExistence(timeout: 5) else { return }
        getStarted.tap()
        let cont = app.buttons["Continue"]
        if cont.waitForExistence(timeout: 5) { cont.tap() }
        let done = app.buttons["Done"]
        if done.waitForExistence(timeout: 5) { done.tap() }
    }

    private func installHinglishPackIfNeeded(_ app: XCUIApplication) {
        let packsTab = app.tabBars.buttons["Packs"]
        if packsTab.waitForExistence(timeout: 5) { packsTab.tap() }

        XCTAssertTrue(app.staticTexts["Hinglish Core"].waitForExistence(timeout: 10),
                      "Hinglish Core pack not listed:\n\(app.debugDescription)")

        // Rows sort alphabetically, so the first Install button belongs to
        // Hinglish Core. If it's absent the pack is already installed.
        let install = app.buttons["Install"].firstMatch
        if install.exists {
            install.tap()
            let delete = app.buttons["Delete"].firstMatch
            XCTAssertTrue(delete.waitForExistence(timeout: 5),
                          "Install did not flip to Delete, so install likely failed")
        }
    }

    // MARK: - Keyboard switching

    /// Overlay's keys are SwiftUI Buttons (KeyboardKit renders "q" or "Q"
    /// depending on shift/autocap); the system QWERTY exposes keys as
    /// XCUIElementType.key, not buttons — so a letter *button* means ours.
    private func overlayKeyboardVisible(_ app: XCUIApplication) -> Bool {
        app.buttons["q"].exists || app.buttons["Q"].exists
    }

    /// Taps a letter on the Overlay keyboard whichever case it displays.
    private func tapKey(_ app: XCUIApplication, _ letter: String) {
        let lower = app.buttons[letter.lowercased()]
        let upper = app.buttons[letter.uppercased()]
        if lower.exists && lower.isHittable {
            lower.tap()
        } else {
            upper.tap()
        }
    }

    private func switchToOverlayKeyboard(_ app: XCUIApplication) throws {
        for _ in 0..<4 {
            if overlayKeyboardVisible(app) { return }
            _ = app.buttons["q"].waitForExistence(timeout: 3)
            if overlayKeyboardVisible(app) { return }
            let nextKeyboard = app.buttons["Next keyboard"]
            if nextKeyboard.exists {
                nextKeyboard.tap()
            } else if app.keyboards.buttons["Next keyboard"].exists {
                app.keyboards.buttons["Next keyboard"].tap()
            } else {
                break
            }
        }
        if !overlayKeyboardVisible(app) {
            XCTFail("Could not switch to Overlay keyboard:\n\(app.debugDescription)")
        }
    }

    // MARK: - Utilities

    private func tapWhenFound(_ app: XCUIApplication, element: XCUIElement, scrollIn container: XCUIApplication) {
        for _ in 0..<8 {
            if element.exists && element.isHittable {
                element.tap()
                return
            }
            container.swipeUp()
        }
        XCTFail("Element not found after scrolling: \(element)\n\(app.debugDescription)")
    }
}
