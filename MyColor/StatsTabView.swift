import SwiftUI
import Charts

struct StatsTabView: View {
    @EnvironmentObject private var appData: AppData
    private let calendar = Calendar.current

    @State private var piePageIndex: Int = 0
    @State private var scrollPosition: Date = Date()

    var body: some View {
        NavigationStack {
            AppBackgroundView {
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {

                        monthlyBudgetSection
                            .background(.thinMaterial)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .shadow(color: .black.opacity(0.1), radius: 5, x: 0, y: 2)

                        categoryPieSection
                            .background(.thinMaterial)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .shadow(color: .black.opacity(0.1), radius: 5, x: 0, y: 2)

                        scrollableTrendSection
                            .background(.thinMaterial)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .shadow(color: .black.opacity(0.1), radius: 5, x: 0, y: 2)
                    }
                    .padding()
                }
                .scrollContentBackground(.hidden)
                .background(Color.clear)
            }
            .navigationTitle("統計")
        }
        .environment(\.locale, Locale(identifier: "ja_JP"))
        .onAppear {
            scrollPosition = calendar.date(byAdding: .day, value: -15, to: Date()) ?? Date()
        }
    }

    private var monthlyBudgetSection: some View {
        let interval = getMonthInterval(offset: 0)
        let total = appData.totalAmount(in: interval)
        let budget = appData.budget.monthlyTotal

        return VStack(alignment: .leading, spacing: 10) {
            Text("今月の予算と進捗").font(.caption).foregroundColor(.secondary)
            VStack(alignment: .leading, spacing: 6) {
                HStack { Text("合計支出").font(.headline); Spacer(); Text("¥\(total)").font(.headline) }
                if let budget {
                    let ratio = budget > 0 ? min(1.0, Double(total) / Double(budget)) : 1.0
                    let over = total > budget
                    Text("予算：¥\(budget)").font(.caption2).foregroundColor(.secondary)
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.secondary.opacity(0.18))
                            Capsule().fill(over ? Color.red : Color.accentColor)
                                .frame(width: geo.size.width * CGFloat(ratio))
                                .foregroundStyle(over ? Color.red.gradient : Color.accentColor.gradient)
                                .shadow(color: (over ? Color.red : Color.accentColor).opacity(0.3), radius: 2, x: 0, y: 1)
                        }
                    }.frame(height: 10)
                    Text(over ? "予算オーバー 🥲" : "予算内 👍").font(.caption2).foregroundColor(over ? .red : .secondary)
                } else { Text("予算未設定").font(.caption2).foregroundColor(.secondary) }
            }
            .padding().background(Color.secondary.opacity(0.05)).cornerRadius(10)
        }.padding()
    }

    private var categoryPieSection: some View {
        let interval = getMonthInterval(offset: piePageIndex)
        let title = monthTitle(for: interval.start)

        return VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("カテゴリ別（\(title)）").font(.caption).foregroundColor(.secondary)
                Spacer()
                Button { withAnimation { piePageIndex -= 1 } } label: { Image(systemName: "chevron.left").font(.caption) }
                Button("今月") { withAnimation { piePageIndex = 0 } }.font(.caption2)
                Button { withAnimation { piePageIndex += 1 } } label: { Image(systemName: "chevron.right").font(.caption) }
            }
            .padding([.horizontal, .top])

            PieChartView(interval: interval)
                .padding(.bottom)
                .frame(height: 450)
        }
    }

    private var scrollableTrendSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("推移グラフ (半年)").font(.caption).foregroundColor(.secondary)
                .padding(.top)
                .padding(.horizontal)

            let trendData = makeLongTrendData()
            
            Chart(trendData) { item in
                BarMark(
                    x: .value("日付", item.date, unit: .day),
                    y: .value("支出", item.amount)
                )
                .foregroundStyle(Color.accentColor.gradient)
                .shadow(color: Color.accentColor.opacity(0.3), radius: 2, x: 0, y: 1)
                .cornerRadius(4)
            }
            .chartScrollableAxes(.horizontal)
            .chartXVisibleDomain(length: 3600 * 24 * 30)
            .chartScrollPosition(x: $scrollPosition)
            .chartScrollTargetBehavior(.valueAligned(unit: 86400))
            .chartYAxis {
                AxisMarks(position: .leading)
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .day)) { value in
                    if let date = value.as(Date.self) {
                        let day = calendar.component(.day, from: date)
                        if day == 1 || day % 5 == 0 {
                            AxisValueLabel(format: .dateTime.day())
                            AxisGridLine()
                        }
                    }
                }
            }
            .frame(height: 250)
            .padding(.bottom)
        }
    }

    private func getMonthInterval(offset: Int) -> DateInterval {
        let base = calendar.date(from: calendar.dateComponents([.year, .month], from: Date()))!
        let start = calendar.date(byAdding: .month, value: offset, to: base)!
        let end = calendar.date(byAdding: .month, value: 1, to: start)!
        return DateInterval(start: start, end: end)
    }
    private func monthTitle(for date: Date) -> String { let f = DateFormatter(); f.locale = Locale(identifier: "ja_JP"); f.dateFormat = "yyyy年M月"; return f.string(from: date) }
    
    private func makeLongTrendData() -> [TrendItem] {
        let today = calendar.startOfDay(for: Date())
        guard let start = calendar.date(byAdding: .day, value: -90, to: today),
              let end = calendar.date(byAdding: .day, value: 90, to: today) else { return [] }
        
        var items: [TrendItem] = []
        var current = start
        while current < end {
            let next = calendar.date(byAdding: .day, value: 1, to: current)!
            let amount = appData.totalAmount(from: current, to: next)
            items.append(TrendItem(date: current, amount: amount))
            current = next
        }
        return items
    }
    
    private struct TrendItem: Identifiable {
        let id = UUID()
        let date: Date
        let amount: Int
    }
}

private struct PieChartView: View {
    @EnvironmentObject private var appData: AppData
    let interval: DateInterval
    @State private var selectedSliceID: UUID? = nil

    var body: some View {
        let items = appData.totalPerLabel(in: interval)
        let slices = items.map { PieSlice(label: $0.0, value: $0.1) }.sorted { $0.value > $1.value }
        let total = slices.reduce(0) { $0 + $1.value }

        if slices.isEmpty {
            VStack { Spacer(); Text("記録なし").font(.caption).foregroundColor(.secondary); Spacer() }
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
                        .foregroundStyle(slice.label.color.gradient)
                        .shadow(color: slice.label.color.opacity(0.3), radius: isSelected ? 5 : 2, x: 0, y: isSelected ? 2 : 1)
                        .annotation(position: .overlay) {
                            if Double(slice.value) / Double(total) > 0.05 {
                                Text(slice.label.emoji)
                                    .font(.title2)
                                    .shadow(color: .black.opacity(0.3), radius: 2)
                                    .scaleEffect(isSelected ? 1.2 : 1.0)
                            }
                        }
                    }
                    .chartOverlay { proxy in
                        GeometryReader { geo in
                            Rectangle().fill(.clear).contentShape(Rectangle())
                                .onTapGesture { location in
                                    if let (_, _) = proxy.value(at: location, as: (Double, Double).self) {
                                        withAnimation(.spring(response: 0.3)) {
                                            if selectedSliceID != nil { selectedSliceID = nil } else if !slices.isEmpty { selectedSliceID = slices.first?.id }
                                        }
                                    }
                                }
                        }
                    }
                    .frame(height: 240)
                    
                    VStack(spacing: 2) {
                        Text("合計").font(.caption).foregroundColor(.secondary)
                        Text("¥\(total)").font(.title2.bold().monospacedDigit()).foregroundColor(.primary)
                    }
                }
                
                VStack(spacing: 0) {
                    ForEach(slices) { slice in
                        let percentage = total > 0 ? Int(Double(slice.value) / Double(total) * 100) : 0
                        HStack {
                            Text(slice.label.emoji)
                            Text(slice.label.name).font(.subheadline).foregroundColor(.primary)
                            Spacer()
                            Text("¥\(slice.value)").font(.subheadline.bold().monospacedDigit()).foregroundColor(.primary)
                            Text("(\(percentage)%)").font(.caption).foregroundColor(.secondary).frame(width: 40, alignment: .trailing)
                        }
                        .padding(.vertical, 12)
                        .padding(.horizontal, 4)
                        
                        if slice.id != slices.last?.id { Divider() }
                    }
                }
                .padding(.horizontal)
            }
        }
    }
}

struct PieSlice: Identifiable {
    let id = UUID()
    let label: LabelTag
    let value: Int
}
