//
//  LabelTag.swift
//  MyColor
//
//  Created by jack daniel on 2025/11/28.
//


import SwiftUI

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