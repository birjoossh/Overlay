import Foundation

/// O(1) exact-match fast path: token equals a canonical entry (already correct,
/// no suggestion needed) or a known variant/misspelling (instant correction).
public struct ExactVariantIndex {
    private let canonicalSet: Set<String>
    private let variantToCanonical: [String: String]

    public init(entries: [CanonicalEntry]) {
        canonicalSet = Set(entries.map { $0.canonical.lowercased() })
        var map: [String: String] = [:]
        for entry in entries {
            for variant in entry.variants {
                map[variant.lowercased()] = entry.canonical
            }
        }
        variantToCanonical = map
    }

    public func isCanonical(_ token: String) -> Bool {
        canonicalSet.contains(token.lowercased())
    }

    public func canonicalForVariant(_ token: String) -> String? {
        variantToCanonical[token.lowercased()]
    }
}
