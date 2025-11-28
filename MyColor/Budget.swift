import Foundation
struct Budget: Codable { var monthlyTotal: Int?; var perLabel: [UUID: Int] = [:] }
