import Foundation

struct Income: Identifiable, Codable {
    var id: UUID
    var title: String
    var amount: Int
    var date: Date
    var memo: String
    
    init(id: UUID = UUID(), title: String, amount: Int, date: Date, memo: String = "") {
        self.id = id
        self.title = title
        self.amount = amount
        self.date = date
        self.memo = memo
    }
}
