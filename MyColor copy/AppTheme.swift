//
//  AppTheme.swift
//  MyColor
//
//  Created by jack daniel on 2025/11/28.
//


import SwiftUI

struct AppTheme: Codable {
    var primaryColorHex: String; var backgroundStyle: BackgroundStyle
    static let `default` = AppTheme(primaryColorHex: "#0A84FF", backgroundStyle: .themeColor)
    var primaryColor: Color { Color(hex: primaryColorHex) ?? .accentColor }
}

enum BackgroundStyle: String, CaseIterable, Codable, Identifiable {
    case themeColor, solidColor, systemBackground, image
    var id: String { rawValue }
}