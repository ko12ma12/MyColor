import SwiftUI

struct CalendarTabView: View {
    @EnvironmentObject var appData: AppData
    @State private var currentMonth: Date = Date()
    @State private var selectedDateWrapper: CalendarDateWrapper? = nil
    
    private let columns = Array(repeating: GridItem(.flexible()), count: 7)
    private let daysOfWeek = ["日", "月", "火", "水", "木", "金", "土"]
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // ヘッダー
                HStack {
                    Button(action: { changeMonth(by: -1) }) {
                        Image(systemName: "chevron.left").padding()
                    }
                    Spacer()
                    Text(monthFormatter.string(from: currentMonth))
                        .font(.title2).fontWeight(.bold)
                    Spacer()
                    Button(action: { changeMonth(by: 1) }) {
                        Image(systemName: "chevron.right").padding()
                    }
                }
                .padding(.horizontal)
                .background(Color(UIColor.systemBackground))
                
                // 曜日ヘッダー
                HStack {
                    ForEach(daysOfWeek, id: \.self) { day in
                        Text(day)
                            .font(.caption).fontWeight(.bold)
                            .foregroundColor(day == "日" ? .red : (day == "土" ? .blue : .primary))
                            .frame(maxWidth: .infinity)
                    }
                }
                .padding(.vertical, 8)
                
                // カレンダーグリッド
                ScrollView {
                    LazyVGrid(columns: columns, spacing: 10) {
                        ForEach(Array(daysInMonth().enumerated()), id: \.offset) { index, date in
                            if let date = date {
                                DayCell(date: date, appData: appData)
                                    .onTapGesture {
                                        selectedDateWrapper = CalendarDateWrapper(date: date)
                                    }
                            } else {
                                Text("").frame(height: 70)
                            }
                        }
                    }
                    .padding()
                }
            }
            .navigationBarHidden(true)
            .sheet(item: $selectedDateWrapper) { wrapper in
                DayDetailSheet(date: wrapper.date)
                    .environmentObject(appData)
            }
        }
    }
    
    private func changeMonth(by value: Int) {
        if let newDate = Calendar.current.date(byAdding: .month, value: value, to: currentMonth) {
            currentMonth = newDate
        }
    }
    
    private func daysInMonth() -> [Date?] {
        let calendar = Calendar.current
        guard let range = calendar.range(of: .day, in: .month, for: currentMonth),
              let firstDayOfMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: currentMonth)) else {
            return []
        }
        
        let firstWeekday = calendar.component(.weekday, from: firstDayOfMonth)
        var days: [Date?] = Array(repeating: nil, count: firstWeekday - 1)
        
        for day in range {
            if let date = calendar.date(byAdding: .day, value: day - 1, to: firstDayOfMonth) {
                days.append(date)
            }
        }
        return days
    }
    
    private var monthFormatter: DateFormatter {
        let f = DateFormatter()
        f.dateFormat = "yyyy年 M月"
        f.locale = Locale(identifier: "ja_JP")
        return f
    }
}

// Dateを直接Identifiableにするのではなく、ラッパーを使う（推奨される方法）
struct CalendarDateWrapper: Identifiable {
    let id = UUID()
    let date: Date
}

struct DayCell: View {
    let date: Date
    @ObservedObject var appData: AppData
    
    var body: some View {
        let calendar = Calendar.current
        let day = calendar.component(.day, from: date)
        let isToday = calendar.isDateInToday(date)
        let holidayName = JapaneseHoliday.getHolidayName(date: date)
        
        let dailyExpense = appData.totalAmount(in: calendar.dateInterval(of: .day, for: date)!)
        let dailyIncome = appData.totalIncome(in: calendar.dateInterval(of: .day, for: date)!)
        
        VStack(spacing: 2) {
            Text("\(day)")
                .font(.system(size: 14))
                .fontWeight(isToday ? .bold : .regular)
                .foregroundColor(getDateColor(date: date, holiday: holidayName))
                .frame(width: 24, height: 24)
                .background(isToday ? Circle().fill(appData.theme.primaryColor.opacity(0.2)) : nil)
            
            if dailyExpense > 0 {
                Text("¥\(dailyExpense)")
                    .font(.caption2).foregroundColor(.red).lineLimit(1).minimumScaleFactor(0.8)
            }
            if dailyIncome > 0 {
                Text("+\(dailyIncome)")
                    .font(.caption2).foregroundColor(appData.incomeColor).lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .frame(height: 70)
        .background(Color(UIColor.secondarySystemBackground).opacity(0.3))
        .cornerRadius(4)
    }
    
    private func getDateColor(date: Date, holiday: String?) -> Color {
        if holiday != nil { return .red }
        let weekday = Calendar.current.component(.weekday, from: date)
        if weekday == 1 { return .red } // 日曜
        if weekday == 7 { return .blue } // 土曜
        return .primary
    }
}
