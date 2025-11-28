import SwiftUI

struct HistoryTabView: View {
    @EnvironmentObject private var appData: AppData
    
    @State private var selectedDate: Date = Date()
    @State private var activeSheet: SheetDate? = nil
    
    private var filteredExpenses: [Expense] {
        appData.expenses.filter { expense in
            switch appData.historyFilter {
            case .all: return true
            case .oshi: return expense.isOshi
            case .other: return !expense.isOshi
            }
        }.sorted { $0.date > $1.date }
    }
    
    private var groupedExpenses: [Date: [Expense]] {
        Dictionary(grouping: filteredExpenses, by: { Calendar.current.startOfDay(for: $0.date) })
    }
    
    private var sortedDates: [Date] {
        groupedExpenses.keys.sorted(by: >)
    }

    var body: some View {
        NavigationStack {
            AppBackgroundView {
                VStack(spacing: 0) {
                    ClosableBannerView()
                    
                    Picker("フィルター", selection: $appData.historyFilter) {
                        ForEach(HistoryFilterType.allCases) { type in Text(type.rawValue).tag(type) }
                    }
                    .pickerStyle(.segmented).padding(.horizontal).padding(.top, 8)
                    
                    ScrollView {
                        LazyVStack(spacing: 0, pinnedViews: .sectionHeaders) {
                            if sortedDates.isEmpty {
                                emptyStateView
                            } else {
                                ForEach(sortedDates, id: \.self) { date in
                                    Section {
                                        if let expensesForDate = groupedExpenses[date] {
                                            ForEach(expensesForDate) { expense in
                                                ExpenseRowView(expense: expense)
                                            }
                                        }
                                    } header: {
                                        dateHeaderView(date: date)
                                    }
                                }
                            }
                        }
                        .padding(.top, 10)
                        Color.clear.frame(height: 50)
                    }
                }
            }
            .navigationTitle("履歴")
            .sheet(item: $activeSheet) { item in
                AddExpenseSheet(initialDate: item.date)
                    .environmentObject(appData)
                    .presentationDetents([.medium, .large])
            }
        }
        .environment(\.locale, Locale(identifier: "ja_JP"))
    }
    
    private func dateHeaderView(date: Date) -> some View {
        HStack {
            Text(dateString(date)).font(.headline).foregroundColor(.secondary)
            Spacer()
            let total = groupedExpenses[date]?.reduce(0) { $0 + $1.amount } ?? 0
            Text("¥\(total)").font(.title3.bold()).foregroundColor(.primary)
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial)
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 12) {
            Image(systemName: "list.bullet.rectangle").font(.system(size: 60)).foregroundColor(.secondary)
            Text("履歴がありません").font(.headline).foregroundColor(.primary)
            Text("ホーム画面から収入や支出を追加しましょう。").font(.caption).foregroundColor(.secondary).multilineTextAlignment(.center)
        }.frame(maxWidth: .infinity).padding(.vertical, 40)
    }

    private func dateString(_ date: Date) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "ja_JP"); f.dateFormat = "yyyy年M月d日(E)"
        return f.string(from: date)
    }
}

struct ExpenseRowView: View {
    @EnvironmentObject var appData: AppData
    let expense: Expense
    @State private var isEditing = false
    
    var body: some View {
        let label = appData.labels.first(where: { $0.id == expense.labelTagID })
        VStack(spacing: 0) {
            Button {
                isEditing = true
                HapticManager.shared.light()
            } label: {
                HStack(spacing: 16) {
                    Image(systemName: expense.isOshi ? "crown.fill" : "tag.fill")
                        .font(.title2)
                        .foregroundColor(expense.isOshi ? .pink : Color(hex: label?.colorHex ?? "#888888") ?? .gray)
                        .frame(width: 44, height: 44)
                        .background((expense.isOshi ? Color.pink : Color(hex: label?.colorHex ?? "#888888") ?? .gray).opacity(0.1))
                        .clipShape(Circle())
                    VStack(alignment: .leading) {
                        Text(expense.title.isEmpty ? "支出" : expense.title).font(.headline).foregroundColor(.primary)
                        HStack(spacing: 6) {
                            if let l = label {
                                Text(l.name).font(.caption2).padding(.horizontal, 6).padding(.vertical, 2).background(Color(hex: l.colorHex) ?? .gray).cornerRadius(4).foregroundColor(.white)
                            }
                            if let eventID = expense.eventID, let event = appData.events.first(where: { $0.id == eventID }) {
                                Text("[\(event.title.isEmpty ? "イベント" : event.title)]").font(.caption2).foregroundColor(.secondary)
                            }
                        }
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 4) {
                        Text("-\(expense.amount)").font(.title3.bold()).foregroundColor(.red)
                        if expense.imageFileName != nil { Image(systemName: "photo.fill").font(.caption2).foregroundColor(.secondary) }
                    }
                }
            }
            .buttonStyle(.plain)
            .padding().background(.thinMaterial).clipShape(RoundedRectangle(cornerRadius: 16))
            .padding(.horizontal).padding(.vertical, 4)
            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                Button(role: .destructive) {
                    if let index = appData.expenses.firstIndex(where: { $0.id == expense.id }) {
                        appData.deleteExpenses(at: IndexSet(integer: index))
                        HapticManager.shared.medium()
                    }
                } label: { Label("削除", systemImage: "trash") }
            }
        }
        .sheet(isPresented: $isEditing) {
            EditExpenseView(expense: expense)
                .environmentObject(appData)
                .presentationDetents([.medium, .large])
        }
    }
}

// これが不足していたためエラーになっていました
struct SheetDate: Identifiable {
    var id: String { date.description }
    var date: Date
}
