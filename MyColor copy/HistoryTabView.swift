import SwiftUI

struct HistoryTabView: View {
    @EnvironmentObject private var appData: AppData

    @State private var searchText: String = ""
    @State private var startDate: Date?
    @State private var endDate: Date?
    @State private var selectedLabelID: UUID? = nil
    @State private var editingItem: HistoryItem?
    @State private var periodPreset: PeriodPreset = .all
    
    @State private var showEventList = false

    private let calendar = Calendar.current

    enum HistoryItem: Identifiable {
        case expense(Expense); case income(Income)
        var id: UUID { switch self { case .expense(let e): return e.id; case .income(let i): return i.id } }
        var date: Date { switch self { case .expense(let e): return e.date; case .income(let i): return i.date } }
    }

    var body: some View {
        NavigationStack {
            AppBackgroundView {
                VStack(spacing: 12) {
                    
                    ClosableBannerView()
                        .padding(.bottom, 4)
                    
                    filterSection
                    balanceSummarySection
                    if filteredItems.isEmpty {
                        Spacer()
                        Text("条件に合う履歴がありません。").font(.caption).foregroundColor(.secondary)
                        Spacer()
                    } else {
                        List {
                            ForEach(filteredItems) { item in
                                Button { editingItem = item } label: { rowView(for: item) }
                                .buttonStyle(.plain)
                                .listRowBackground(Color.clear).listRowSeparator(.hidden)
                                .swipeActions(edge: .trailing) { Button(role: .destructive) { delete(item) } label: { Label("削除", systemImage: "trash") } }
                            }
                        }
                        .listStyle(.plain).scrollContentBackground(.hidden).background(Color.clear)
                    }
                }
                .padding([.horizontal, .top])
            }
            .navigationTitle("履歴")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { showEventList = true } label: { Image(systemName: "ticket.fill") }
                }
            }
            .sheet(item: $editingItem) { item in
                switch item {
                case .expense(let e): EditExpenseView(expense: e).environmentObject(appData)
                case .income(let i): EditIncomeSheet(income: i).environmentObject(appData)
                }
            }
            .navigationDestination(isPresented: $showEventList) {
                OshiEventManagementView().environmentObject(appData)
            }
        }
        .environment(\.locale, Locale(identifier: "ja_JP"))
        .onAppear {
            if periodPreset == .all && startDate == nil { applyPreset(.all) }
        }
    }

    // MARK: - Subviews
    private var balanceSummarySection: some View {
        let totalInc = filteredItems.reduce(0) { s, i in if case .income(let inc) = i { return s + inc.amount } else { return s } }
        let totalExp = filteredItems.reduce(0) { s, i in if case .expense(let exp) = i { return s + exp.amount } else { return s } }
        let balance = totalInc - totalExp
        return HStack(spacing: 16) {
            VStack(alignment: .leading) { Text("収入").font(.caption2).foregroundColor(.secondary); Text("+\(totalInc)").font(.subheadline).foregroundColor(.green) }
            VStack(alignment: .leading) { Text("支出").font(.caption2).foregroundColor(.secondary); Text("-\(totalExp)").font(.subheadline).foregroundColor(.red) }
            Spacer()
            VStack(alignment: .trailing) { Text("収支差額").font(.caption2).foregroundColor(.secondary); Text(balance >= 0 ? "+\(balance)" : "\(balance)").font(.headline).foregroundColor(balance >= 0 ? .primary : .red) }
        }.padding().background(.thinMaterial).clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var filterSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Picker("フィルター", selection: $appData.historyFilter) {
                ForEach(HistoryFilterType.allCases) { type in Text(type.rawValue).tag(type) }
            }.pickerStyle(.segmented).padding(.bottom, 4)

            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundColor(.secondary)
                TextField("検索", text: $searchText).textInputAutocapitalization(.never).disableAutocorrection(true)
            }.padding(8).background(.thinMaterial).clipShape(RoundedRectangle(cornerRadius: 10))

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(PeriodPreset.displayCases) { preset in
                        Button { applyPreset(preset) } label: { filterChip(title: preset.title, isSelected: periodPreset == preset) }
                    }
                }
            }
            
            HStack(spacing: 8) {
                Text("期間:").font(.caption).foregroundColor(.secondary)
                HStack(spacing: 4) {
                    DatePicker("開始", selection: Binding(get: { startDate ?? defaultStartDate }, set: { startDate = $0; periodPreset = .none }), displayedComponents: .date).labelsHidden()
                    Text("〜").foregroundColor(.secondary).font(.body).fixedSize()
                    DatePicker("終了", selection: Binding(get: { endDate ?? Date() }, set: { endDate = $0; periodPreset = .none }), displayedComponents: .date).labelsHidden()
                }.padding(4).background(.thinMaterial).clipShape(RoundedRectangle(cornerRadius: 8))
                
                if periodPreset != .all { Button { startDate = nil; endDate = nil; periodPreset = .all } label: { Image(systemName: "xmark.circle.fill").foregroundColor(.secondary) } }
                Spacer()
            }
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    Button { selectedLabelID = nil } label: { filterChip(title: "すべてのカテゴリ", isSelected: selectedLabelID == nil) }
                    ForEach(appData.labels) { label in
                        Button { selectedLabelID = label.id } label: { filterChip(title: "\(label.emoji) \(label.name)", isSelected: selectedLabelID == label.id) }
                    }
                }
            }
        }
    }

    private func filterChip(title: String, isSelected: Bool) -> some View {
        Text(title).font(.caption2).padding(.horizontal, 10).padding(.vertical, 6).background(RoundedRectangle(cornerRadius: 999).fill(isSelected ? Color.accentColor : Color.secondary.opacity(0.2))).foregroundColor(isSelected ? .white : .primary)
    }

    private func rowView(for item: HistoryItem) -> some View {
        HStack(alignment: .top, spacing: 10) {
            switch item {
            case .expense(let expense):
                let label = expense.labelTagID.flatMap { id in appData.labels.first(where: { $0.id == id }) }
                if let fileName = expense.imageFileName, let image = appData.loadExpenseImage(fileName: fileName) {
                    Image(uiImage: image).resizable().scaledToFill().frame(width: 44, height: 44).clipShape(RoundedRectangle(cornerRadius: 8))
                } else { Text(label?.emoji ?? "💸").font(.system(size: 22)).frame(width: 44, height: 44) }
                VStack(alignment: .leading, spacing: 2) {
                    HStack { Text(expense.title.isEmpty ? "支出" : expense.title).font(.subheadline).lineLimit(1); Spacer(); Text("-¥\(expense.amount)").font(.subheadline) }
                    Text(dateString(expense.date)).font(.caption2).foregroundColor(.secondary)
                    if let l = label { Text(l.name).font(.caption2).foregroundColor(l.color) }
                }
            case .income(let income):
                Text("💰").font(.system(size: 22)).frame(width: 44, height: 44)
                VStack(alignment: .leading, spacing: 2) {
                    HStack { Text(income.title.isEmpty ? "収入" : income.title).font(.subheadline).lineLimit(1); Spacer(); Text("+¥\(income.amount)").font(.subheadline).bold().foregroundColor(appData.incomeColor) }
                    Text(dateString(income.date)).font(.caption2).foregroundColor(.secondary)
                    Text("収入・貯金").font(.caption2).foregroundColor(appData.incomeColor)
                }
            }
        }.padding(.vertical, 12).padding(.horizontal, 16).background(.thinMaterial).clipShape(RoundedRectangle(cornerRadius: 16)).shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
    }

    private var filteredItems: [HistoryItem] {
        let exps = appData.expenses.filter { e in
            if appData.historyFilter == .oshi && !e.isOshi { return false }
            if appData.historyFilter == .other && e.isOshi { return false }
            if !searchText.isEmpty, !(e.title + e.memo).lowercased().contains(searchText.lowercased()) { return false }
            if let id = selectedLabelID, e.labelTagID != id { return false }
            if let s = startDate, e.date < s.startOfDay(calendar) { return false }
            if let en = endDate, e.date > en.endOfDay(calendar) { return false }
            return true
        }.map { HistoryItem.expense($0) }
        
        let incs = appData.incomes.filter { i in
            if appData.historyFilter != .all { return false }
            if selectedLabelID != nil { return false }
            if !searchText.isEmpty, !(i.title + i.memo).lowercased().contains(searchText.lowercased()) { return false }
            if let s = startDate, i.date < s.startOfDay(calendar) { return false }
            if let en = endDate, i.date > en.endOfDay(calendar) { return false }
            return true
        }.map { HistoryItem.income($0) }
        
        return (exps + incs).sorted { $0.date > $1.date }
    }
    
    private var defaultStartDate: Date { appData.expenses.map(\.date).min() ?? calendar.date(byAdding: .month, value: -1, to: Date()) ?? Date() }
    private func delete(_ item: HistoryItem) {
        withAnimation {
            switch item {
            case .expense(let e): if let i = appData.expenses.firstIndex(where: {$0.id == e.id}) { appData.deleteExpenses(at: IndexSet(integer: i)) }
            case .income(let inc): if let i = appData.incomes.firstIndex(where: {$0.id == inc.id}) { appData.deleteIncomes(at: IndexSet(integer: i)) }
            }
        }
        HapticManager.shared.medium()
    }
    private func dateString(_ date: Date) -> String { let f = DateFormatter(); f.locale = Locale(identifier: "ja_JP"); f.dateFormat = "yyyy/MM/dd"; return f.string(from: date) }
    private func applyPreset(_ preset: PeriodPreset) {
        let now = Date()
        switch preset {
        case .none: break
        case .all: startDate = defaultStartDate; endDate = now
        case .thisMonth:
            let c = calendar.dateComponents([.year, .month], from: now)
            let s = calendar.date(from: c)!; let e = calendar.date(byAdding: DateComponents(month: 1, day: -1), to: s)!
            startDate = s; endDate = e
        case .lastMonth:
            let c = calendar.dateComponents([.year, .month], from: now)
            let s = calendar.date(byAdding: .month, value: -1, to: calendar.date(from: c)!)!
            let e = calendar.date(byAdding: DateComponents(month: 1, day: -1), to: s)!
            startDate = s; endDate = e
        case .threeMonths: endDate = now; startDate = calendar.date(byAdding: .month, value: -3, to: now)!
        }
        periodPreset = preset
        HapticManager.shared.light()
    }
}

private enum PeriodPreset: String, Identifiable { case none, thisMonth, lastMonth, threeMonths, all; var id: String { rawValue }; var title: String { switch self { case .thisMonth: return "今月"; case .lastMonth: return "先月"; case .threeMonths: return "3ヶ月"; case .all: return "全期間"; case .none: return "" } }; static let displayCases: [PeriodPreset] = [.thisMonth, .lastMonth, .threeMonths, .all] }
private extension Date { func startOfDay(_ cal: Calendar) -> Date { cal.startOfDay(for: self) }; func endOfDay(_ cal: Calendar) -> Date { let s = cal.startOfDay(for: self); return cal.date(byAdding: DateComponents(day: 1, second: -1), to: s) ?? self } }
