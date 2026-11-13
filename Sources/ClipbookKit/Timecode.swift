import Foundation

public enum Timecode {
    public static func format(_ seconds: Double) -> String {
        guard seconds.isFinite, seconds >= 0 else { return "00:00" }
        let total = Int(seconds.rounded(.down))
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let remainder = total % 60
        if hours > 0 { return String(format: "%02d:%02d:%02d", hours, minutes, remainder) }
        return String(format: "%02d:%02d", minutes, remainder)
    }

    public static func parse(_ input: String) -> Double? {
        let parts = input.trimmingCharacters(in: .whitespacesAndNewlines).split(separator: ":", omittingEmptySubsequences: false)
        guard (2...3).contains(parts.count), parts.allSatisfy({ !$0.isEmpty && $0.allSatisfy(\.isNumber) }),
              parts.allSatisfy({ Int($0) != nil }) else { return nil }
        let values = parts.compactMap { Int($0) }
        guard values.dropFirst().allSatisfy({ $0 < 60 }) else { return nil }
        return Double(values.reduce(0) { $0 * 60 + $1 })
    }

    public static func stepped(_ input: String, by seconds: Int, maximum: Double? = nil) -> String {
        guard let current = parse(input) else { return input }
        var next = max(0, current + Double(seconds))
        if let maximum, maximum.isFinite {
            next = min(next, max(0, maximum.rounded(.down)))
        }
        return format(next)
    }
}
