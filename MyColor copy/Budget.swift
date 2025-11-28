//
//  Budget.swift
//  MyColor
//
//  Created by jack daniel on 2025/11/28.
//


import Foundation

struct Budget: Codable {
    var monthlyTotal: Int?
    var perLabel: [UUID: Int] = [:]
}