import Foundation
import SwiftUI
import Combine

// 履歴フィルターの定義 (重複していないか確認、もしModelsにあれば削除)
enum HistoryFilterType: String, CaseIterable, Identifiable {
    case all = "すべて"
    case oshi = "推し活"
    case other = "その他"
    var id: String { rawValue }
}

final class AppData: ObservableObject {
    // MARK: - Stored Data
    @Published var expenses: [Expense] = []
    @Published var labels: [LabelTag] = LabelTag.default()
    @Published var events: [OshiEvent] = []
    @Published var budget: Budget = Budget()
    @Published var theme: AppTheme = .default
    @Published var incomes: [Income] = []
    
    // 画像・カラー・フィルタ
    @Published var backgroundImage: UIImage? = nil
    @Published var incomeColorHex: String = "#34C759"
    @Published var historyFilter: HistoryFilterType = .all
    @Published var isAdVisible: Bool = true

    var incomeColor: Color { Color(hex: incomeColorHex) ?? .green }
    
    // パス関連
    private let legacyStorageKey = "MyColor.AppData.v1"
    private var documentsDirectory: URL { FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0] }
    private var dataFileURL: URL { documentsDirectory.appendingPathComponent("MyColorData.json") }
    private var backgroundImagePath: URL { documentsDirectory.appendingPathComponent("background_image.jpg") }

    // MARK: - Init
    init() {
        load()
        loadBackgroundImage()
    }

    // MARK: - Expense CRUD
    func addExpense(title: String, amount: Int, date: Date, label: LabelTag?, memo: String, eventID: UUID? = nil, image: UIImage? = nil, isOshi: Bool) {
        var fileName: String? = nil
        if let img = image { fileName = saveExpenseImage(img) }
        
        let newExpense = Expense(
            id: UUID(), title: title, amount: amount, date: date,
            labelTagID: label?.id, memo: memo, eventID: eventID,
            imageFileName: fileName, isOshi: isOshi
        )
        expenses.append(newExpense)
        save()
    }

    func updateExpense(_ expense: Expense, newImage: UIImage? = nil) {
        if let index = expenses.firstIndex(where: { $0.id == expense.id }) {
            var updated = expense
            if let img = newImage {
                if let oldFile = updated.imageFileName { deleteExpenseImage(fileName: oldFile) }
                updated.imageFileName = saveExpenseImage(img)
            }
            expenses[index] = updated
            save()
        }
    }

    func deleteExpenses(at offsets: IndexSet) {
        offsets.forEach { index in
            if let fileName = expenses[index].imageFileName { deleteExpenseImage(fileName: fileName) }
        }
        expenses.remove(atOffsets: offsets)
        save()
    }
    
    // MARK: - Income CRUD
    func addIncome(title: String, amount: Int, date: Date, memo: String) {
        let income = Income(id: UUID(), title: title, amount: amount, date: date, memo: memo)
        incomes.append(income)
        save()
    }
    func updateIncome(_ income: Income) {
        if let index = incomes.firstIndex(where: { $0.id == income.id }) { incomes[index] = income; save() }
    }
    func deleteIncomes(at offsets: IndexSet) { incomes.remove(atOffsets: offsets); save() }

    // MARK: - Label / Event CRUD
    func addLabel(_ label: LabelTag? = nil) {
        if let l = label {
            labels.append(l)
        } else {
            labels.append(LabelTag(id: UUID(), name: "新規カテゴリ", emoji: "⭐️", colorHex: "#FF9500", isOshi: false))
        }
        save()
    }
    func updateLabel(_ label: LabelTag) {
        if let i = labels.firstIndex(where: {$0.id == label.id}) { labels[i] = label; save() }
    }
    func deleteLabels(at offsets: IndexSet) {
        let removedIDs = offsets.map { labels[$0].id }
        labels.remove(atOffsets: offsets)
        for id in removedIDs { budget.perLabel.removeValue(forKey: id) }
        save()
    }
    
    func addOrUpdateEvent(_ event: OshiEvent) {
        if let index = events.firstIndex(where: { $0.id == event.id }) { events[index] = event } else { events.append(event) }
        save()
    }
    func deleteEvent(_ event: OshiEvent) { events.removeAll { $0.id == event.id }; save() }

    // MARK: - Aggregation
    var totalAmount: Int { expenses.reduce(0) { $0 + $1.amount } }
    var totalIncome: Int { incomes.reduce(0) { $0 + $1.amount } }
    var totalOshiAmount: Int { expenses.filter { $0.isOshi }.reduce(0) { $0 + $1.amount } }
    
    func totalAmount(in interval: DateInterval) -> Int { expenses.filter { interval.contains($0.date) }.reduce(0) { $0 + $1.amount } }
    func totalIncome(in interval: DateInterval) -> Int { incomes.filter { interval.contains($0.date) }.reduce(0) { $0 + $1.amount } }
    
    func totalAmount(from start: Date, to end: Date) -> Int {
        expenses.filter { $0.date >= start && $0.date < end }.reduce(0) { $0 + $1.amount }
    }
    
    func totalPerLabel(in interval: DateInterval) -> [(LabelTag, Int)] {
        var dict: [UUID: Int] = [:]
        for exp in expenses where interval.contains(exp.date) {
            if let id = exp.labelTagID { dict[id, default: 0] += exp.amount }
        }
        var result: [(LabelTag, Int)] = []
        for label in labels {
            if let value = dict[label.id], value > 0 { result.append((label, value)) }
        }
        return result.sorted { $0.1 > $1.1 }
    }

    func oshiProgress(for event: OshiEvent) -> OshiEventProgress {
        let related = expenses.filter { $0.eventID == event.id }
        return OshiEventProgress(event: event, expenses: related, budget: event.budget)
    }

    // MARK: - Image & File
    private func saveExpenseImage(_ image: UIImage) -> String? {
        let fileName = UUID().uuidString + ".jpg"
        let fileURL = documentsDirectory.appendingPathComponent(fileName)
        if let data = image.jpegData(compressionQuality: 0.7) { try? data.write(to: fileURL); return fileName }
        return nil
    }
    func loadExpenseImage(fileName: String) -> UIImage? {
        let fileURL = documentsDirectory.appendingPathComponent(fileName)
        if let data = try? Data(contentsOf: fileURL) { return UIImage(data: data) }
        return nil
    }
    private func deleteExpenseImage(fileName: String) {
        let fileURL = documentsDirectory.appendingPathComponent(fileName)
        try? FileManager.default.removeItem(at: fileURL)
    }
    
    func saveBackgroundImage(_ image: UIImage) {
        if let data = image.jpegData(compressionQuality: 0.8) {
            try? data.write(to: backgroundImagePath)
            self.backgroundImage = image
            self.theme.backgroundStyle = .image
            save()
        }
    }
    func loadBackgroundImage() { if let data = try? Data(contentsOf: backgroundImagePath) { backgroundImage = UIImage(data: data) } }
    func removeBackgroundImage() {
        try? FileManager.default.removeItem(at: backgroundImagePath)
        self.backgroundImage = nil
        self.theme.backgroundStyle = .themeColor
        save()
    }

    // MARK: - Persistence
    private struct Snapshot: Codable {
        var expenses: [Expense]
        var labels: [LabelTag]
        var events: [OshiEvent]
        var budget: Budget
        var theme: AppTheme
        var incomes: [Income]?
        var incomeColorHex: String?
    }

    func save() {
        let s = Snapshot(expenses: expenses, labels: labels, events: events, budget: budget, theme: theme, incomes: incomes, incomeColorHex: incomeColorHex)
        do {
            let data = try JSONEncoder().encode(s)
            try data.write(to: dataFileURL, options: [.atomic])
        } catch { print("Failed to save: \(error)") }
    }
    
    func load() {
        if let data = try? Data(contentsOf: dataFileURL), let s = try? JSONDecoder().decode(Snapshot.self, from: data) {
            self.applySnapshot(s); return
        }
        if let data = UserDefaults.standard.data(forKey: legacyStorageKey), let s = try? JSONDecoder().decode(Snapshot.self, from: data) {
            self.applySnapshot(s); save()
        }
    }
    
    private func applySnapshot(_ s: Snapshot) {
        self.expenses = s.expenses
        for i in 0..<self.expenses.count {
            if let labelID = self.expenses[i].labelTagID, let label = s.labels.first(where: { $0.id == labelID }), label.isOshi {
                self.expenses[i].isOshi = true
            }
        }
        self.labels = s.labels
        self.events = s.events
        self.budget = s.budget
        self.theme = s.theme
        self.incomes = s.incomes ?? []
        self.incomeColorHex = s.incomeColorHex ?? "#34C759"
    }
}

// Helper Structs (Models.swiftにあれば削除可だが、念のため)
struct OshiEventProgress {
    let event: OshiEvent
    let expenses: [Expense]
    let budget: Int?
    var spent: Int { expenses.reduce(0) { $0 + $1.amount } }
}
