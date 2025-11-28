import SwiftUI

// MARK: - Core Data Models
struct Expense: Identifiable, Codable {
    var id: UUID
    var title: String
    var amount: Int
    var date: Date
    var labelTagID: UUID?
    var memo: String
    var eventID: UUID?
    var imageFileName: String?
    var isOshi: Bool

    init(id: UUID = UUID(), title: String, amount: Int, date: Date, labelTagID: UUID? = nil, memo: String = "", eventID: UUID? = nil, imageFileName: String? = nil, isOshi: Bool = false) {
        self.id = id; self.title = title; self.amount = amount; self.date = date; self.labelTagID = labelTagID; self.memo = memo; self.eventID = eventID; self.imageFileName = imageFileName; self.isOshi = isOshi
    }
}

struct Income: Identifiable, Codable {
    var id: UUID; var title: String; var amount: Int; var date: Date; var memo: String
    init(id: UUID = UUID(), title: String, amount: Int, date: Date, memo: String = "") {
        self.id = id; self.title = title; self.amount = amount; self.date = date; self.memo = memo
    }
}

struct LabelTag: Identifiable, Codable, Hashable {
    var id: UUID = UUID(); var name: String; var emoji: String; var colorHex: String; var isOshi: Bool
    var color: Color { Color(hex: colorHex) ?? .accentColor }
    
    static func `default`() -> [LabelTag] {
        [.init(name: "食費", emoji: "🍓", colorHex: "#FF9500", isOshi: false),
         .init(name: "日用品", emoji: "🧻", colorHex: "#34C759", isOshi: false),
         .init(name: "交通", emoji: "🚃", colorHex: "#007AFF", isOshi: false),
         .init(name: "固定費", emoji: "🏠", colorHex: "#AF52DE", isOshi: false),
         .init(name: "推しチケ", emoji: "🎫", colorHex: "#FF2D55", isOshi: true)]
    }
}

struct OshiEvent: Identifiable, Codable, Equatable {
    var id: UUID; var title: String; var date: Date; var icon: String; var budget: Int?; var memo: String
    init(id: UUID = UUID(), title: String = "", date: Date = Date(), icon: String = "ticket.fill", budget: Int? = nil, memo: String = "") {
        self.id = id; self.title = title; self.date = date; self.icon = icon; self.budget = budget; self.memo = memo
    }
}

// MARK: - Settings & Theme
struct Budget: Codable {
    var monthlyTotal: Int?
    var perLabel: [UUID: Int] = [:]
}

struct AppTheme: Codable {
    var primaryColorHex: String; var backgroundStyle: BackgroundStyle
    static let `default` = AppTheme(primaryColorHex: "#0A84FF", backgroundStyle: .themeColor)
    var primaryColor: Color { Color(hex: primaryColorHex) ?? .accentColor }
}

enum BackgroundStyle: String, CaseIterable, Codable, Identifiable {
    case themeColor, solidColor, systemBackground, image
    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .themeColor: return "グラデーション"
        case .solidColor: return "単色"
        case .systemBackground: return "シンプル"
        case .image: return "写真"
        }
    }
}

// MARK: - Helper Structs (Viewで使用する共通型)
struct OshiEventProgress {
    let event: OshiEvent; let expenses: [Expense]; let budget: Int?; var spent: Int { expenses.reduce(0) { $0 + $1.amount } }
}

enum QuickActionType { case expense, income, event }
struct SheetDate: Identifiable { let id: Date; var date: Date { id } }
struct PhotoViewerItem: Identifiable { let id = UUID(); let image: UIImage }
struct ImageSheetItem: Identifiable { let id: String; var fileName: String { id } }
struct PieSlice: Identifiable { let id = UUID(); let label: LabelTag; let value: Int }

// MARK: - Extensions
extension Color {
    init?(hex: String) {
        var cleaned = hex.trimmingCharacters(in: .whitespacesAndNewlines); if cleaned.hasPrefix("#") { cleaned.removeFirst() }
        guard cleaned.count == 6 || cleaned.count == 8, let intVal = UInt64(cleaned, radix: 16) else { return nil }
        let a, r, g, b: Double
        if cleaned.count == 8 { r = Double((intVal & 0xFF000000) >> 24) / 255.0; g = Double((intVal & 0x00FF0000) >> 16) / 255.0; b = Double((intVal & 0x0000FF00) >> 8) / 255.0; a = Double(intVal & 0x000000FF) / 255.0 }
        else { a = 1.0; r = Double((intVal & 0xFF0000) >> 16) / 255.0; g = Double((intVal & 0x00FF00) >> 8) / 255.0; b = Double((intVal & 0x0000FF) >> 8) / 255.0 }
        self.init(.sRGB, red: r, green: g, blue: b, opacity: a)
    }
}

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

extension DateFormatter {
    static let jpYearMonth: DateFormatter = { let f = DateFormatter(); f.locale = Locale(identifier: "ja_JP"); f.dateFormat = "yyyy年M月"; return f }()
    static let jpYMDWeekday: DateFormatter = { let f = DateFormatter(); f.locale = Locale(identifier: "ja_JP"); f.dateFormat = "M月d日（E）"; return f }()
    static let jpYMD: DateFormatter = { let f = DateFormatter(); f.locale = Locale(identifier: "ja_JP"); f.dateFormat = "yyyy/M/d"; return f }()
}

extension UIApplication {
    func endEditing() { sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil) }
}
