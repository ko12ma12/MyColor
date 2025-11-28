import SwiftUI

struct AppTheme: Codable {
    var primaryColorHex: String; var backgroundStyle: BackgroundStyle
    static let `default` = AppTheme(primaryColorHex: "#0A84FF", backgroundStyle: .themeColor)
    var primaryColor: Color { Color(hex: primaryColorHex) ?? .accentColor }
}
