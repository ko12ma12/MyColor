import SwiftUI

struct HomeTabView: View {
    @EnvironmentObject private var appData: AppData
    @Binding var selectedTab: Int
    @State private var activeSheet: HomeSheetType? = nil
    
    // 削除用のアラート管理
    @State private var showDeleteAlert = false
    @State private var eventToDelete: OshiEvent? = nil
    
    // プレミアム購入画面表示用
    @State private var showPremiumSheet = false

    // プレミアム機能プレビュー表示用
    @State private var showFeaturePreview = false
    @State private var previewFeatureTitle = ""
    @State private var previewFeatureDescription = ""
    @State private var previewFeatureIcon = ""
    @State private var previewFeatureBenefits: [(icon: String, text: String)] = []

    // プレミアムバナー表示制御
    @State private var isBannerDismissed = false

    private let calendar = Calendar.current

    // シートの種類
    private enum HomeSheetType: Identifiable {
        case addIncome, addExpense, addEvent, album, oshiManagement, addOshi
        case editEvent(OshiEvent)
        case editOshi(OshiProfile)

        var id: String {
            switch self {
            case .addIncome: return "addIncome"
            case .addExpense: return "addExpense"
            case .addEvent: return "addEvent"
            case .album: return "album"
            case .oshiManagement: return "oshiManagement"
            case .addOshi: return "addOshi"
            case .editEvent(let e): return "edit_\(e.id)"
            case .editOshi(let o): return "editOshi_\(o.id)"
            }
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackgroundView {
                    VStack(spacing: 0) {
                        // ヘッダー
                        HStack {
                            Text("ホーム")
                                .font(appData.theme.font(size: 34, weight: .bold, relativeTo: .largeTitle))
                                .lineLimit(1)
                                .minimumScaleFactor(0.6)
                                .foregroundColor(appData.theme.primaryColor)
                            Spacer()
                            
                            // 推し選択メニュー
                            Menu {
                                ForEach(appData.oshiProfiles) { oshi in
                                    Button(action: {
                                        // 無料ユーザーは最初の推しのみ選択可能
                                        if !appData.isPremium && appData.oshiProfiles.count > 1 {
                                            // 最初の推し以外を選択しようとした場合はプレビューを表示
                                            if oshi.id != appData.oshiProfiles.first?.id {
                                                showFeaturePreviewForOshiSwitch()
                                                return
                                            }
                                        }
                                        appData.selectedOshiID = oshi.id
                                    }) {
                                        HStack {
                                            Text(oshi.name)
                                            if oshi.id == appData.selectedOshiID {
                                                Image(systemName: "checkmark")
                                            }
                                            // 無料ユーザーで最初の推し以外はロック表示
                                            if !appData.isPremium && appData.oshiProfiles.count > 1 && oshi.id != appData.oshiProfiles.first?.id {
                                                Spacer()
                                                Image(systemName: "lock.fill")
                                                    .font(.caption)
                                                    .foregroundColor(.secondary)
                                            }
                                        }
                                    }
                                }
                                
                                Divider()
                                
                                Button(action: {
                                    if !appData.isPremium {
                                        showFeaturePreviewForAddOshi()
                                    } else {
                                        activeSheet = .addOshi
                                    }
                                }) {
                                    Label("推しを追加", systemImage: "plus.circle")
                                    if !appData.isPremium {
                                        Spacer()
                                        Image(systemName: "lock.fill")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                }
                                
                                Button(action: {
                                    if !appData.isPremium && appData.oshiProfiles.count > 1 {
                                        showFeaturePreviewForOshiSwitch()
                                    } else {
                                        activeSheet = .oshiManagement
                                    }
                                }) {
                                    Label("推しを管理", systemImage: "gearshape")
                                    if !appData.isPremium && appData.oshiProfiles.count > 1 {
                                        Spacer()
                                        Image(systemName: "lock.fill")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                }
                            } label: {
                                HStack(spacing: 6) {
                                    if let selectedOshi = appData.selectedOshi {
                                        Text(selectedOshi.name)
                                            .font(appData.theme.font(size: 16, weight: .medium))
                                            .lineLimit(1)
                                            .foregroundColor(appData.theme.primaryColor)
                                    } else {
                                        Text("推しを選択")
                                            .font(appData.theme.font(size: 16, weight: .medium))
                                            .lineLimit(1)
                                            .foregroundColor(.secondary)
                                    }
                                    Image(systemName: "chevron.down")
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundColor(appData.theme.primaryColor)
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(appData.theme.primaryColor.opacity(0.1))
                                )
                            }
                        }
                        .padding(.horizontal)
                        .padding(.top, 40)
                        .padding(.bottom, 10)

                        // 広告
                        ClosableBannerView()
                            .padding(.bottom, 4)

                        // コンテンツ
                        ScrollView {
                            VStack(spacing: 24) {
                                // 0. プレミアム訴求カード（無料ユーザーのみ）
                                if appData.shouldShowPremiumBanner && !isBannerDismissed {
                                    premiumBannerCard
                                }

                                // 1. ステータス（軍資金・推しへの愛）
                                statusDashboardCard
                                 
                                // 2. 今月の予算残高カード（タップで設定へ）
                                monthlyBudgetCard

                                // 3. 入力ボタン群
                                actionButtonsSection

                                // 4. 次のイベント（進捗バー付き）
                                upcomingEventsSection

                                Color.clear.frame(height: 50)
                            }
                            .padding()
                        }
                    }
                    .scrollContentBackground(.hidden)
                    .background(Color.clear)
                }
                // ★ 修正: ここにあったポップアップOverlayはRootViewへ移動済みのため削除
            }
            .navigationBarHidden(true)
            .sheet(item: $activeSheet) { item in
                switch item {
                case .addIncome: AddIncomeSheet(initialDate: Date()).environmentObject(appData)
                case .addExpense: AddExpenseSheet(initialDate: Date()).environmentObject(appData)
                case .addEvent: OshiEventEditView(initialDate: Date()).environmentObject(appData)
                case .album: AllPhotosView().environmentObject(appData)
                case .oshiManagement: OshiManagementView().environmentObject(appData)
                case .addOshi: OshiEditView().environmentObject(appData)
                case .editEvent(let event): OshiEventEditView(event: event).environmentObject(appData)
                case .editOshi(let oshi): OshiEditView(oshi: oshi).environmentObject(appData)
                }
            }
            .alert("イベントを削除", isPresented: $showDeleteAlert) {
                Button("削除", role: .destructive) {
                    if let event = eventToDelete {
                        withAnimation {
                            appData.deleteEvent(event)
                        }
                    }
                }
                Button("キャンセル", role: .cancel) {}
            } message: {
                Text("「\(eventToDelete?.title ?? "")」を削除しますか？\n紐づいている支出データは残りますが、イベント情報は消えます。")
            }
            .sheet(isPresented: $showPremiumSheet) {
                PremiumPurchaseView()
                    .environmentObject(appData)
            }
            .sheet(isPresented: $showFeaturePreview) {
                PremiumFeaturePreviewView(
                    featureTitle: previewFeatureTitle,
                    featureDescription: previewFeatureDescription,
                    featureIcon: previewFeatureIcon,
                    benefits: previewFeatureBenefits
                )
                .environmentObject(appData)
            }
        }
        .environment(\.locale, Locale(identifier: "ja_JP"))
    }

    // MARK: - Components

    private var statusDashboardCard: some View {
        let totalIncome = appData.totalIncome
        let totalSpent  = appData.totalAmount
        let currentBalance = totalIncome - totalSpent
        let oshiSpent = appData.selectedOshiTotalAmount  // 選択中の推しの総使用額

        return VStack(spacing: 0) {
            // === 上半分：推しへの愛（推し活履歴へ） ===
            VStack(spacing: 16) {
                HStack {
                    Image(systemName: "crown.fill").foregroundColor(.yellow)
                    Text("推し活ステータス")
                        .font(appData.theme.font(relativeTo: .headline))
                        .foregroundColor(appData.theme.textColor)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundColor(appData.theme.textColor.opacity(0.7))
                }
                
                VStack(alignment: .center, spacing: 4) {
                    Text("推しへの愛（総使用額）")
                        .font(appData.theme.font(relativeTo: .caption))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .foregroundColor(appData.theme.textColor.opacity(0.7))
                    Text(NumberFormatter.yenString(from: oshiSpent))
                        .font(appData.theme.font(size: 40, weight: .bold))
                        .foregroundColor(appData.theme.primaryColor)
                        .minimumScaleFactor(0.5)
                        .lineLimit(1)
                    
                    // ランク表示
                    if appData.isOshiMessageEnabled {
                        let message = appData.getOshiMessage()
                        Text(message.title)
                            .font(appData.theme.font(size: 14, weight: .bold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                            .foregroundColor(message.color)
                            .padding(.top, 4)
                            .transition(.opacity)
                    }

                    // 推し歴表示
                    if let oshi = appData.selectedOshi {
                        if let days = oshi.daysSinceStart {
                            HStack(spacing: 4) {
                                Image(systemName: "calendar.badge.clock")
                                    .font(.system(size: 11))
                                if let milestone = oshi.milestoneMessage {
                                    Text("推し歴 \(days)日目 \(milestone)")
                                        .fontWeight(.bold)
                                } else {
                                    Text("推し歴 \(days)日目")
                                }
                            }
                            .font(appData.theme.font(relativeTo: .caption2))
                            .foregroundColor(appData.theme.textColor.opacity(0.6))
                            .padding(.top, 2)
                        } else {
                            // 未設定時：直接編集画面へ
                            Button {
                                if let oshi = appData.selectedOshi {
                                    activeSheet = .editOshi(oshi)
                                }
                                HapticManager.shared.selection()
                            } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: "calendar.badge.plus")
                                        .font(.system(size: 11))
                                    Text("推し始めた日を設定する")
                                }
                                .font(appData.theme.font(relativeTo: .caption2))
                                .foregroundColor(appData.theme.primaryColor.opacity(0.8))
                                .padding(.top, 2)
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity)
            }
            .padding(20)
            .contentShape(Rectangle()) // タップ領域を確保
            .onTapGesture {
                appData.historyFilter = .oshi // 推し活で絞り込み
                selectedTab = 3 // 履歴タブへ
                HapticManager.shared.selection()
            }
            
            // 区切り線
            Divider()
                .background(appData.theme.textColor.opacity(0.2))
                .padding(.horizontal, 20)
            
            // === 下半分：軍資金（収入履歴へ） ===
            HStack {
                Spacer()
                VStack(spacing: 2) {
                    HStack(spacing: 4) {
                        Text("貯金額")
                            .font(appData.theme.font(relativeTo: .caption))
                            .foregroundColor(appData.theme.textColor.opacity(0.7))
                        Image(systemName: "chevron.right")
                            .font(appData.theme.font(relativeTo: .caption2))
                            .foregroundColor(appData.theme.textColor.opacity(0.5))
                    }
                    
                    Text(NumberFormatter.yenString(from: currentBalance))
                        .font(appData.theme.font(size: 22, weight: .bold, relativeTo: .title2))
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .foregroundColor(appData.theme.textColor)
                }
                Spacer()
            }
            .padding(20)
            .contentShape(Rectangle()) // タップ領域を確保
            .onTapGesture {
                appData.historyFilter = .income
                selectedTab = 3 // 履歴タブへ
                HapticManager.shared.selection()
            }
        }
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
    }
    
    // ★ RankingPopupViewの定義はRootView側に移動しましたが、ここで使用していないので削除してOKです

    private var monthlyBudgetCard: some View {
        let now = Date()
        let startOfMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: now))!
        let endOfMonth = calendar.date(byAdding: .month, value: 1, to: startOfMonth)!
        
        let monthlySpent = appData.totalAmount(from: startOfMonth, to: endOfMonth)
        let monthlyBudget = appData.budget.monthly
        
        let remaining = monthlyBudget - monthlySpent
        let progress = monthlyBudget > 0 ? Double(monthlySpent) / Double(monthlyBudget) : 0.0
        let isOver = remaining < 0
        
        return NavigationLink {
            BudgetSettingsView().environmentObject(appData)
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: "chart.pie.fill")
                        .foregroundColor(appData.theme.primaryColor)
                    Text("今月の予算")
                        .font(appData.theme.font(relativeTo: .headline))
                        .foregroundColor(appData.theme.textColor)
                    
                    Spacer()
                    
                    if monthlyBudget == 0 {
                        Text("未設定")
                            .font(appData.theme.font(relativeTo: .caption))
                            .foregroundColor(.secondary)
                    } else {
                        Text("\(Int(progress * 100))%")
                            .font(appData.theme.font(size: 12, weight: .bold, relativeTo: .caption))
                            .foregroundColor(isOver ? .red : appData.theme.textColor.opacity(0.7))
                    }
                    
                    Image(systemName: "chevron.right")
                        .font(appData.theme.font(relativeTo: .caption))
                        .foregroundColor(appData.theme.textColor.opacity(0.5))
                }
                
                if monthlyBudget > 0 {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.gray.opacity(0.2))
                                .frame(height: 12)
                            
                            Capsule()
                                .fill(isOver ? Color.red : appData.theme.primaryColor)
                                .frame(width: min(geo.size.width * progress, geo.size.width), height: 12)
                        }
                    }
                    .frame(height: 12)
                    
                    HStack {
                        Text("支出: \(NumberFormatter.yenString(from: monthlySpent))")
                            .font(appData.theme.font(relativeTo: .caption))
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                            .foregroundColor(appData.theme.textColor.opacity(0.8))

                        Spacer()

                        if isOver {
                            Text("超過: \(NumberFormatter.yenString(from: abs(remaining)))")
                                .font(appData.theme.font(size: 12, weight: .bold, relativeTo: .caption))
                                .lineLimit(1)
                                .minimumScaleFactor(0.6)
                                .foregroundColor(.red)
                        } else {
                            Text("残り: \(NumberFormatter.yenString(from: remaining))")
                                .font(appData.theme.font(size: 12, weight: .bold, relativeTo: .caption))
                                .lineLimit(1)
                                .minimumScaleFactor(0.6)
                                .foregroundColor(appData.theme.primaryColor)
                        }
                    }
                } else {
                    Text("設定画面から予算を登録すると、\nここに残り金額が表示されます。")
                        .font(appData.theme.font(relativeTo: .caption))
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.vertical, 8)
                }
            }
            .padding()
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
        }
    }

    private var actionButtonsSection: some View {
        HStack(spacing: 12) {
            Grid {
                GridRow {
                    ActionButton(icon: "arrow.down.circle.fill", label: "収入", color: appData.incomeColor) {
                        activeSheet = .addIncome
                    }
                    ActionButton(icon: "arrow.up.circle.fill", label: "支出", color: .pink) {
                        activeSheet = .addExpense
                    }
                }
                GridRow {
                    ActionButton(icon: "ticket.fill", label: "イベント", color: appData.theme.primaryColor) {
                        activeSheet = .addEvent
                    }
                    ActionButton(icon: "photo.stack.fill", label: "アルバム", color: .purple) {
                        activeSheet = .album
                    }
                }
            }
        }
    }

    private var upcomingEventsSection: some View {
        // 選択中の推しのイベントのみ表示
        let upcoming = appData.selectedOshiEvents
            .filter { $0.date >= Date() || calendar.isDate($0.date, inSameDayAs: Date()) }
            .sorted(by: { $0.date < $1.date })

        guard let firstEvent = upcoming.first else {
            return AnyView(emptyEventCard)
        }
        
        let targetDate = firstEvent.date
        let targetEvents = upcoming.filter { calendar.isDate($0.date, inSameDayAs: targetDate) }

        return AnyView(
            VStack(spacing: 16) {
                ForEach(targetEvents) { event in
                    eventCard(for: event)
                }
            }
        )
    }

    private func eventCard(for event: OshiEvent) -> some View {
        let daysLeft = Calendar.current.dateComponents(
            [.day],
            from: Calendar.current.startOfDay(for: Date()),
            to: Calendar.current.startOfDay(for: event.date)
        ).day ?? 0
        
        let progress = appData.oshiProgress(for: event)
        let eventImage: UIImage? = {
            if let file = event.imageFileName {
                return appData.loadEventImage(fileName: file)
            }
            return nil
        }()

        return NavigationLink {
            OshiEventDetailView(oshiEvent: event).environmentObject(appData)
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("✨ 次のイベント")
                        .font(appData.theme.font(size: 12, weight: .bold, relativeTo: .caption))
                        .foregroundColor(appData.theme.textColor.opacity(0.7))
                    Spacer()
                    Text(daysLeft <= 0 ? "当日！" : "あと \(daysLeft) 日")
                        .font(appData.theme.font(size: 12, weight: .bold, relativeTo: .caption))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(daysLeft <= 0 ? Color.red : Color.accentColor)
                        .foregroundColor(.white)
                        .clipShape(Capsule())
                }
                .padding([.top, .horizontal])
                .padding(.bottom, 8)

                HStack(alignment: .top, spacing: 12) {
                    if let img = eventImage {
                        Image(uiImage: img)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 80, height: 80)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.secondary.opacity(0.1), lineWidth: 1))
                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(event.title)
                            .font(appData.theme.font(size: 20, weight: .bold, relativeTo: .title3))
                            .foregroundColor(appData.theme.textColor)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                        
                        Label(dateString(event.date), systemImage: "calendar")
                            .font(appData.theme.font(relativeTo: .subheadline))
                            .foregroundColor(appData.theme.textColor.opacity(0.7))
                    }
                    Spacer()
                }
                .padding(.horizontal)
                .padding(.bottom, 12)

                Divider().padding(.horizontal)

                VStack(spacing: 8) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("使用額")
                                .font(appData.theme.font(relativeTo: .caption2))
                                .foregroundColor(appData.theme.textColor.opacity(0.7))
                            Text(NumberFormatter.yenString(from: progress.spent))
                                .font(appData.theme.font(relativeTo: .headline))
                                .foregroundColor(appData.theme.textColor)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(appData.theme.font(relativeTo: .caption))
                            .foregroundColor(appData.theme.textColor.opacity(0.5))
                    }
                    
                    if let budget = progress.budget, budget > 0 {
                        let ratio = min(1.0, Double(progress.spent) / Double(budget))
                        let isOver = progress.spent > budget
                        
                        VStack(spacing: 4) {
                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule().fill(Color.gray.opacity(0.2))
                                    Capsule()
                                        .fill(isOver ? Color.red : appData.theme.primaryColor)
                                        .frame(width: geo.size.width * CGFloat(ratio))
                                }
                            }
                            .frame(height: 6)
                            
                            HStack {
                                Text("\(Int(ratio * 100))%")
                                    .font(appData.theme.font(relativeTo: .caption2))
                                    .foregroundColor(isOver ? .red : appData.theme.textColor.opacity(0.7))
                                Spacer()
                                if isOver {
                                    Text("オーバー: \(NumberFormatter.yenString(from: progress.spent - budget))")
                                        .font(appData.theme.font(size: 11, weight: .bold, relativeTo: .caption2))
                                        .foregroundColor(.red)
                                } else {
                                    Text("あと: \(NumberFormatter.yenString(from: budget - progress.spent))")
                                        .font(appData.theme.font(relativeTo: .caption2))
                                        .foregroundColor(appData.theme.textColor.opacity(0.7))
                                }
                            }
                        }
                    }
                }
                .padding()
            }
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
        }
        .contextMenu {
            Button {
                activeSheet = .editEvent(event)
            } label: {
                Label("編集", systemImage: "pencil")
            }
            Button(role: .destructive) {
                eventToDelete = event
                showDeleteAlert = true
            } label: {
                Label("削除", systemImage: "trash")
            }
        }
    }

    private var emptyEventCard: some View {
        VStack(alignment: .center, spacing: 12) {
            Image(systemName: "sparkles")
                .font(appData.theme.font(size: 34, weight: .regular, relativeTo: .largeTitle))
                .foregroundColor(.yellow)
                .padding(.top, 8)
            Text("推し活イベントを登録しよう")
                .font(appData.theme.font(relativeTo: .headline))
                .foregroundColor(appData.theme.textColor)
            Button {
                activeSheet = .addEvent
            } label: {
                Text("イベントを追加")
                    .font(appData.theme.font(size: 17, weight: .bold, relativeTo: .headline))
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(Color.accentColor)
                    .foregroundColor(.white)
                    .clipShape(Capsule())
            }
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func dateString(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ja_JP")
        f.dateFormat = "M月d日(E)"
        return f.string(from: date)
    }

    // MARK: - プレミアム訴求カード

    private var premiumBannerCard: some View {
        let isTrialEligible = SubscriptionManager.shared.isEligibleForTrial

        return VStack(spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 6) {
                        Image(systemName: "crown.fill")
                            .foregroundColor(.yellow)
                            .font(.system(size: 18))
                        Text(isTrialEligible ? "プレミアムを無料で試す" : "プレミアムでもっと推し活を楽しもう")
                            .font(appData.theme.font(size: 16, weight: .bold))
                            .foregroundColor(appData.theme.textColor)
                    }

                    // 主要メリット3つ
                    VStack(alignment: .leading, spacing: 6) {
                        premiumBenefitRow(icon: "xmark.circle.fill", text: "広告なしで快適に")
                        premiumBenefitRow(icon: "person.2.fill", text: "推しを複数管理")
                        premiumBenefitRow(icon: "photo.fill", text: "写真を無制限に保存")
                    }
                }

                Spacer()

                // 閉じるボタン
                Button {
                    withAnimation(.easeOut(duration: 0.2)) {
                        isBannerDismissed = true
                    }
                    appData.premiumBannerDismissedDate = Date()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.secondary)
                        .padding(6)
                }
            }

            Button {
                showPremiumSheet = true
            } label: {
                Text(isTrialEligible ? "7日間無料で始める" : "詳しく見る")
                    .font(appData.theme.font(size: 14, weight: .bold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(
                        isTrialEligible
                        ? LinearGradient(colors: [.orange, .pink], startPoint: .leading, endPoint: .trailing)
                        : LinearGradient(colors: [appData.theme.primaryColor, appData.theme.primaryColor], startPoint: .leading, endPoint: .trailing)
                    )
                    .foregroundColor(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
        }
        .padding()
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
    }

    private func premiumBenefitRow(icon: String, text: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 12))
                .foregroundColor(appData.theme.primaryColor)
                .frame(width: 18)
            Text(text)
                .font(appData.theme.font(size: 13))
                .foregroundColor(appData.theme.textColor.opacity(0.8))
        }
    }

    // MARK: - リッチプレビュー表示ヘルパー

    private func showFeaturePreviewForAddOshi() {
        previewFeatureTitle = "複数推し活管理"
        previewFeatureDescription = "プレミアムなら推しを何人でも追加して、それぞれの推し活を個別に管理できます。"
        previewFeatureIcon = "person.2.fill"
        previewFeatureBenefits = [
            (icon: "plus.circle.fill", text: "推しを無制限に追加"),
            (icon: "paintpalette.fill", text: "推しごとにテーマカラーを設定"),
            (icon: "chart.bar.fill", text: "推しごとの支出を個別に集計")
        ]
        showFeaturePreview = true
    }

    private func showFeaturePreviewForOshiSwitch() {
        previewFeatureTitle = "推しの切り替え"
        previewFeatureDescription = "プレミアムなら複数の推しを自由に切り替えて、それぞれの推し活データを確認できます。"
        previewFeatureIcon = "arrow.left.arrow.right"
        previewFeatureBenefits = [
            (icon: "person.2.fill", text: "推しの自由な切り替え"),
            (icon: "photo.on.rectangle", text: "推しごとの背景画像設定"),
            (icon: "textformat", text: "推しごとのフォント選択")
        ]
        showFeaturePreview = true
    }
}
