import Foundation

struct Formatters {
    static let yen: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencySymbol = "¥"
        formatter.locale = Locale(identifier: "ja_JP")
        return formatter
    }()
}

extension NumberFormatter {
    static func yenShortString(from value: Int) -> String {
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.currencySymbol = "¥"
        f.locale = Locale(identifier: "ja_JP")
        f.usesGroupingSeparator = false
        return f.string(from: NSNumber(value: value)) ?? "¥\(value)"
    }
}
