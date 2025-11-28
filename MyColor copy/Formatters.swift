import Foundation

extension NumberFormatter {
    static func yenShortString(from value: Int) -> String {
        let f = NumberFormatter(); f.numberStyle = .currency; f.currencySymbol = "¥"; f.locale = Locale(identifier: "ja_JP"); f.usesGroupingSeparator = false
        return f.string(from: NSNumber(value: value)) ?? "¥\(value)"
    }
    static func yenString(from value: Int) -> String {
        let f = NumberFormatter(); f.numberStyle = .currency; f.currencySymbol = "¥"; f.locale = Locale(identifier: "ja_JP"); f.usesGroupingSeparator = true
        return f.string(from: NSNumber(value: value)) ?? "¥\(value)"
    }
}
