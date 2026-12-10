import Foundation

/// A release version such as `1.0.4`, compared number by number so that
/// `1.0.10` comes after `1.0.9` as a person expects.
struct AppVersion: Comparable, Equatable, CustomStringConvertible {
    /// The numbers from the left, with trailing zeros removed.
    let numbers: [Int]

    /// Accepts a release tag such as `v1.0.4` or a bundle version such as
    /// `1.0.4`. A leading `v` and surrounding spaces are ignored. Text with no
    /// number in it returns nil, so no version is invented.
    init?(_ string: String) {
        var text = string.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.hasPrefix("v") || text.hasPrefix("V") {
            text.removeFirst()
        }
        var numbers: [Int] = []
        for part in text.split(separator: ".", omittingEmptySubsequences: false) {
            guard let value = Int(part), value >= 0 else { return nil }
            numbers.append(value)
        }
        guard !numbers.isEmpty else { return nil }
        while numbers.count > 1, numbers[numbers.count - 1] == 0 {
            numbers.removeLast()
        }
        self.numbers = numbers
    }

    /// Short version of the running app, from its own bundle.
    static var current: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0"
    }

    var description: String {
        numbers.map(String.init).joined(separator: ".")
    }

    static func < (lhs: AppVersion, rhs: AppVersion) -> Bool {
        let count = max(lhs.numbers.count, rhs.numbers.count)
        for index in 0..<count {
            let left = index < lhs.numbers.count ? lhs.numbers[index] : 0
            let right = index < rhs.numbers.count ? rhs.numbers[index] : 0
            if left != right { return left < right }
        }
        return false
    }
}
