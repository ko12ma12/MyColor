import SwiftUI
import Charts

struct StatsTabView: View {
    @EnvironmentObject private var appData: AppData
    
    // 円グラフ用の現在月
    @State private var currentPieMonth: Date = Date()
    
    // 推移グラフ用の選択期間（初期値：月）
    @State private var selectedTrendScope: TrendScope = .month
    
    // 推移グラフのスクロール位置
    @State private var scrollPosition: Date = Date()
    
    // グラフのY軸（金額）の最大値を動的に管理
    @State private var dynamicMaxY: Int = 1000
    
    // 詳細表示用アイテム
    @State private var selectedTrendItem: TrendItem? = nil
    
    // グラフの選択状態
    @State private var rawSelection: Date? = nil

    var body: some View {
        NavigationStack {
            AppBackgroundView {
                VStack(spacing: 0) {
                    
                    // 1. 固定タイトルエリア
                    // 標準のLarge Titleの位置（上部に約30〜40ptの余白がある）に合わせる調整
                    HStack {
                        Text("統計")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                            .foregroundColor(.primary)
                        Spacer()
                    }
                    .padding(.horizontal)
                    .padding(.top, 40) // ←【修正】標準ナビゲーションバーの高さに合わせて余白を拡大
                    .padding(.bottom, 10)
                    
                    // 2. 広告エリア（タイトルの下）
                    ClosableBannerView()
                    
                    // 3. スクロールするコンテンツ
                    ScrollView {
                        VStack(spacing: 24) {
                            
                            // 円グラフセクション
                            PieChartSection(currentMonth: $currentPieMonth, appData: appData)
                                .background(.thinMaterial)
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                                .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 2)
                            
                            // 支出推移セクション
                            TrendChartSection(
                                scope: $selectedTrendScope,
                                scrollPosition: $scrollPosition,
                                dynamicMaxY: $dynamicMaxY,
                                rawSelection: $rawSelection,
                                appData: appData,
                                onSelect: { item in selectedTrendItem = item }
                            )
                            .background(.thinMaterial)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 2)
                            
                            Color.clear.frame(height: 50)
                        }
                        .padding()
                    }
                }
            }
            // 標準のナビゲーションバーを隠して、自作タイトルを表示
            .navigationBarHidden(true)
            
            .sheet(item: $selectedTrendItem) { item in
                TrendDetailSheet(item: item)
                    .environmentObject(appData)
                    .presentationDetents([.medium, .large])
            }
        }
        .environment(\.locale, Locale(identifier: "ja_JP"))
        .onAppear {
            scrollPosition = Calendar.current.date(byAdding: .day, value: -2, to: Date()) ?? Date()
        }
    }
}

// MARK: - 1. Pie Chart Section
struct PieChartSection: View {
    @Binding var currentMonth: Date
    @ObservedObject var appData: AppData
    
    private let monthList: [Date] = {
        let calendar = Calendar.current
        guard let startDate = calendar.date(from: DateComponents(year: 2020, month: 1)),
              let endDate = calendar.date(from: DateComponents(year: 2030, month: 12)) else { return [] }
        var dates: [Date] = []
        var date = startDate
        while date <= endDate {
            dates.append(date)
            date = calendar.date(byAdding: .month, value: 1, to: date) ?? date
        }
        return dates
    }()
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("カテゴリ別支出")
                    .font(.headline)
                Spacer()
                Text(monthTitle(for: currentMonth))
                    .font(.callout.bold())
                    .foregroundColor(.secondary)
            }
            .padding()
            
            Divider()
            
            TabView(selection: $currentMonth) {
                ForEach(monthList, id: \.self) { month in
                    PieChartView(month: month, appData: appData)
                        .tag(month)
                        .padding(.vertical)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(height: 500)
            .onChange(of: currentMonth) {
                HapticManager.shared.selection()
            }
        }
        .onAppear {
            let components = Calendar.current.dateComponents([.year, .month], from: Date())
            if let start = Calendar.current.date(from: components) {
                currentMonth = start
            }
        }
    }
    
    private func monthTitle(for date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ja_JP")
        f.dateFormat = "yyyy年M月"
        return f.string(from: date)
    }
}

struct PieChartView: View {
    let month: Date
    @ObservedObject var appData: AppData
    @State private var selectedSliceID: UUID? = nil
    
    var body: some View {
        let interval = getMonthInterval(for: month)
        let items = appData.totalPerLabel(in: interval)
        let slices = items.map { PieSlice(label: $0.0, value: $0.1) }.sorted { $0.value > $1.value }
        let total = slices.reduce(0) { $0 + $1.value }
        
        if slices.isEmpty {
            VStack {
                Spacer()
                Text("データがありません")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Spacer()
            }
        } else {
            VStack(spacing: 24) {
                ZStack {
                    Chart(slices) { slice in
                        let isSelected = selectedSliceID == slice.id
                        SectorMark(
                            angle: .value("金額", slice.value),
                            innerRadius: .ratio(0.6),
                            outerRadius: isSelected ? .ratio(1.05) : .ratio(1.0),
                            angularInset: 1.5
                        )
                        // 円グラフの色
                        .foregroundStyle(slice.label.color.gradient)
                        .shadow(
                            color: slice.label.color.opacity(0.3),
                            radius: isSelected ? 5 : 2
                        )
                        // ★ セクターの上に絵文字を載せる部分
                        .annotation(position: .overlay) {
                            Text(slice.label.emoji)
                                .font(.title3)
                        }
                    }
                    .chartOverlay { proxy in
                        GeometryReader { _ in
                            Rectangle()
                                .fill(.clear)
                                .contentShape(Rectangle())
                                .onTapGesture { location in
                                    if let _ = proxy.value(at: location, as: (Double, Double).self) {
                                        withAnimation {
                                            if selectedSliceID != nil {
                                                selectedSliceID = nil
                                            } else if !slices.isEmpty {
                                                selectedSliceID = slices.first?.id
                                            }
                                        }
                                    }
                                }
                        }
                    }
                    .frame(height: 220)
                    
                    VStack(spacing: 2) {
                        Text("合計")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("¥\(total)")
                            .font(.headline)
                            .fontWeight(.bold)
                    }
                }
                
                // 下部リスト：色とカテゴリ名をマッチさせる
                VStack(spacing: 0) {
                    ForEach(slices) { slice in
                        let percentage = total > 0
                            ? Int(Double(slice.value) / Double(total) * 100)
                            : 0
                        
                        HStack {
                            // 円グラフと同じ色のインジケーター
                            Circle()
                                .fill(slice.label.color)
                                .frame(width: 10, height: 10)
                            
                            Text(slice.label.emoji)
                                .font(.title3)
                                .frame(width: 30)
                            
                            Text(slice.label.name)
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .foregroundColor(.primary)
                            
                            Spacer()
                            
                            VStack(alignment: .trailing, spacing: 0) {
                                Text("¥\(slice.value)")
                                    .font(.subheadline.bold())
                                    .monospacedDigit()
                                    .foregroundColor(.primary)
                                Text("\(percentage)%")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding(.vertical, 8)
                        .padding(.horizontal, 4)
                        
                        if slice.id != slices.last?.id {
                            Divider()
                        }
                    }
                }
                .padding(.horizontal)
            }
        }
    }
    
    private func getMonthInterval(for date: Date) -> DateInterval {
        let calendar = Calendar.current
        let start = calendar.date(
            from: calendar.dateComponents([.year, .month], from: date)
        )!
        let end = calendar.date(byAdding: .month, value: 1, to: start)!
        return DateInterval(start: start, end: end)
    }
}

// MARK: - 2. Trend Chart Section
enum TrendScope: String, CaseIterable, Identifiable {
    case week = "週"
    case month = "月"
    case sixMonths = "6ヶ月"
    case year = "年"
    var id: String { rawValue }
    
    var visibleDuration: TimeInterval {
        switch self {
        case .week: return 7 * 86400
        case .month: return 30 * 86400
        case .sixMonths: return 180 * 86400
        case .year: return 365 * 86400
        }
    }
    
    var unit: Calendar.Component {
        switch self {
        case .week, .month: return .day
        case .sixMonths, .year: return .month
        }
    }
}

struct TrendItem: Identifiable {
    var id: Date { date }
    let date: Date
    let amount: Int
    let scope: TrendScope
}

struct TrendChartSection: View {
    @Binding var scope: TrendScope
    @Binding var scrollPosition: Date
    @Binding var dynamicMaxY: Int
    @Binding var rawSelection: Date?
    @ObservedObject var appData: AppData
    
    @State private var selectedItem: TrendItem?
    
    // ★データをViewの再描画ごとに計算せず、キャッシュする
    @State private var cachedData: [TrendItem] = []
    
    let onSelect: (TrendItem) -> Void
    
    var body: some View {
        let average = calculateAverage(data: cachedData)
        let firstDate = cachedData.first?.date ?? Date()
        let lastDate = cachedData.last?.date ?? Date()
        let totalDomain = firstDate...lastDate
        
        return VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "chart.xyaxis.line").foregroundColor(.accentColor)
                Text("支出推移").font(.headline)
                Spacer()
            }
            
            Picker("期間", selection: $scope) {
                ForEach(TrendScope.allCases) { s in Text(s.rawValue).tag(s) }
            }
            .pickerStyle(.segmented)
            .onChange(of: scope) {
                withAnimation {
                    scrollPosition = Date()
                    rawSelection = nil
                    selectedItem = nil
                    updateData() // 期間変更時にデータを再生成
                }
            }
            
            VStack(alignment: .leading, spacing: 4) {
                if let selected = selectedItem {
                    Text(dateLabel(for: selected.date)).font(.caption).foregroundColor(.secondary)
                    Text("¥\(selected.amount)").font(.title3).fontWeight(.bold).foregroundColor(.primary)
                } else {
                    Text(getDateLabel()).font(.caption).foregroundColor(.secondary)
                    Text("平均: ¥\(average)").font(.title3).fontWeight(.bold).foregroundColor(.primary)
                }
            }
            .frame(height: 44, alignment: .leading)
            
            // ★キャッシュされたデータを使用（高速化）
            Chart(cachedData) { item in
                BarMark(
                    x: .value("日付", item.date, unit: scope.unit),
                    y: .value("支出", item.amount)
                )
                .foregroundStyle(isItemSelected(item) ? Color.orange.gradient : Color.accentColor.gradient)
                .cornerRadius(4)
                
                if let selected = selectedItem, selected.id == item.id {
                    RuleMark(x: .value("Selected", selected.date, unit: scope.unit))
                        .foregroundStyle(Color.gray.opacity(0.3))
                        .offset(yStart: -10)
                        .zIndex(-1)
                }
            }
            .chartScrollableAxes(.horizontal)
            .chartXVisibleDomain(length: scope.visibleDuration)
            .chartScrollPosition(x: $scrollPosition)
            .chartXScale(domain: totalDomain)
            
            // スナップ挙動
            .chartScrollTargetBehavior(
                .valueAligned(
                    unit: (scope == .sixMonths || scope == .year) ? 2592000 : 86400,
                    majorAlignment: .page
                )
            )
            
            .chartYScale(domain: 0...dynamicMaxY)
            // Y軸のアニメーションは負荷軽減のため削除、または控えめに
            // .animation(.spring(...)) ← 削除して高速化
            
            .chartXAxis {
                AxisMarks(values: .stride(by: xAxisStride.0, count: xAxisStride.1)) { value in
                    if let date = value.as(Date.self) {
                        AxisGridLine()
                        AxisTick()
                        AxisValueLabel {
                            Text(xAxisLabelText(for: date)).font(.caption2)
                        }
                    }
                }
            }
            // スクロール中はY軸の計算だけ行う（データ生成はしない）
            .onChange(of: scrollPosition) {
                updateMaxY(data: cachedData)
            }
            .chartXSelection(value: $rawSelection)
            .onChange(of: rawSelection) {
                if let date = rawSelection, let item = findNearestItem(date: date, in: cachedData) {
                    if selectedItem?.id != item.id {
                        HapticManager.shared.light()
                    }
                    selectedItem = item
                } else {
                    selectedItem = nil
                }
            }
            .frame(height: 220)
        }
        .padding()
        .onAppear {
            updateData() // 初回表示時に計算
        }
        // データ更新検知
        .onChange(of: appData.expenses.count) { updateData() }
    }
    
    // ★高速化：データ生成ロジックの最適化
    private func updateData() {
        // メインスレッドをブロックしないよう非同期にする手もありますが、
        // データ量を減らすアプローチで対応します。
        cachedData = makeLongTermData()
        updateMaxY(data: cachedData)
    }
    
    private func makeLongTermData() -> [TrendItem] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        
        // ★最適化：スコープに応じて生成するデータ期間を変える
        // 日次データ（週/月）はデータ量が多いので「前後1年」に絞る（730件程度なら余裕）
        // 月次データ（6ヶ月/年）は軽いので「前後10年」にする
        let yearRange = (scope.unit == .day) ? 1 : 10
        
        guard let start = calendar.date(byAdding: .year, value: -yearRange, to: today),
              let end = calendar.date(byAdding: .year, value: yearRange, to: today) else { return [] }
        
        var items: [TrendItem] = []
        var current = start
        
        while current <= end {
            let next: Date
            if scope.unit == .day {
                next = calendar.date(byAdding: .day, value: 1, to: current)!
            } else {
                next = calendar.date(byAdding: .month, value: 1, to: current)!
            }
            
            let amount = appData.totalAmount(from: current, to: next)
            items.append(TrendItem(date: current, amount: amount, scope: scope))
            current = next
        }
        return items
    }
    
    private func updateMaxY(data: [TrendItem]) {
        let start = scrollPosition
        let end = start.addingTimeInterval(scope.visibleDuration)
        // フィルタリング範囲を狭めて計算負荷を下げる
        let visibleItems = data.filter { $0.date >= start && $0.date <= end }
        let maxAmount = visibleItems.map { $0.amount }.max() ?? 1000
        let newMax = max(1000, Int(Double(maxAmount) * 1.2))
        
        if abs(dynamicMaxY - newMax) > 100 {
            dynamicMaxY = newMax
        }
    }
    
    private func calculateAverage(data: [TrendItem]) -> Int {
        let total = data.reduce(0) { $0 + $1.amount }
        return data.isEmpty ? 0 : total / data.count
    }
    
    private func getDateLabel() -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "ja_JP")
        f.dateFormat = "yyyy/MM/dd"
        
        let start = scrollPosition
        let end = start.addingTimeInterval(scope.visibleDuration - 86400)
        
        return "\(f.string(from: start)) 〜 \(f.string(from: end))"
    }
    
    private func dateLabel(for date: Date) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "ja_JP")
        f.dateFormat = (scope == .week || scope == .month) ? "yyyy年M月d日" : "yyyy年M月"
        return f.string(from: date)
    }
    
    private var xAxisStride: (Calendar.Component, Int) {
        switch scope {
        case .week: return (.day, 1)
        case .month: return (.day, 7)
        case .sixMonths: return (.month, 1)
        case .year: return (.month, 2)
        }
    }
    
    private func xAxisLabelText(for date: Date) -> String {
        let calendar = Calendar.current
        let day = calendar.component(.day, from: date)
        let month = calendar.component(.month, from: date)
        let weekday = calendar.component(.weekday, from: date)
        let weekSymbols = ["日", "月", "火", "水", "木", "金", "土"]
        
        switch scope {
        case .week: return weekSymbols[weekday-1]
        case .month: return "\(day)日"
        case .sixMonths: return "\(month)月"
        case .year: return "\(month)月"
        }
    }
    
    private func isItemSelected(_ item: TrendItem) -> Bool {
        return selectedItem?.id == item.id
    }
    
    private func findNearestItem(date: Date, in data: [TrendItem]) -> TrendItem? {
        return data.min(by: { abs($0.date.timeIntervalSince(date)) < abs($1.date.timeIntervalSince(date)) })
    }
}

// MARK: - Trend Detail Sheet
struct TrendDetailSheet: View {
    let item: TrendItem
    @EnvironmentObject var appData: AppData
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            List {
                Section(header: Text("詳細: \(dateLabel(for: item))")) {
                    if expenses.isEmpty {
                        Text("記録なし").foregroundColor(.secondary)
                    } else {
                        ForEach(expenses) { expense in
                            HStack {
                                if let label = appData.labels.first(where: { $0.id == expense.labelTagID }) {
                                    Text(label.emoji)
                                }
                                VStack(alignment: .leading) {
                                    Text(expense.title).font(.body)
                                    Text(dateString(expense.date)).font(.caption).foregroundColor(.secondary)
                                }
                                Spacer()
                                Text("¥\(expense.amount)").bold()
                            }
                        }
                    }
                }
                Section {
                    HStack {
                        Text("合計")
                        Spacer()
                        Text("¥\(expenses.reduce(0){ $0 + $1.amount })").bold().foregroundColor(.red)
                    }
                }
            }
            .navigationTitle("詳細")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("閉じる") { dismiss() } }
            }
        }
    }
    
    private var expenses: [Expense] {
        let calendar = Calendar.current
        let start = item.date
        let end = (item.scope.unit == .day)
            ? calendar.date(byAdding: .day, value: 1, to: start)!
            : calendar.date(byAdding: .month, value: 1, to: start)!
        return appData.expenses.filter { $0.date >= start && $0.date < end }
    }
    private func dateLabel(for item: TrendItem) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "ja_JP")
        f.dateFormat = (item.scope.unit == .day) ? "yyyy年M月d日" : "yyyy年M月"
        return f.string(from: item.date)
    }
    private func dateString(_ date: Date) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "ja_JP"); f.dateFormat = "M/d HH:mm"
        return f.string(from: date)
    }
}

struct PieSlice: Identifiable {
    let id = UUID()
    let label: LabelTag
    let value: Int
}
