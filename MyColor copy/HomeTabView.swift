import SwiftUI

struct HomeTabView: View {
    @EnvironmentObject private var appData: AppData
    @Binding var selectedTab: Int

    private let calendar = Calendar.current
    @State private var activeSheet: HomeSheetType? = nil

    private enum HomeSheetType: Identifiable {
        case addIncome, addExpense, addEvent, album
        var id: Int { hashValue }
    }

    var body: some View {
        NavigationStack {
            AppBackgroundView {
                ScrollView {
                    VStack(spacing: 24) {
                        
                        ClosableBannerView()
                            .padding(.bottom, 8)
                        
                        // ① 推し活ステータス（タップで履歴へ）
                        Button {
                            appData.historyFilter = .oshi
                            selectedTab = 3 // 履歴タブへ
                            HapticManager.shared.selection()
                        } label: {
                            statusDashboardCard
                        }
                        .buttonStyle(ScaleButtonStyle())

                        // ② クイックアクション
                        actionButtonsSection

                        // ③ 直近のイベント
                        oshiEventSummaryCard
                            .background(.ultraThinMaterial)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
                        
                        Color.clear.frame(height: 50)
                    }
                    .padding()
                }
                .scrollContentBackground(.hidden)
                .background(Color.clear)
            }
            .navigationTitle("ホーム")
            .sheet(item: $activeSheet) { item in
                switch item {
                case .addIncome: AddIncomeSheet(initialDate: Date()).environmentObject(appData).presentationDetents([.medium, .large]).presentationDragIndicator(.visible)
                case .addExpense: AddExpenseSheet(initialDate: Date()).environmentObject(appData).presentationDetents([.medium, .large]).presentationDragIndicator(.visible)
                case .addEvent: OshiEventEditView(initialDate: Date()).environmentObject(appData)
                case .album: AllPhotosView().environmentObject(appData)
                }
            }
        }
        .environment(\.locale, Locale(identifier: "ja_JP"))
    }

    // MARK: - Subviews
    private var statusDashboardCard: some View {
        let totalIncome = appData.totalIncome; let totalSpent  = appData.totalAmount; let currentBalance = totalIncome - totalSpent; let oshiSpent = appData.totalOshiAmount

        return VStack(alignment: .center, spacing: 16) {
            HStack {
                Image(systemName: "crown.fill").foregroundColor(.yellow)
                Text("推し活ステータス").font(.headline).foregroundColor(.primary)
                Spacer()
                Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary)
            }
            VStack(alignment: .center, spacing: 4) {
                Text("推しへの愛（総使用額）").font(.caption).foregroundColor(.secondary)
                Text("¥\(oshiSpent)").font(.system(size: 40, weight: .bold, design: .rounded)).foregroundColor(.pink).minimumScaleFactor(0.5).lineLimit(1)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 4)
            Divider()
            HStack {
                Spacer()
                VStack(spacing: 2) {
                    Text("現在の貯金額（軍資金）").font(.caption).foregroundColor(.secondary)
                    Text("¥\(currentBalance)").font(.system(.title2, design: .rounded)).fontWeight(.bold).foregroundColor(.primary)
                }.padding(.horizontal, 40)
                Spacer()
            }
        }.padding(20).background(.ultraThinMaterial).clipShape(RoundedRectangle(cornerRadius: 20)).shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
    }
    
    private var actionButtonsSection: some View {
        HStack(spacing: 12) {
            Grid {
                GridRow {
                    ActionButton(icon: "arrow.down.circle.fill", label: "収入", color: appData.incomeColor) { activeSheet = .addIncome }
                    ActionButton(icon: "arrow.up.circle.fill", label: "支出", color: .red) { activeSheet = .addExpense }
                }
                GridRow {
                    ActionButton(icon: "ticket.fill", label: "イベント", color: .pink) { activeSheet = .addEvent }
                    ActionButton(icon: "photo.stack.fill", label: "アルバム", color: .purple) { activeSheet = .album }
                }
            }
        }
    }
    
    private var oshiEventSummaryCard: some View {
        Group {
            if let event = appData.events.filter({ $0.date >= Date() || Calendar.current.isDate($0.date, inSameDayAs: Date()) }).sorted(by: { $0.date < $1.date }).first {
                let daysLeft = Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: Date()), to: Calendar.current.startOfDay(for: event.date)).day ?? 0
                let eventSpent = appData.expenses.filter { $0.eventID == event.id }.reduce(0) { $0 + $1.amount }
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("✨ 次のイベント").font(.caption).fontWeight(.bold).foregroundColor(.secondary)
                        Spacer()
                        Text(daysLeft <= 0 ? "当日！" : "あと \(daysLeft) 日").font(.caption.bold()).padding(.horizontal, 8).padding(.vertical, 2).background(daysLeft <= 0 ? Color.red : Color.accentColor).foregroundColor(.white).clipShape(Capsule())
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text(event.title.isEmpty ? "イベント" : event.title).font(.title2.bold()).foregroundColor(.primary)
                        Label(dateString(event.date), systemImage: "calendar").font(.subheadline).foregroundColor(.secondary)
                    }
                    Divider().background(Color.primary.opacity(0.2))
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("このイベントへの使用額").font(.caption2).foregroundColor(.secondary)
                            Text("¥\(eventSpent)").font(.headline).foregroundColor(.primary)
                        }
                        Spacer()
                        NavigationLink { OshiEventDetailView(oshiEvent: event).environmentObject(appData) } label: {
                            Text("詳細へ").font(.caption.bold()).padding(.horizontal, 12).padding(.vertical, 6).background(Color.primary.opacity(0.05)).clipShape(Capsule())
                        }
                    }
                }.padding()
            } else {
                VStack(alignment: .center, spacing: 12) {
                    Image(systemName: "sparkles").font(.largeTitle).foregroundColor(.yellow).padding(.top, 8)
                    Text("推し活イベントを登録しよう").font(.headline).foregroundColor(.primary)
                    Button { activeSheet = .addEvent } label: {
                        Text("イベントを追加").fontWeight(.bold).padding(.horizontal, 20).padding(.vertical, 10).background(Color.accentColor).foregroundColor(.white).clipShape(Capsule())
                    }
                }.padding().frame(maxWidth: .infinity)
            }
        }
    }
    private func dateString(_ date: Date) -> String { let f = DateFormatter(); f.locale = Locale(identifier: "ja_JP"); f.dateFormat = "M月d日(E)"; return f.string(from: date) }
}

// MARK: - 共通ボタン定義 (HomeTabView内)
struct ActionButton: View {
    let icon: String; let label: String; let color: Color; let action: () -> Void
    var body: some View {
        Button(action: { HapticManager.shared.light(); action() }) {
            VStack(spacing: 8) {
                Image(systemName: icon).font(.title2).foregroundColor(color).frame(width: 50, height: 50).background(color.opacity(0.1)).clipShape(Circle())
                Text(label).font(.subheadline).fontWeight(.medium).foregroundColor(.primary)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 16).background(.ultraThinMaterial).clipShape(RoundedRectangle(cornerRadius: 16)).shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
        }.buttonStyle(ScaleButtonStyle())
    }
}

struct ScaleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View { configuration.label.scaleEffect(configuration.isPressed ? 0.95 : 1.0).animation(.spring(response: 0.3, dampingFraction: 0.6), value: configuration.isPressed).opacity(configuration.isPressed ? 0.8 : 1.0) }
}
