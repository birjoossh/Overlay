import Foundation

public enum Tokenizer {
    private static let boundary = CharacterSet.whitespacesAndNewlines
        .union(.punctuationCharacters)

    /// Extracts the current in-progress word from the text immediately before
    /// the cursor (`textDocumentProxy.documentContextBeforeInput` on the caller's side):
    /// the trailing run of characters after the last whitespace/newline/punctuation boundary.
    /// Returns `nil` if there's no in-progress token (e.g. cursor right after a space).
    public static func currentToken(fromContextBeforeCursor context: String) -> String? {
        guard !context.isEmpty else { return nil }
        var token = ""
        for scalar in context.unicodeScalars.reversed() {
            if boundary.contains(scalar) { break }
            token.unicodeScalars.insert(scalar, at: token.unicodeScalars.startIndex)
        }
        return token.isEmpty ? nil : token
    }
}
