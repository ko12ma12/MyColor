import SwiftUI
import Charts

// Helper Models
struct PieSlice: Identifiable {
    let id = UUID()
    let label: LabelTag
    let value: Int
}

struct StatsTabView: View {
    @EnvironmentObject private var appData: AppData
    
    var body: some View {
        NavigationStack {
            AppBackgroundView {
                ScrollView {
                    VStack(spacing: 24) {
                        ClosableBannerView().padding(.bottom, 8)
                        RichPieChartSection()
                            .background(.ultraThinMaterial).clipShape(RoundedRectangle(cornerRadius: 20)).shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
                        HealthStyleTrendSection()
                            .background(.ultraThinMaterial).clipShape(RoundedRectangle(cornerRadius: 20)).shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
                        Color.clear.frame(height: 50)
                    }.padding()
                }.scrollContentBackground(.hidden).background(Color.clear)
            }.navigationTitle("統計")
        }.environment(\.locale, Locale(identifier: "ja_JP"))
    }
}

// RichPieChartSection (変更なし、省略可だが念のため記載)
struct RichPieChartSection: View {
    @EnvironmentObject var appData: AppData
    @State private var currentPageIndex: Int = 24
    private let monthOffsets = Array(-24...24); private let calendar = Calendar.current
    var body: some View {
        VStack(spacing: 0) {
            let date = calendar.date(byAdding: .month, value: monthOffsets[currentPageIndex], to: Date()) ?? Date()
            HStack { Text(dateString(date)).font(.headline).foregroundColor(.primary); Spacer(); HStack(spacing: 20) { Button { withAnimation { currentPageIndex = max(0, currentPageIndex - 1) } } label: { Image(systemName: "chevron.left").bold() }; Button { withAnimation { currentPageIndex = 24 } } label: { Text("今月").font(.caption).bold() }; Button { withAnimation { currentPageIndex = min(monthOffsets.count - 1, currentPageIndex + 1) } } label: { Image(systemName: "chevron.right").bold() } }.foregroundColor(.accentColor) }.padding()
            TabView(selection: $currentPageIndex) { ForEach(monthOffsets.indices, id: \.self) { index in RichPieChartContent(interval: getMonthInterval(offset: monthOffsets[index])).tag(index) } }.tabViewStyle(.page(indexDisplayMode: .never)).frame(minHeight: 450)
        }
    }
    private func dateString(_ d: Date) -> String { let f = DateFormatter(); f.locale = Locale(identifier: "ja_JP"); f.dateFormat = "yyyy年M月"; return f.string(from: d) }
    private func getMonthInterval(offset: Int) -> DateInterval { let base = calendar.date(from: calendar.dateComponents([.year, .month], from: Date()))!; let start = calendar.date(byAdding: .month, value: offset, to: base)!; let end = calendar.date(byAdding: .month, value: 1, to: start)!; return DateInterval(start: start, end: end) }
}

struct RichPieChartContent: View {
    @EnvironmentObject var appData: AppData
    let interval: DateInterval
    var body: some View {
        let items = appData.totalPerLabel(in: interval); let total = items.reduce(0) { $0 + $1.1 }
        let slices = items.map { PieSlice(label: $0.0, value: $0.1) }.sorted { $0.value > $1.value }
        if slices.isEmpty { VStack { Spacer(); Text("データなし").foregroundColor(.secondary); Spacer() } }
        else {
            VStack(spacing: 24) {
                ZStack {
                    Chart(slices) { slice in SectorMark(angle: .value("金額", slice.value), innerRadius: .ratio(0.6), angularInset: 1.5).foregroundStyle(slice.label.color)
                        // ✅ 修正: angle -> _ (警告解消)
                        .annotation(position: .overlay) { if Double(slice.value)/Double(total) > 0.05 { Text(slice.label.emoji).font(.title2) } }
                    }
                    VStack(spacing: 2) { Text("合計").font(.caption).foregroundColor(.secondary); Text("¥\(total)").font(.title2.bold().monospacedDigit()).foregroundColor(.primary) }
                }.frame(height: 220).padding(.top, 10)
                VStack(spacing: 0) { ForEach(slices) { slice in HStack { Text(slice.label.emoji); Text(slice.label.name).font(.subheadline).foregroundColor(.primary).fixedSize(horizontal: true, vertical: false); Spacer(); Text("¥\(slice.value)").font(.subheadline.bold().monospacedDigit()).foregroundColor(.primary); Text("(\(Int(Double(slice.value)/Double(total)*100))%)").font(.caption).foregroundColor(.secondary).frame(width: 45, alignment: .trailing) }.padding(.vertical, 12).padding(.horizontal, 4); if slice.id != slices.last?.id { Divider() } } }.padding(.horizontal); Spacer(minLength: 0)
            }
        }
    }
}

// MARK: - 2. ヘルスケア風 推移グラフ (修正版)
struct HealthStyleTrendSection: View {
    @EnvironmentObject var appData: AppData
    enum TimeRange: String, CaseIterable, Identifiable { case week="週", month="月", sixMonths="6ヶ月", year="年"; var id: String { rawValue } }
    @State private var selectedRange: TimeRange = .week
    @State private var scrollPosition: Date = Date()
    @State private var selectedDate: Date?
    @State private var selectedValue: Int?
    private let calendar = Calendar.current
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 12) {
                HStack { Image(systemName: "chart.bar.xaxis").foregroundColor(.accentColor); Text("支出推移").font(.headline); Spacer() }
                Picker("期間", selection: $selectedRange) { ForEach(TimeRange.allCases) { range in Text(range.rawValue).tag(range) } }.pickerStyle(.segmented).onChange(of: selectedRange) { _, _ in adjustScrollToToday(); HapticManager.shared.light() }
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        if let selDate = selectedDate, let selVal = selectedValue {
                            Text(formatDateForHeader(selDate)).font(.caption).foregroundColor(.secondary)
                            Text("¥\(selVal)").font(.title2.bold().monospacedDigit()).foregroundColor(.primary)
                        } else {
                            Text(currentDateRangeString).font(.caption).foregroundColor(.secondary)
                            Text("平均: ¥\(calculateVisibleAverage())").font(.subheadline.bold().monospacedDigit()).foregroundColor(.secondary)
                        }
                    }; Spacer()
                }.animation(.easeInOut(duration: 0.2), value: selectedDate)
            }.padding([.top, .horizontal])
            
            let data = generateChartData(); let maxAmount = Double(data.map(\.amount).max() ?? 0); let yAxisUpperBound = maxAmount > 0 ? maxAmount * 1.1 : 10000
            Chart {
                ForEach(data) { item in BarMark(x: .value("日付", item.date, unit: xUnit), y: .value("支出", item.amount)).foregroundStyle(isBarSelected(item.date) ? Color.accentColor : Color.accentColor.opacity(selectedDate == nil ? 1.0 : 0.3)).cornerRadius(4) }
                if let selDate = selectedDate { RuleMark(x: .value("Selected", selDate, unit: xUnit)).foregroundStyle(Color.gray.opacity(0.5)).lineStyle(StrokeStyle(lineWidth: 1, dash: [2])).annotation(position: .top, alignment: .center) { ToolTipView(date: selDate, value: selectedValue ?? 0, range: selectedRange) } }
            }
            .chartYScale(domain: 0...yAxisUpperBound).padding(.leading, 20)
            .chartYAxis { AxisMarks(position: .leading) { _ in AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [4, 4])); AxisValueLabel() } }
            .chartXAxis { AxisMarks(values: .stride(by: xAxisStrideUnit, count: xAxisStrideCount)) { value in if let date = value.as(Date.self) { AxisValueLabel { Text(formatAxisDate(date)) }; AxisGridLine() } } }
            .chartScrollableAxes(.horizontal).chartXVisibleDomain(length: visibleDomainLength).chartScrollPosition(x: $scrollPosition)
            // ✅ 修正: Double型にキャストしてエラー回避
            .chartScrollTargetBehavior(.valueAligned(unit: Double(snapUnit)))
            .chartXSelection(value: $selectedDate)
            .onChange(of: selectedDate) { _, newValue in if let date = newValue { let normalized = normalizeDate(date); updateSelectedValue(for: normalized); HapticManager.shared.selection() } else { selectedValue = nil } }
            .frame(height: 260).padding(.top, 20).padding(.horizontal, 8).padding(.bottom, 10)
        }.onAppear { adjustScrollToToday() }
    }
    
    struct ToolTipView: View { let date: Date; let value: Int; let range: TimeRange; var body: some View { VStack(spacing: 2) { Text(formatDate(date)).font(.caption2).foregroundColor(.gray); Text("¥\(value)").font(.headline).bold().foregroundColor(.primary) }.padding(8).background(Color(uiColor: .secondarySystemGroupedBackground)).cornerRadius(8).shadow(color: .black.opacity(0.2), radius: 4, x: 0, y: 2) }
        private func formatDate(_ date: Date) -> String { let f = DateFormatter(); f.locale = Locale(identifier: "ja_JP"); if range == .sixMonths || range == .year { f.dateFormat = "yyyy年M月" } else { f.dateFormat = "M月d日" }; return f.string(from: date) }
    }
    // (Helpers: formatDateForHeader, currentDateRangeString, calculateVisibleAverage, adjustScrollToToday, generateChartData, normalizeDate, isBarSelected, updateSelectedValue, formatAxisDate, xUnit, visibleDomainLength, snapUnit, xAxisStrideUnit, xAxisStrideCount, TrendItem - 前回のコードと同じ)
    // ※ 省略していますが、前回のコードにあるprivateメソッドとプロパティはそのまま残してください。
    private func formatDateForHeader(_ date: Date) -> String { let f = DateFormatter(); f.locale = Locale(identifier: "ja_JP"); if selectedRange == .sixMonths || selectedRange == .year { f.dateFormat = "yyyy年M月" } else { f.dateFormat = "yyyy年M月d日" }; return f.string(from: date) }
    private var currentDateRangeString: String { let start = scrollPosition; let end = start.addingTimeInterval(Double(visibleDomainLength)); let f = DateFormatter(); f.locale = Locale(identifier: "ja_JP"); switch selectedRange { case .week: f.dateFormat="yyyy/M/d"; let endDay=calendar.date(byAdding:.day,value:-1,to:end)??end; return "\(f.string(from:start)) 〜 \(f.string(from:endDay))"; case .month,.sixMonths: f.dateFormat="yyyy年M月"; return f.string(from:start); case .year: f.dateFormat="yyyy年"; return f.string(from:start) } }
    private func calculateVisibleAverage() -> Int { let start = scrollPosition; let end = start.addingTimeInterval(Double(visibleDomainLength)); let total = appData.totalAmount(from: start, to: end); let divider: Int; switch selectedRange { case .week: divider=7; case .month: divider=calendar.range(of:.day,in:.month,for:start)?.count??30; case .sixMonths: divider=6; case .year: divider=12 }; return divider > 0 ? total / divider : 0 }
    private func adjustScrollToToday() { let today = calendar.startOfDay(for: Date()); let offset: TimeInterval; switch selectedRange { case .week: offset=3600*24*6; case .month: offset=3600*24*29; case .sixMonths: offset=3600*24*30*5; case .year: offset=3600*24*364 }; scrollPosition = today.addingTimeInterval(-offset) }
    private struct TrendItem: Identifiable { var id: Date { date }; let date: Date; let amount: Int }
    private func generateChartData() -> [TrendItem] { let today = calendar.startOfDay(for: Date()); let start = calendar.date(byAdding: .year, value: -2, to: today)!; let end = calendar.date(byAdding: .year, value: 1, to: today)!; var items: [TrendItem] = []; var current = start; while current < end { let next: Date; switch selectedRange { case .week, .month: next = calendar.date(byAdding: .day, value: 1, to: current)!; case .sixMonths, .year: next = calendar.date(byAdding: .month, value: 1, to: current)! }; let normalized = normalizeDate(current); let amount = appData.totalAmount(from: current, to: next); items.append(TrendItem(date: normalized, amount: amount)); current = next }; return items }
    private func normalizeDate(_ date: Date) -> Date { switch selectedRange { case .week, .month: return calendar.startOfDay(for: date); case .sixMonths, .year: let comps = calendar.dateComponents([.year, .month], from: date); return calendar.date(from: comps) ?? date } }
    private func isBarSelected(_ date: Date) -> Bool { guard let sel = selectedDate else { return false }; return normalizeDate(date) == normalizeDate(sel) }
    private func updateSelectedValue(for date: Date) { let start = normalizeDate(date); let next: Date; switch selectedRange { case .week, .month: next = calendar.date(byAdding: .day, value: 1, to: start)!; case .sixMonths, .year: next = calendar.date(byAdding: .month, value: 1, to: start)! }; selectedValue = appData.totalAmount(from: start, to: next) }
    private func formatAxisDate(_ date: Date) -> String { let f = DateFormatter(); f.locale = Locale(identifier: "ja_JP"); switch selectedRange { case .week, .month: f.dateFormat = "d日"; case .sixMonths, .year: f.dateFormat = "M月" }; return f.string(from: date) }
    private var xUnit: Calendar.Component { switch selectedRange { case .week, .month: return .day; case .sixMonths, .year: return .month } }
    private var visibleDomainLength: Int { switch selectedRange { case .week: return 3600 * 24 * 7; case .month: return 3600 * 24 * 30; case .sixMonths: return 3600 * 24 * 180; case .year: return 3600 * 24 * 365 } }
    private var snapUnit: Int { switch selectedRange { case .week, .month: return 3600 * 24; case .sixMonths, .year: return 3600 * 24 * 30 } }
    private var xAxisStrideUnit: Calendar.Component { switch selectedRange { case .week, .month: return .day; case .sixMonths, .year: return .month } }
    private var xAxisStrideCount: Int { switch selectedRange { case .week: return 1; case .month: return 7; case .sixMonths: return 1; case .year: return 2 } }
}
