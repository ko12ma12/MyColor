import Foundation

// 祝日データを取得し、特定の日が祝日かどうかを判定するクラス
final class JapaneseHoliday {
    static let shared = JapaneseHoliday()
    private init() { loadHolidays() }
    
    private var holidays: Set<Date> = []
    private let calendar = Calendar.current
    
    // 祝日データをUserDefaultsからロード
    private func loadHolidays() {
        if let savedData = UserDefaults.standard.data(forKey: "JapaneseHolidays"),
           let savedHolidays = try? JSONDecoder().decode(Set<Date>.self, from: savedData) {
            self.holidays = savedHolidays
        }
        if holidays.isEmpty {
            fetchHolidaysIfNeeded()
        }
    }
    
    private func saveHolidays() {
        if let encoded = try? JSONEncoder().encode(holidays) {
            UserDefaults.standard.set(encoded, forKey: "JapaneseHolidays")
        }
    }
    
    private func fetchHolidaysIfNeeded() {
        // 固定の祝日データ（エラー回避のため安全な実装）
        let sampleHolidays: [String] = [
            "2023-01-01", "2023-01-09", "2023-02-11", "2023-02-23", "2023-03-21", "2023-04-29",
            "2023-05-03", "2023-05-04", "2023-05-05", "2023-07-17", "2023-08-11", "2023-09-18",
            "2023-09-23", "2023-10-09", "2023-11-03", "2023-11-23",
            "2024-01-01", "2024-01-08", "2024-02-11", "2024-02-12", "2024-02-23", "2024-03-20",
            "2024-04-29", "2024-05-03", "2024-05-04", "2024-05-05", "2024-05-06", "2024-07-15",
            "2024-08-11", "2024-08-12", "2024-09-16", "2024-09-22", "2024-09-23", "2024-10-14",
            "2024-11-03", "2024-11-04", "2024-11-23",
            "2025-01-01", "2025-01-13", "2025-02-11", "2025-02-23", "2025-03-20", "2025-04-29",
            "2025-05-03", "2025-05-04", "2025-05-05", "2025-05-06", "2025-07-21", "2025-08-11",
            "2025-09-15", "2025-09-23", "2025-10-13", "2025-11-03", "2025-11-23"
        ]
        
        // DateFormatter+JP.swiftで定義した jpYMD を使用
        // もしエラーが出る場合は DateFormatter() をここで作って dateFormat = "yyyy-MM-dd" にしてください
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.locale = Locale(identifier: "ja_JP")
        
        let newHolidays = Set(sampleHolidays.compactMap { formatter.date(from: $0) })
        self.holidays = newHolidays
        saveHolidays()
    }
    
    static func getHolidayName(date: Date) -> String? {
        // 簡易判定：祝日リストに含まれていれば「祝日」と返す
        if shared.isHoliday(date: date) { return "祝日" }
        return nil
    }

    func isHoliday(date: Date) -> Bool {
        let startOfDay = calendar.startOfDay(for: date)
        return holidays.contains(startOfDay)
    }

    func isWeekendOrHoliday(date: Date) -> Bool {
        let weekday = calendar.component(.weekday, from: date)
        return weekday == 1 || weekday == 7 || isHoliday(date: date)
    }
}
