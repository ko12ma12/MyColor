import Foundation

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
    
    // AppDataのaddExpenseと整合性を取るためのイニシャライザ
    init(id: UUID = UUID(), title: String, amount: Int, date: Date, labelTagID: UUID?, memo: String, eventID: UUID? = nil, imageFileName: String? = nil, isOshi: Bool) {
        self.id = id
        self.title = title
        self.amount = amount
        self.date = date
        self.labelTagID = labelTagID
        self.memo = memo
        self.eventID = eventID
        self.imageFileName = imageFileName
        self.isOshi = isOshi
    }
}
