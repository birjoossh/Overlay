import KeyboardKit

/// Stock iOS draws lowercase letter keys in the same regular weight as
/// uppercase ones, but KeyboardKit's standard style thins lowercase input
/// characters to `.light` — so the moment shift toggles, the whole keyboard's
/// lettering visibly changes. Keep the standard style except for that rule.
final class OverlayStyleService: KeyboardStyle.StandardStyleService {

    override func buttonFontWeight(
        for action: KeyboardAction
    ) -> KeyboardFont.FontWeight? {
        // Returning nil would keep the standard font, which already has the
        // light weight baked in — the regular weight must be explicit.
        if case .character(let char) = action, char.isLowercasedWithUppercaseVariant {
            return .regular
        }
        return super.buttonFontWeight(for: action)
    }
}
