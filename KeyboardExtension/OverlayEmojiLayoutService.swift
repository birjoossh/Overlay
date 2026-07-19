import KeyboardKit

/// KeyboardKit only puts an emoji key in the bottom row when no input-switch
/// (globe) key is needed, but stock keyboards show both once other keyboards
/// are installed — which is exactly how this keyboard is used. This decorator
/// re-adds the emoji key next to the globe, sized like it.
final class OverlayEmojiLayoutService: KeyboardLayoutService {

    private let base: KeyboardLayoutService

    init(base: KeyboardLayoutService) {
        self.base = base
    }

    func keyboardLayout(for context: KeyboardContext) -> KeyboardLayout {
        var layout = base.keyboardLayout(for: context)
        let emojiAction = KeyboardAction.keyboardType(.emojis)
        guard let bottomIndex = layout.itemRows.indices.last else { return layout }
        let bottomRow = layout.itemRows[bottomIndex]
        guard !bottomRow.contains(where: { $0.action == emojiAction }),
              let globe = bottomRow.first(where: { $0.action == .nextKeyboard })
        else { return layout }
        var emojiItem = globe
        emojiItem.action = emojiAction
        layout.itemRows.insert(emojiItem, after: .nextKeyboard, inRow: bottomIndex)
        return layout
    }
}
