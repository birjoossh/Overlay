import Foundation

public enum EditDistance {
    /// Damerau-Levenshtein distance (allows adjacent transposition as a single edit),
    /// bounded: returns `nil` early if the true distance would exceed `maxDistance`,
    /// avoiding the full O(n*m) table when a cheap length-difference check already rules it out.
    public static func bounded(_ a: String, _ b: String, maxDistance: Int) -> Int? {
        let aChars = Array(a)
        let bChars = Array(b)

        if abs(aChars.count - bChars.count) > maxDistance { return nil }
        if aChars.isEmpty { return bChars.count <= maxDistance ? bChars.count : nil }
        if bChars.isEmpty { return aChars.count <= maxDistance ? aChars.count : nil }

        let n = aChars.count
        let m = bChars.count
        var previousRow = [Int](repeating: 0, count: m + 1)
        var currentRow = [Int](repeating: 0, count: m + 1)
        var priorRow = [Int](repeating: 0, count: m + 1)

        for j in 0...m { previousRow[j] = j }

        for i in 1...n {
            currentRow[0] = i
            var rowMin = currentRow[0]
            for j in 1...m {
                let cost = aChars[i - 1] == bChars[j - 1] ? 0 : 1
                var value = min(
                    previousRow[j] + 1,
                    currentRow[j - 1] + 1,
                    previousRow[j - 1] + cost
                )
                if i > 1, j > 1,
                   aChars[i - 1] == bChars[j - 2],
                   aChars[i - 2] == bChars[j - 1] {
                    value = min(value, priorRow[j - 2] + 1)
                }
                currentRow[j] = value
                rowMin = min(rowMin, value)
            }
            if rowMin > maxDistance { return nil }
            priorRow = previousRow
            previousRow = currentRow
        }

        let result = previousRow[m]
        return result <= maxDistance ? result : nil
    }

    /// Threshold scales with token length so short tokens don't get noisy corrections.
    public static func maxDistanceThreshold(forTokenLength length: Int) -> Int {
        length <= 4 ? 1 : 2
    }
}
