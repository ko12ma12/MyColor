//
//  OshiEvent.swift
//  MyColor
//
//  Created by jack daniel on 2025/11/28.
//


import Foundation

struct OshiEvent: Identifiable, Codable, Equatable {
    var id: UUID; var title: String; var date: Date; var icon: String; var budget: Int?; var memo: String
    init(id: UUID = UUID(), title: String = "", date: Date = Date(), icon: String = "ticket.fill", budget: Int? = nil, memo: String = "") {
        self.id = id; self.title = title; self.date = date; self.icon = icon; self.budget = budget; self.memo = memo
    }
}