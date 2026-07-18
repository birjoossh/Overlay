import Foundation

public struct DomainPackManifest: Codable, Identifiable, Equatable, Sendable {
    public let id: String
    public let displayName: String
    public let description: String
    public let category: String
    public let domainTag: String
    public let version: String
    public let wordCount: Int
    public let iconSystemName: String

    public init(
        id: String,
        displayName: String,
        description: String,
        category: String,
        domainTag: String,
        version: String,
        wordCount: Int,
        iconSystemName: String
    ) {
        self.id = id
        self.displayName = displayName
        self.description = description
        self.category = category
        self.domainTag = domainTag
        self.version = version
        self.wordCount = wordCount
        self.iconSystemName = iconSystemName
    }
}
