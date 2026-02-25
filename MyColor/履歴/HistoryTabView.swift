import SwiftUI

// MARK: - 履歴アイテム定義
enum HistoryItem: Identifiable {
    case expense(Expense)
    case income(Income)
    case event(OshiEvent)
    
    var id: UUID {
        switch self {
        case .expense(let e): return e.id
        case .income(let i): return i.id
        case .event(let ev): return ev.id
        }
    }
    
    var date: Date {
        switch self {
        case .expense(let e): return e.date
        case .income(let i): return i.date
        case .event(let ev): return ev.date
        }
    }
}

// MARK: - メインビュー
struct HistoryTabView: View {
    @EnvironmentObject private var appData: AppData
    
    // フィルタリング用State
    @State private var searchKeyword: String = ""
    @State private var startDate: Date = Date()
    @State private var endDate: Date = Date()
    @State private var selectedLabelID: UUID? = nil
    
    enum PeriodPreset: String, CaseIterable, Identifiable {
        case thisMonth = "今月"
        case threeMonths = "3ヶ月"
        case oneYear = "1年"
        case all = "全期間"
        var id: String { rawValue }
    }
    
    @State private var selectedPreset: PeriodPreset? = .thisMonth
    @State private var isShowingFilterSheet = false
    @State private var activeSheet: SheetType? = nil
    
    private enum SheetType: Identifiable {
        case editExpense(Expense)
        case editIncome(Income)
        case editEvent(OshiEvent)
        
        var id: String {
            switch self {
            case .editExpense(let e): return "exp_\(e.id)"
            case .editIncome(let i): return "inc_\(i.id)"
            case .editEvent(let ev): return "evt_\(ev.id)"
            }
        }
    }

    var body: some View {
        NavigationStack {
            AppBackgroundView {
                VStack(spacing: 0) {
                    headerTitle
                    ClosableBannerView()
                    
                    // 検索バーとフィルタボタン
                    searchAndFilterBar.padding(.bottom, 8)
                    
                    // ★ List構成（スワイプ削除対応）
                    List {
                        // ヘッダー要素（チップとサマリー）
                        Group {
                            activeFiltersView
                                .listRowInsets(EdgeInsets())
                                .listRowBackground(Color.clear)
                                .listRowSeparator(.hidden)
                            
                            summaryCard
                                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                                .listRowBackground(Color.clear)
                                .listRowSeparator(.hidden)
                        }
                        
                        // 履歴リスト本体
                        let items = filteredItems
                        if items.isEmpty {
                            Text("該当する記録がありません")
                                .foregroundColor(.secondary)
                                .frame(maxWidth: .infinity, alignment: .center)
                                .listRowBackground(Color.clear)
                                .listRowSeparator(.hidden)
                                .padding(.top, 40)
                        } else {
                            ForEach(items) { item in
                                Button {
                                    switch item {
                                    case .expense(let e): activeSheet = .editExpense(e)
                                    case .income(let i): activeSheet = .editIncome(i)
                                    case .event(let ev): activeSheet = .editEvent(ev)
                                    }
                                } label: {
                                    HistoryRow(item: item, appData: appData)
                                }
                                .listRowBackground(Color.clear)
                                .listRowSeparator(.hidden)
                                .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                                // ★ スワイプ削除
                                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                    Button(role: .destructive) {
                                        deleteItem(item)
                                    } label: {
                                        Label("削除", systemImage: "trash")
                                    }
                                }
                            }
                        }
                        
                        // 下部余白
                        Color.clear.frame(height: 50)
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                }
            }
            .navigationBarHidden(true)
            .sheet(item: $activeSheet) { type in
                switch type {
                case .editExpense(let e): EditExpenseView(expense: e).environmentObject(appData)
                case .editIncome(let i): EditIncomeSheet(income: i).environmentObject(appData)
                case .editEvent(let ev): OshiEventEditView(event: ev).environmentObject(appData)
                }
            }
            .sheet(isPresented: $isShowingFilterSheet) {
                FilterSettingSheet(
                    selectedPreset: $selectedPreset,
                    startDate: $startDate,
                    endDate: $endDate,
                    selectedLabelID: $selectedLabelID,
                    historyFilter: $appData.historyFilter
                )
                .environmentObject(appData)
                .presentationDetents([.medium, .large])
            }
        }
        .environment(\.locale, Locale(identifier: "ja_JP"))
        .onAppear {
            if selectedPreset == .thisMonth { setPeriod(.thisMonth) }
        }
    }
    
    // MARK: - 削除処理
    private func deleteItem(_ item: HistoryItem) {
        withAnimation {
            switch item {
            case .expense(let e):
                if let idx = appData.expenses.firstIndex(where: {$0.id == e.id}) {
                    appData.deleteExpenses(at: IndexSet(integer: idx))
                }
            case .income(let i):
                if let idx = appData.incomes.firstIndex(where: {$0.id == i.id}) {
                    appData.deleteIncomes(at: IndexSet(integer: idx))
                }
            case .event(let ev):
                appData.deleteEvent(ev)
            }
        }
    }
    
    // MARK: - UI Components
    private var headerTitle: some View {
        HStack {
            Text("履歴")
                .font(.largeTitle)
                .fontWeight(.bold)
                .foregroundColor(appData.theme.primaryColor)
            Spacer()
        }
        .padding(.horizontal)
        .padding(.top, 40)
        .padding(.bottom, 10)
    }
    
    private var searchAndFilterBar: some View {
        HStack(spacing: 12) {
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
                TextField("タイトル・メモで検索", text: $searchKeyword)
                if !searchKeyword.isEmpty {
                    Button { searchKeyword = "" } label: {
                        Image(systemName: "xmark.circle.fill").foregroundColor(.secondary)
                    }
                }
            }
            .padding(10)
            .background(.thinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 10))
            
            Button {
                isShowingFilterSheet = true
                HapticManager.shared.light()
            } label: {
                Image(systemName: "line.3.horizontal.decrease.circle.fill")
                    .font(.system(size: 28))
                    .foregroundColor(.accentColor)
                    .background(Color.white.opacity(0.8))
                    .clipShape(Circle())
            }
        }
        .padding(.horizontal)
    }
    
    private var activeFiltersView: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ChipView(icon: "calendar", text: dateRangeString())
                
                if appData.historyFilter != .all {
                    ChipView(icon: "funnel.fill", text: appData.historyFilter.rawValue, color: .pink)
                }
                
                if let labelID = selectedLabelID, let label = appData.labels.first(where: { $0.id == labelID }) {
                    ChipView(icon: nil, emoji: label.emoji, text: label.name, color: Color(hex: label.colorHex) ?? .blue)
                }
                
                if !searchKeyword.isEmpty {
                    ChipView(icon: "magnifyingglass", text: searchKeyword, color: .orange)
                }
            }
            .padding(.horizontal)
        }
    }
    
    private var summaryCard: some View {
        let items = filteredItems
        // 収支計算にはイベント予算を含めないのが一般的
        let totalIncome = items.reduce(0) { sum, item in
            if case .income(let i) = item { return sum + i.amount }
            return sum
        }
        let totalExpense = items.reduce(0) { sum, item in
            if case .expense(let e) = item { return sum + e.amount }
            return sum
        }
        let balance = totalIncome - totalExpense
        
        return HStack {
            VStack(alignment: .leading) {
                Text("収入").font(.caption).foregroundColor(.secondary)
                Text("+ \(totalIncome)").font(.headline).foregroundColor(appData.incomeColor)
            }
            Spacer()
            VStack(alignment: .leading) {
                Text("支出").font(.caption).foregroundColor(.secondary)
                Text("- \(totalExpense)").font(.headline).foregroundColor(.red)
            }
            Spacer()
            VStack(alignment: .trailing) {
                Text("収支差額").font(.caption).foregroundColor(.secondary)
                Text("\(balance > 0 ? "+" : "")\(balance)")
                    .font(.headline)
                    .foregroundColor(balance >= 0 ? .primary : .red)
            }
        }
        .padding()
        .background(.thinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
    
    // MARK: - Logic
    private var filteredItems: [HistoryItem] {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: startDate)
        let end = calendar.date(bySettingHour: 23, minute: 59, second: 59, of: endDate) ?? endDate
        
        var expenses: [HistoryItem] = []
        if appData.historyFilter != .event {
            expenses = appData.expenses.filter { e in
                guard e.date >= start && e.date <= end else { return false }
                if appData.historyFilter == .oshi && !e.isOshi { return false }
                if appData.historyFilter == .other && e.isOshi { return false }
                if let t = selectedLabelID, e.labelTagID != t { return false }
                if !searchKeyword.isEmpty {
                    if !(e.title + e.memo).lowercased().contains(searchKeyword.lowercased()) { return false }
                }
                return true
            }.map { HistoryItem.expense($0) }
        }
        
        var incomes: [HistoryItem] = []
        if selectedLabelID == nil && (appData.historyFilter == .all || appData.historyFilter == .other) {
            incomes = appData.incomes.filter { i in
                guard i.date >= start && i.date <= end else { return false }
                if !searchKeyword.isEmpty {
                    if !(i.title + i.memo).lowercased().contains(searchKeyword.lowercased()) { return false }
                }
                return true
            }.map { HistoryItem.income($0) }
        }
        
        var events: [HistoryItem] = []
        if selectedLabelID == nil && (appData.historyFilter == .all || appData.historyFilter == .oshi || appData.historyFilter == .event) {
            events = appData.events.filter { ev in
                guard ev.date >= start && ev.date <= end else { return false }
                if !searchKeyword.isEmpty {
                    if !(ev.title + ev.memo).lowercased().contains(searchKeyword.lowercased()) { return false }
                }
                return true
            }.map { HistoryItem.event($0) }
        }
        
        return (expenses + incomes + events).sorted { $0.date > $1.date }
    }
    
    private func setPeriod(_ preset: PeriodPreset) {
        let calendar = Calendar.current
        let today = Date()
        
        switch preset {
        case .thisMonth:
            if let start = calendar.date(from: calendar.dateComponents([.year, .month], from: today)) {
                startDate = start
                endDate = calendar.date(byAdding: .month, value: 1, to: start)?.addingTimeInterval(-1) ?? today
            }
        case .threeMonths:
            startDate = calendar.date(byAdding: .month, value: -3, to: today) ?? today
            endDate = today
        case .oneYear:
            startDate = calendar.date(byAdding: .year, value: -1, to: today) ?? today
            endDate = today
        case .all:
            startDate = calendar.date(from: DateComponents(year: 2020, month: 1, day: 1)) ?? today
            endDate = calendar.date(from: DateComponents(year: 2030, month: 12, day: 31)) ?? today
        }
    }
    
    private func dateRangeString() -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ja_JP")
        f.dateFormat = "yyyy/M/d"
        return "\(f.string(from: startDate))〜\(f.string(from: endDate))"
    }
}

// MARK: - Subviews (Helper Views)

struct ChipView: View {
    var icon: String? = nil
    var emoji: String? = nil
    let text: String
    var color: Color = .accentColor
    
    var body: some View {
        HStack(spacing: 4) {
            if let icon = icon { Image(systemName: icon) }
            if let emoji = emoji { Text(emoji) }
            Text(text)
        }
        .font(.caption.bold())
        .foregroundColor(.white)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(color)
        .clipShape(Capsule())
    }
}

struct FilterSettingSheet: View {
    @Binding var selectedPreset: HistoryTabView.PeriodPreset?
    @Binding var startDate: Date
    @Binding var endDate: Date
    @Binding var selectedLabelID: UUID?
    @Binding var historyFilter: HistoryFilterType
    @EnvironmentObject var appData: AppData
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            Form {
                Section("表示モード") {
                    Picker("モード", selection: $historyFilter) {
                        ForEach(HistoryFilterType.allCases) { type in
                            Text(type.rawValue).tag(type)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                
                Section("期間") {
                    Picker("プリセット", selection: $selectedPreset) {
                        ForEach(HistoryTabView.PeriodPreset.allCases) { preset in
                            Text(preset.rawValue).tag(preset as HistoryTabView.PeriodPreset?)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: selectedPreset) { _, newValue in
                        if let preset = newValue {
                            updateDateRange(preset: preset)
                        }
                    }
                    
                    DatePicker("開始日", selection: $startDate, displayedComponents: .date)
                        .onChange(of: startDate) { _, _ in selectedPreset = nil }
                    DatePicker("終了日", selection: $endDate, displayedComponents: .date)
                        .onChange(of: endDate) { _, _ in selectedPreset = nil }
                }
                
                Section("カテゴリ (支出のみ)") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack {
                            Button {
                                selectedLabelID = nil
                            } label: {
                                Text("すべて")
                                    .font(.caption.bold())
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(selectedLabelID == nil ? Color.accentColor : Color.secondary.opacity(0.1))
                                    .foregroundColor(selectedLabelID == nil ? .white : .primary)
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                            
                            ForEach(appData.labels) { label in
                                let isSelected = selectedLabelID == label.id
                                Button {
                                    selectedLabelID = label.id
                                } label: {
                                    HStack {
                                        Text(label.emoji)
                                        Text(label.name)
                                    }
                                    .font(.caption.bold())
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(isSelected ? Color(hex: label.colorHex) : Color.secondary.opacity(0.1))
                                    .foregroundColor(isSelected ? .white : .primary)
                                    .clipShape(Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
                
                Section {
                    Button("完了") { dismiss() }
                        .frame(maxWidth: .infinity)
                        .fontWeight(.bold)
                }
            }
            .navigationTitle("絞り込み")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
    
    private func updateDateRange(preset: HistoryTabView.PeriodPreset) {
        let calendar = Calendar.current
        let today = Date()
        switch preset {
        case .thisMonth:
            if let start = calendar.date(from: calendar.dateComponents([.year, .month], from: today)) {
                startDate = start
                endDate = calendar.date(byAdding: .month, value: 1, to: start)?.addingTimeInterval(-1) ?? today
            }
        case .threeMonths:
            startDate = calendar.date(byAdding: .month, value: -3, to: today) ?? today
            endDate = today
        case .oneYear:
            startDate = calendar.date(byAdding: .year, value: -1, to: today) ?? today
            endDate = today
        case .all:
            startDate = calendar.date(from: DateComponents(year: 2020, month: 1, day: 1)) ?? today
            endDate = calendar.date(from: DateComponents(year: 2030, month: 12, day: 31)) ?? today
        }
    }
}

struct HistoryRow: View {
    let item: HistoryItem
    @ObservedObject var appData: AppData
    
    var body: some View {
        HStack(spacing: 16) {
            // アイコン or 写真
            Group {
                switch item {
                case .expense(let e):
                    if let imageFile = e.imageFileName,
                       let image = appData.loadExpenseImage(fileName: imageFile) {
                        Image(uiImage: image).resizable().scaledToFill()
                    } else {
                        if let label = appData.labels.first(where: { $0.id == e.labelTagID }) {
                            Text(label.emoji).font(.title2)
                        } else { Text("💸").font(.title2) }
                    }
                case .income(let i):
                    if let imageFile = i.imageFileName,
                       let image = appData.loadIncomeImage(fileName: imageFile) {
                        Image(uiImage: image).resizable().scaledToFill()
                    } else {
                        Text(appData.incomeEmoji).font(.title2)
                    }
                case .event(let ev):
                    if let imageFile = ev.imageFileName,
                       let image = appData.loadEventImage(fileName: imageFile) {
                        Image(uiImage: image).resizable().scaledToFill()
                    } else {
                        Image(systemName: ev.icon)
                            .font(.title2)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(Color.pink.opacity(0.8))
                    }
                }
            }
            .frame(width: 50, height: 50)
            .background(Color.secondary.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            
            // テキスト
            VStack(alignment: .leading, spacing: 4) {
                switch item {
                case .expense(let e):
                    Text(e.title.isEmpty ? (appData.labels.first(where: {$0.id == e.labelTagID})?.name ?? "未分類") : e.title)
                        .font(.body).foregroundColor(.primary).lineLimit(1)
                    Text(dateString(e.date)).font(.caption).foregroundColor(.secondary)
                case .income(let i):
                    Text(i.title.isEmpty ? "収入" : i.title)
                        .font(.body).foregroundColor(.primary).lineLimit(1)
                    Text(dateString(i.date)).font(.caption).foregroundColor(.secondary)
                case .event(let ev):
                    Text(ev.title)
                        .font(.body).fontWeight(.bold).foregroundColor(.primary).lineLimit(1)
                    Text(dateString(ev.date) + " (イベント)").font(.caption).foregroundColor(.pink)
                }
            }
            
            Spacer()
            
            // 金額
            switch item {
            case .expense(let e):
                Text("- ¥\(e.amount)").font(.headline).foregroundColor(.primary)
            case .income(let i):
                Text("+ ¥\(i.amount)").font(.headline).foregroundColor(appData.incomeColor)
            case .event(let ev):
                if let b = ev.budget {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("予算 ¥\(b)").font(.subheadline).foregroundColor(.secondary)
                    }
                } else {
                    Text("---").foregroundColor(.secondary)
                }
            }
        }
        .padding()
        .background(.thinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
    }
    
    private func dateString(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ja_JP")
        f.dateFormat = "yyyy/MM/dd"
        return f.string(from: date)
    }
}
