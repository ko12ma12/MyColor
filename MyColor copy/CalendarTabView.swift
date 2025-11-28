import SwiftUI

struct CalendarTabView: View {
    @EnvironmentObject private var appData: AppData

    private let monthOffsets = Array(-24...24)
    @State private var baseMonth: Date = {
        let cal = Calendar.current
        return cal.date(from: cal.dateComponents([.year, .month], from: Date()))!
    }()
    @State private var currentMonthIndex: Int = 24
    @State private var selectedDateItem: SheetDate? = nil
    @State private var isOshiEventManagementPresented = false
    
    @State private var quickAddDate: Date? = nil
    @State private var showQuickAddExpense = false
    @State private var showQuickAddIncome = false
    @State private var showQuickAddEvent = false

    private let calendar = Calendar.current

    private var displayedMonth: Date {
        let offset = monthOffsets[currentMonthIndex]
        return calendar.date(byAdding: .month, value: offset, to: baseMonth)!
    }

    private var monthSummary: (income: Int, expense: Int) {
        guard let interval = calendar.dateInterval(of: .month, for: displayedMonth) else { return (0, 0) }
        let inc = appData.totalIncome(in: interval)
        let exp = appData.totalAmount(in: interval)
        return (inc, exp)
    }

    var body: some View {
        NavigationStack {
            AppBackgroundView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("カレンダー").font(.largeTitle.bold()).foregroundColor(.primary).shadow(color: .black.opacity(0.3), radius: 2, x: 0, y: 1)
                        headerView
                    }
                    .padding(.top, 12).padding(.horizontal, 20)

                    ClosableBannerView()

                    VStack(spacing: 0) {
                        weekdayHeader.padding(.vertical, 12).padding(.horizontal, 16).background(Color.clear)
                        Divider()
                        TabView(selection: $currentMonthIndex) {
                            ForEach(monthOffsets.indices, id: \.self) { index in
                                let offset = monthOffsets[index]
                                let monthDate = calendar.date(byAdding: .month, value: offset, to: baseMonth)!
                                MonthGridView(
                                    month: monthDate,
                                    expenses: appData.expenses, incomes: appData.incomes, labels: appData.labels, events: appData.events, incomeColor: appData.incomeColor,
                                    onTapDay: { day in selectedDateItem = SheetDate(id: day) },
                                    onLongPressDay: { day, action in
                                        quickAddDate = day
                                        switch action {
                                        case .expense: showQuickAddExpense = true
                                        case .income: showQuickAddIncome = true
                                        case .event: showQuickAddEvent = true
                                        }
                                    }
                                ).tag(index)
                            }
                        }.tabViewStyle(.page(indexDisplayMode: .never)).frame(maxHeight: .infinity)
                    }
                    .background(.ultraThinMaterial.opacity(0.4)).clipShape(RoundedRectangle(cornerRadius: 20))
                    .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.primary.opacity(0.1), lineWidth: 0.5))
                    .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 5)
                    .padding(.horizontal, 16).padding(.bottom, 16)
                }
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $isOshiEventManagementPresented) { NavigationStack { OshiEventManagementView().environmentObject(appData) } }
            .sheet(item: $selectedDateItem) { item in DayDetailSheet(date: item.date).environmentObject(appData).presentationDragIndicator(.visible).presentationDetents([.medium, .large]) }
            .sheet(isPresented: $showQuickAddExpense) { if let date = quickAddDate { AddExpenseSheet(initialDate: date).environmentObject(appData) } }
            .sheet(isPresented: $showQuickAddIncome) { if let date = quickAddDate { AddIncomeSheet(initialDate: date).environmentObject(appData) } }
            .sheet(isPresented: $showQuickAddEvent) { if let date = quickAddDate { OshiEventEditView(initialDate: date).environmentObject(appData) } }
        }
        .environment(\.locale, Locale(identifier: "ja_JP"))
    }

    private var headerView: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(DateFormatter.jpYearMonth.string(from: displayedMonth)).font(.title2.bold()).foregroundColor(.primary).shadow(color: .black.opacity(0.3), radius: 2, x: 0, y: 1)
                Spacer()
                Button { isOshiEventManagementPresented = true; HapticManager.shared.light() } label: {
                    HStack(spacing: 4) { Image(systemName: "ticket.fill"); Text("イベント") }.font(.subheadline).padding(.horizontal, 10).padding(.vertical, 6).background(.ultraThinMaterial.opacity(0.6)).clipShape(Capsule())
                }
                HStack(spacing: 0) {
                    Button { moveMonth(-1) } label: { Image(systemName: "chevron.left").font(.headline.bold()).frame(width: 32, height: 32) }
                    Button("今月") { if let idx = monthOffsets.firstIndex(of: 0) { withAnimation(.interactiveSpring()) { currentMonthIndex = idx } } }.font(.subheadline.bold())
                    Button { moveMonth(1) } label: { Image(systemName: "chevron.right").font(.headline.bold()).frame(width: 32, height: 32) }
                }.background(.ultraThinMaterial.opacity(0.6)).clipShape(Capsule())
            }
            let summary = monthSummary
            HStack {
                Text("支出: ¥\(summary.expense)").foregroundColor(.primary)
                Text("|").font(.caption).foregroundColor(.secondary)
                Text("収入: ¥\(summary.income)").foregroundColor(appData.incomeColor)
            }.font(.subheadline).shadow(color: .black.opacity(0.3), radius: 2, x: 0, y: 1)
        }
    }
    private var weekdayHeader: some View { HStack { ForEach(["日","月","火","水","木","金","土"], id: \.self) { w in Text(w).font(.subheadline.bold()).frame(maxWidth: .infinity).foregroundColor(w == "日" ? .red : w == "土" ? .blue : .primary) } } }
    private func moveMonth(_ diff: Int) { let newIndex = currentMonthIndex + diff; guard monthOffsets.indices.contains(newIndex) else { return }; withAnimation(.interactiveSpring()) { currentMonthIndex = newIndex } }
}

struct MonthGridView: View {
    let month: Date; let expenses: [Expense]; let incomes: [Income]; let labels: [LabelTag]; let events: [OshiEvent]; let incomeColor: Color
    let onTapDay: (Date) -> Void; let onLongPressDay: (Date, QuickActionType) -> Void
    private let calendar = Calendar.current
    var body: some View {
        let days = makeDays()
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7), spacing: 0) {
            ForEach(days, id: \.self) { day in
                DayCell(date: day, month: month, expenses: expensesForDay(day), incomes: incomesForDay(day), events: eventsForDay(day), incomeColor: incomeColor, labelFor: { e in labels.first { $0.id == e.labelTagID } }, onTapDay: onTapDay, onLongPressDay: onLongPressDay)
                    .contentShape(Rectangle()).frame(minHeight: 85).overlay(VStack{Spacer();Divider()})
            }
        }.padding(.top, 4)
    }
    private func makeDays() -> [Date] {
        guard let monthInterval = calendar.dateInterval(of: .month, for: month), let firstWeek = calendar.dateInterval(of: .weekOfMonth, for: monthInterval.start), let lastWeek = calendar.dateInterval(of: .weekOfMonth, for: monthInterval.end - 1) else { return [] }
        var days: [Date] = [], current = firstWeek.start
        while current < lastWeek.end { days.append(current); current = calendar.date(byAdding: .day, value: 1, to: current)! }
        return days
    }
    private func expensesForDay(_ day: Date) -> [Expense] { expenses.filter { calendar.isDate($0.date, inSameDayAs: day) } }
    private func incomesForDay(_ day: Date) -> [Income] { incomes.filter { calendar.isDate($0.date, inSameDayAs: day) } }
    private func eventsForDay(_ day: Date) -> [OshiEvent] { events.filter { calendar.isDate($0.date, inSameDayAs: day) } }
}

struct DayCell: View {
    let date: Date; let month: Date; let expenses: [Expense]; let incomes: [Income]; let events: [OshiEvent]; let incomeColor: Color; let labelFor: (Expense) -> LabelTag?; let onTapDay: (Date) -> Void; let onLongPressDay: (Date, QuickActionType) -> Void
    @EnvironmentObject var appData: AppData
    @State private var editingEvent: OshiEvent?
    private let calendar = Calendar.current
    private var isToday: Bool { calendar.isDateInToday(date) }
    private var isInCurrentMonth: Bool { calendar.isDate(date, equalTo: month, toGranularity: .month) }
    var body: some View {
        VStack(spacing: 2) {
            ZStack(alignment: .topTrailing) {
                ZStack {
                    if isToday { Circle().fill(appData.theme.primaryColor).frame(width: 28, height: 28).shadow(color: .black.opacity(0.2), radius: 2, x: 0, y: 1) }
                    Text("\(calendar.component(.day, from: date))").font(.system(size: 14, weight: isToday ? .bold : .regular)).foregroundColor(isInCurrentMonth ? (isToday ? .white : .primary) : .secondary.opacity(0.5))
                }.frame(width: 30, height: 30)
                if !events.isEmpty {
                    HStack(spacing: -4) { ForEach(events.prefix(2)) { e in Image(systemName: e.icon).font(.system(size: 10)).foregroundColor(isToday ? .white : appData.theme.primaryColor).padding(4).background(isToday ? Color.clear : appData.theme.primaryColor.opacity(0.1)).clipShape(Circle()).onTapGesture { editingEvent = e } } }.offset(x: 4, y: -4)
                }
            }.frame(height: 30)
            VStack(spacing: 1) {
                ForEach(incomes.prefix(2)) { i in IncomeChip(income: i, color: incomeColor) }
                ForEach(expenses.prefix(3)) { e in ExpenseChip(expense: e, label: labelFor(e)) }
            }.frame(maxWidth: .infinity, alignment: .center)
            Spacer()
        }
        .frame(height: 85, alignment: .top).onTapGesture { onTapDay(date) }
        .contextMenu {
            Button { onLongPressDay(date, .event) } label: { Label("イベント追加", systemImage: "ticket.fill") }
            Button { onLongPressDay(date, .expense) } label: { Label("支出追加", systemImage: "arrow.up.circle.fill") }
            Button { onLongPressDay(date, .income) } label: { Label("収入追加", systemImage: "arrow.down.circle.fill") }
        }
        .sheet(item: $editingEvent) { OshiEventEditView(event: $0).environmentObject(appData) }
    }
}

struct ExpenseChip: View {
    let expense: Expense; let label: LabelTag?
    var body: some View {
        HStack(spacing: 2) {
            Text(label?.emoji ?? "💸").font(.system(size: 7))
            Text(NumberFormatter.yenShortString(from: expense.amount)).font(.system(size: 8, weight: .semibold, design: .rounded)).lineLimit(1).foregroundColor(.white)
            Spacer(minLength: 0)
        }.padding(.horizontal, 4).padding(.vertical, 2).background((label?.color ?? Color.accentColor).opacity(0.85)).clipShape(Capsule())
    }
}

struct IncomeChip: View {
    let income: Income; let color: Color
    var body: some View {
        HStack(spacing: 2) {
            Text("💰").font(.system(size: 7))
            Text("+" + NumberFormatter.yenShortString(from: income.amount)).font(.system(size: 8, weight: .semibold, design: .rounded)).lineLimit(1).foregroundColor(.white)
            Spacer(minLength: 0)
        }.padding(.horizontal, 4).padding(.vertical, 2).background(color.opacity(0.85)).clipShape(Capsule())
    }
}
