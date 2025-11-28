import SwiftUI

struct DayDetailSheet: View {
    @EnvironmentObject private var appData: AppData
    @Environment(\.dismiss) private var dismiss

    let date: Date
    
    private enum ActiveSheet: Identifiable {
        case addExpense, addIncome, addEvent, editExpense(Expense), editIncome(Income)
        var id: String {
            switch self {
            case .addExpense: return "addExp"
            case .addIncome: return "addInc"
            case .addEvent: return "addEvt"
            case .editExpense(let e): return "editExp\(e.id)"
            case .editIncome(let i): return "editInc\(i.id)"
            }
        }
    }
    @State private var activeSheet: ActiveSheet? = nil
    private let calendar = Calendar.current

    private enum HistoryItem: Identifiable {
        case expense(Expense), income(Income)
        var id: UUID { switch self { case .expense(let e): return e.id; case .income(let i): return i.id } }
        var date: Date { switch self { case .expense(let e): return e.date; case .income(let i): return i.date } }
    }

    private var dayItems: [HistoryItem] {
        let exps = appData.expenses.filter { calendar.isDate($0.date, inSameDayAs: date) }.map { HistoryItem.expense($0) }
        let incs = appData.incomes.filter { calendar.isDate($0.date, inSameDayAs: date) }.map { HistoryItem.income($0) }
        return (exps + incs).sorted { $0.date < $1.date }
    }
    
    var body: some View {
        NavigationStack {
            AppBackgroundView {
                List {
                    let dayEvents = appData.events.filter { calendar.isDate($0.date, inSameDayAs: date) }
                    // イベント
                    if !dayEvents.isEmpty {
                        Section(header: Text("イベント")) {
                            ForEach(dayEvents) { event in
                                NavigationLink { OshiEventDetailView(oshiEvent: event).environmentObject(appData) } label: {
                                    HStack { Image(systemName: event.icon).foregroundColor(.pink); Text(event.title).font(.headline); Spacer(); Text("詳細").font(.caption).foregroundColor(.secondary) }
                                }
                            }.listRowBackground(Color.clear).listRowSeparator(.hidden)
                        }
                    }
                    
                    // 履歴
                    Section(header: Text("履歴")) {
                        if dayItems.isEmpty { Text("この日の記録はありません").foregroundStyle(.secondary).padding(.vertical, 8).listRowBackground(Color.clear).listRowSeparator(.hidden) }
                        else {
                            ForEach(dayItems) { item in
                                Button {
                                    switch item { case .expense(let e): activeSheet = .editExpense(e); case .income(let i): activeSheet = .editIncome(i) }
                                } label: { historyRowView(for: item) }
                                .buttonStyle(.plain).listRowBackground(Color.clear).listRowSeparator(.hidden)
                                .swipeActions(edge: .trailing) { Button(role: .destructive) { delete(item) } label: { Label("削除", systemImage: "trash") } }
                            }
                        }
                    }
                    
                    // 合計サマリー
                    if !dayItems.isEmpty {
                        Section {
                            let totalExp = dayItems.reduce(0) { s, i in if case .expense(let exp) = i { return s + exp.amount } else { return s } }
                            let totalInc = dayItems.reduce(0) { s, i in if case .income(let inc) = i { return s + inc.amount } else { return s } }
                            HStack { Text("支出合計").fontWeight(.bold); Spacer(); Text(NumberFormatter.yenString(from: totalExp)).fontWeight(.bold).foregroundColor(.red) }.padding(.bottom, 4)
                            HStack { Text("収入合計").fontWeight(.bold); Spacer(); Text("+ " + NumberFormatter.yenString(from: totalInc)).fontWeight(.bold).foregroundColor(appData.incomeColor) }
                            .padding().background(.thinMaterial).clipShape(RoundedRectangle(cornerRadius: 12))
                        }.listRowBackground(Color.clear).listRowSeparator(.hidden)
                    }
                }.scrollContentBackground(.hidden).background(Color.clear)
            }
            .navigationTitle(DateFormatter.jpYMDWeekday.string(from: date)).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("閉じる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Menu {
                        Button { activeSheet = .addExpense } label: { Label("支出を追加", systemImage: "arrow.up.circle.fill") }
                        // ↓ ここにあったシンタックスエラー（label:）を修正
                        Button { activeSheet = .addIncome } label: { Label("収入(貯金)を追加", systemImage: "arrow.down.circle.fill") }
                        Button { activeSheet = .addEvent } label: { Label("イベントを追加", systemImage: "ticket.fill") }
                    } label: { Image(systemName: "plus").fontWeight(.bold) }
                }
            }
            .sheet(item: $activeSheet) { item in
                switch item {
                case .addExpense: AddExpenseSheet(initialDate: date).environmentObject(appData).presentationDetents([.medium, .large]).presentationDragIndicator(.visible)
                case .addIncome: AddIncomeSheet(initialDate: date).environmentObject(appData).presentationDetents([.medium, .large]).presentationDragIndicator(.visible)
                case .addEvent: OshiEventEditView(initialDate: date).environmentObject(appData)
                case .editExpense(let e): EditExpenseView(expense: e).environmentObject(appData)
                case .editIncome(let i): EditIncomeSheet(income: i).environmentObject(appData)
                }
            }
        }
        .environment(\.locale, Locale(identifier: "ja_JP"))
    }
    
    // MARK: - Helpers
    private func historyRowView(for item: HistoryItem) -> some View {
        HStack(alignment: .top, spacing: 10) {
            switch item {
            case .expense(let expense):
                let label = expense.labelTagID.flatMap { id in appData.labels.first(where: { $0.id == id }) }
                Text(label?.emoji ?? "💸").font(.system(size: 22)).frame(width: 44, height: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text(expense.title.isEmpty ? label?.name ?? "支出" : expense.title).font(.body).foregroundColor(.primary)
                    if !expense.memo.isEmpty { Text(expense.memo).font(.caption).foregroundColor(.secondary).lineLimit(1) }
                }
                Spacer(); Text("- " + NumberFormatter.yenString(from: expense.amount)).font(.body.bold()).foregroundColor(.red)
            case .income(let income):
                Text("💰").font(.system(size: 22)).frame(width: 44, height: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text(income.title.isEmpty ? "収入" : income.title).font(.body).foregroundColor(.primary)
                    if !income.memo.isEmpty { Text(income.memo).font(.caption).foregroundColor(.secondary).lineLimit(1) }
                }
                Spacer(); Text("+ " + NumberFormatter.yenString(from: income.amount)).font(.body.bold()).foregroundColor(appData.incomeColor)
            }
        }.padding(.vertical, 12).padding(.horizontal, 16).background(.thinMaterial).clipShape(RoundedRectangle(cornerRadius: 12)).shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
    }
    
    private func delete(_ item: HistoryItem) {
        withAnimation {
            switch item {
            case .expense(let e): if let i = appData.expenses.firstIndex(where: {$0.id == e.id}) { appData.deleteExpenses(at: IndexSet(integer: i)) }; HapticManager.shared.medium()
            case .income(let i): if let idx = appData.incomes.firstIndex(where: {$0.id == i.id}) { appData.deleteIncomes(at: IndexSet(integer: idx)) }; HapticManager.shared.medium()
            }
        }
    }
}
