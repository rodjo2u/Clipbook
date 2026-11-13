import Foundation

public enum TitleSearch {
    /// Matches one continuous phrase in any supplied title, using Finder-like
    /// case and diacritic insensitive comparison.
    public static func matches(_ phrase: String, titles: [String]) -> Bool {
        let query = phrase.trimmingCharacters(in: .whitespacesAndNewlines)
        return query.isEmpty || titles.contains { $0.localizedStandardContains(query) }
    }
}
