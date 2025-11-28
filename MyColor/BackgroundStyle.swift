import Foundation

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
