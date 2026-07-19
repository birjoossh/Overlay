import SwiftUI
import KeyboardKit

/// The open-source KeyboardKit only ships an empty placeholder for the emoji
/// keyboard (the real one is Pro-only), and `KeyboardView` strips the emoji
/// key from the layout when that placeholder is all it has. This is our own
/// stock-like emoji board: a horizontally scrolling grid grouped by category,
/// with ABC, a category picker, and backspace underneath. Supplying it as the
/// `emojiKeyboard` view is also what makes the emoji key appear at all.
struct OverlayEmojiKeyboardView: View {
    let style: Emoji.KeyboardStyle
    let actionHandler: KeyboardActionHandler
    /// The height of the (hidden) key area this view replaces, so the strip
    /// above the keyboard stays visible exactly as it does mid-typing.
    let height: CGFloat

    @State private var selectedCategory = EmojiCategory.standardCategories[0]

    private let categories = EmojiCategory.standardCategories
    private let menuBarHeight: CGFloat = 34
    private let titleHeight: CGFloat = 18
    private let rowCount = 5
    private let itemSpacing: CGFloat = 5

    var body: some View {
        VStack(spacing: 0) {
            grid
            menuBar
                .frame(height: menuBarHeight)
        }
        .padding(.horizontal, style.horizontalPadding)
        .padding(.vertical, style.verticalPadding)
        .frame(height: height)
        .accessibilityIdentifier("EmojiKeyboard")
    }

    // MARK: - Emoji grid

    private var gridHeight: CGFloat {
        height - menuBarHeight - titleHeight - 2 * style.verticalPadding
    }

    private var itemSize: CGFloat {
        (gridHeight - CGFloat(rowCount - 1) * itemSpacing) / CGFloat(rowCount)
    }

    private var grid: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(alignment: .top, spacing: style.sectionSpacing) {
                    ForEach(categories) { category in
                        section(for: category).id(category.id)
                    }
                }
            }
            .onChange(of: selectedCategory) { category in
                proxy.scrollTo(category.id, anchor: .leading)
            }
        }
    }

    private func section(for category: EmojiCategory) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(category.localizedName)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.secondary)
                .frame(height: titleHeight, alignment: .bottomLeading)
            LazyHGrid(
                rows: Array(
                    repeating: GridItem(.fixed(itemSize), spacing: itemSpacing),
                    count: rowCount
                ),
                spacing: itemSpacing
            ) {
                ForEach(category.emojis) { emoji in
                    Button {
                        actionHandler.handle(.release, on: .emoji(emoji))
                    } label: {
                        Text(emoji.char)
                            .font(.system(size: itemSize * 0.82))
                            .frame(width: itemSize, height: itemSize)
                    }
                }
            }
        }
    }

    // MARK: - Bottom menu

    private var menuBar: some View {
        HStack(spacing: 0) {
            Button("ABC") {
                actionHandler.handle(.release, on: .keyboardType(.alphabetic))
            }
            .buttonStyle(.plain)
            .font(style.menuAbcFont)
            .foregroundStyle(.primary)
            .fixedSize()
            .padding(.horizontal, 8)

            ForEach(categories) { category in
                Button {
                    selectedCategory = category
                } label: {
                    category.symbolIcon
                        .font(style.menuIconFont)
                        .foregroundStyle(category == selectedCategory ? .primary : .secondary)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(
                            category == selectedCategory
                                ? Circle().fill(style.menuSelectionColor)
                                : nil
                        )
                }
                .buttonStyle(.plain)
                .accessibilityLabel(category.localizedName)
            }

            Button {
                actionHandler.handle(.release, on: .backspace)
            } label: {
                Image(systemName: "delete.left")
                    .font(style.menuIconFont)
                    .foregroundStyle(.primary)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Backspace")
            .padding(.horizontal, 8)
        }
    }
}
