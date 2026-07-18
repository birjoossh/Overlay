import Foundation

public struct TaggedSuggestion: Equatable, Sendable {
    public let word: String
    public let sourcePackIDs: [String]
    public let sourcePackDisplayNames: [String]
    public let editDistance: Int
    public let frequency: Int

    public init(
        word: String,
        sourcePackIDs: [String],
        sourcePackDisplayNames: [String],
        editDistance: Int,
        frequency: Int
    ) {
        self.word = word
        self.sourcePackIDs = sourcePackIDs
        self.sourcePackDisplayNames = sourcePackDisplayNames
        self.editDistance = editDistance
        self.frequency = frequency
    }
}
