import Foundation

public struct CanonicalEntry: Codable, Equatable, Sendable {
    public let canonical: String
    public let variants: [String]
    public let frequency: Int

    public init(canonical: String, variants: [String], frequency: Int) {
        self.canonical = canonical
        self.variants = variants
        self.frequency = frequency
    }
}

public struct DomainPackWordList: Codable, Equatable, Sendable {
    public let entries: [CanonicalEntry]

    public init(entries: [CanonicalEntry]) {
        self.entries = entries
    }
}
