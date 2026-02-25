import Foundation
import SwiftUI
import Combine
import WidgetKit

enum HistoryFilterType: String, CaseIterable, Identifiable {
    case all   = "すべて"
    case oshi  = "推し活"
    case income = "収入"
    case other = "その他"
    case event = "イベント"
    var id: String { rawValue }
}

enum StartOfWeek: Int, Codable, CaseIterable, Identifiable {
    case sunday = 1; case monday = 2; case saturday = 7
    var id: Int { rawValue }
    var label: String {
        switch self { case .sunday: return "日曜日始まり"; case .monday: return "月曜日始まり"; case .saturday: return "土曜日始まり" }
    }
}

final class AppData: ObservableObject {
    // MARK: - Stored Data
    @Published var expenses: [Expense] = []
    @Published var labels: [LabelTag] = LabelTag.default()
    @Published var events: [OshiEvent] = []
    @Published var budget: Budget = Budget()
    @Published var theme: AppTheme = .default
    @Published var incomes: [Income] = []
    
    // 推し管理
    @Published var oshiProfiles: [OshiProfile] = []
    @Published var selectedOshiID: UUID? = nil {
        didSet {
            // 推しが切り替わったらテーマを更新
            updateThemeFromSelectedOshi()
            save()
        }
    }
    
    @Published var backgroundImage: UIImage? = nil
    @Published var incomeColorHex: String = "#34C759"
    @Published var historyFilter: HistoryFilterType = .all
    @Published var incomeEmoji: String = "💰"
    @Published var startOfWeek: StartOfWeek = .sunday
    @Published var isAdVisible: Bool = true

    // プレミアムバナー非表示日（UserDefaults管理）
    var premiumBannerDismissedDate: Date? {
        get { UserDefaults.standard.object(forKey: "premiumBannerDismissedDate") as? Date }
        set { UserDefaults.standard.set(newValue, forKey: "premiumBannerDismissedDate") }
    }

    /// プレミアムバナーを表示すべきか
    var shouldShowPremiumBanner: Bool {
        guard !isPremium else { return false }
        guard let dismissed = premiumBannerDismissedDate else { return true }
        return !Calendar.current.isDate(dismissed, inSameDayAs: Date())
    }
    
    // プレミアム機能の有効/無効（SubscriptionManagerと連動）
    @Published var isPremium: Bool = false {
        didSet {
            // プレミアムが有効になったら広告を非表示に
            if isPremium {
                isAdVisible = false
            }
        }
    }
    
    // 推し活メッセージ機能のON/OFF
    @Published var isOshiMessageEnabled: Bool = true {
        didSet { save() }
    }
    
    // ランク更新ポップアップの表示フラグ
    @Published var showingRankingPopup: Bool = false
    
    // 写真保存制限到達時のエラーフラグ
    @Published var photoLimitReached: Bool = false
    
    var incomeColor: Color { Color(hex: incomeColorHex) ?? .green }
    
    private let legacyStorageKey = "MyColor.AppData.v1"
    private var documentsDirectory: URL { FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0] }
    private var dataFileURL: URL { documentsDirectory.appendingPathComponent("MyColorData.json") }
    private var backgroundImagePath: URL { documentsDirectory.appendingPathComponent("background_image.png") }
    
    // SubscriptionManagerとの連携
    private var subscriptionCancellable: AnyCancellable?
    private let subscriptionManager = SubscriptionManager.shared
    
    init() {
        load()
        loadBackgroundImage()
        
        // SubscriptionManagerのisPremium状態を監視して連動
        subscriptionCancellable = subscriptionManager.$isPremium
            .receive(on: DispatchQueue.main)
            .assign(to: \.isPremium, on: self)
        
        // 初期状態を同期
        isPremium = subscriptionManager.isPremium
        
        // 推しが0件の場合はデフォルト推しを作成（既存データがある場合は既存データに紐付け）
        if oshiProfiles.isEmpty {
            createDefaultOshi()
        } else if selectedOshiID == nil {
            // 推しはあるが選択されていない場合は最初の推しを選択
            selectedOshiID = oshiProfiles.first?.id
        }
        
        // 既存データをデフォルト推しに紐付け（初回のみ）
        migrateExistingDataToDefaultOshi()
        
        // 注意: updateThemeFromSelectedOshi()はapplySnapshot()内で呼ばれるため、
        // ここでは呼ばない（重複を避ける）
    }
    
    // MARK: - Message Logic
    
    // 現在の金額に応じたランクレベル（0〜19）を返すヘルパー
    private func getRankLevel(for amount: Int) -> Int {
        switch amount {
        case 0..<3000: return 0
        case 3000..<10000: return 1
        case 10000..<30000: return 2
        case 30000..<50000: return 3
        case 50000..<100000: return 4
        case 100000..<500000: return 5
        case 500000..<1000000: return 6
        case 1000000..<3000000: return 7
        case 3000000..<5000000: return 8
        case 5000000..<10000000: return 9
        case 10000000..<20000000: return 10
        case 20000000..<30000000: return 11
        case 30000000..<40000000: return 12
        case 40000000..<50000000: return 13
        case 50000000..<60000000: return 14
        case 60000000..<70000000: return 15
        case 70000000..<80000000: return 16
        case 80000000..<90000000: return 17
        case 90000000..<100000000: return 18
        default: return 19 // 殿堂入り
        }
    }

    func getOshiMessage() -> (title: String, subtitle: String, color: Color) {
        let amount = totalOshiAmount
        
        let commonGray   = Color.gray
        let commonBlue   = Color.blue
        let rareGreen    = Color.green
        let epicPurple   = Color.purple
        let legendOrange = Color.orange
        let mythicRed    = Color.red
        let godGold      = Color(red: 0.8, green: 0.7, blue: 0.2)
        let hallOfFame   = Color(red: 0.9, green: 0.8, blue: 0.3)
        
        switch amount {
        case 0..<3000: return ("ご新規さん", "ようこそ沼へ。まだお財布の紐は固いようです。", commonGray)
        case 3000..<10000: return ("細客", "誤差の範囲内。実質タダみたいなものです。", commonBlue)
        case 10000..<30000: return ("諭吉の運び屋", "行ってらっしゃい諭吉。推しのもとへ。", commonBlue)
        case 30000..<50000: return ("プロの貢ぎ手", "諭吉が溶ける音。それは尊さが生まれる音。", rareGreen)
        case 50000..<100000: return ("自律型ATM", "暗証番号＝推しの誕生日。いつでも引き出せます。", rareGreen)
        case 100000..<500000: return ("筆頭株主", "大台突破。推しの活動を支える柱となりました。", epicPurple)
        case 500000..<1000000: return ("石油王（見習い）", "油田が見えてきました。経済を回す英雄です。", epicPurple)
        case 1000000..<3000000: return ("ミリオン達成者", "推しへの愛が7桁に到達。記念碑を建てましょう。", legendOrange)
        case 3000000..<5000000: return ("伝説のパトロン", "誰もが認めるトップオタ。あなたの背中は全ファンの憧れです。", legendOrange)
        case 5000000..<10000000: return ("石油王（真）", "もはや趣味の領域を超えました。国家事業です。", mythicRed)
        case 10000000..<20000000: return ("推しの守護神", "あなたが守るから、推しは輝けるのです。", mythicRed)
        case 20000000..<30000000: return ("実質、運営", "この資金で新衣装を作りましょう。私が許可します。", mythicRed)
        case 30000000..<40000000: return ("国家予算", "あなたの推し活が、国の景気を左右します。", godGold)
        case 40000000..<50000000: return ("地上の支配者", "地上のお金など、あなたには紙切れ同然。", godGold)
        case 50000000..<60000000: return ("宇宙規模の愛", "その愛は重力をも超越し、宇宙へ。", godGold)
        case 60000000..<70000000: return ("銀河のパトロン", "天の川ですら、あなたの課金履歴には敵いません。", godGold)
        case 70000000..<80000000: return ("次元を超越せし者", "3次元の経済概念では測定不能です。", godGold)
        case 80000000..<90000000: return ("アカシックレコード", "あなたの推し活は、宇宙の記憶に刻まれました。", godGold)
        case 90000000..<100000000: return ("推しと添い遂げる者", "ここまで来たら、もう結婚したも同然です。（してないです）", godGold)
        default: return ("👑 殿堂入り 👑", "言葉は不要。あなたは伝説になりました。", hallOfFame)
        }
    }
    
    // MARK: - CRUD Operations (Expense)
    func addExpense(title: String, amount: Int, date: Date, label: LabelTag?, memo: String, eventID: UUID? = nil, image: UIImage? = nil, isOshi: Bool) {
        // ★ 修正: 保存前のランクレベルを取得
        let oldRank = getRankLevel(for: totalOshiAmount)
        
        var fileName: String? = nil
        // 写真保存前に制限チェック（新しい写真を追加する場合のみ）
        if let img = image {
            if canSavePhoto() {
                fileName = saveExpenseImage(img)
            } else {
                // 制限に達している場合はエラーフラグを立てる
                photoLimitReached = true
                // 写真なしで保存を続行
            }
        }
        // 推し活カテゴリの場合は選択中の推しIDを設定
        let oshiID: UUID? = isOshi ? selectedOshiID : nil
        
        let newExpense = Expense(id: UUID(), title: title, amount: amount, date: date, labelTagID: label?.id, memo: memo, eventID: eventID, imageFileName: fileName, isOshi: isOshi, oshiID: oshiID)
        expenses.append(newExpense)
        save()
        
        // ★ 修正: 保存後のランクレベルを取得して比較
        let newRank = getRankLevel(for: totalOshiAmount)
        
        if isOshi && isOshiMessageEnabled {
            // ランクが上がった場合のみポップアップを表示
            if newRank > oldRank {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    self.showingRankingPopup = true
                }
            } else {
                // ランクが変わらなければ即レビュー依頼チェック
                ReviewManager.shared.incrementActionAndRequestReviewIfPossible()
            }
        } else {
            ReviewManager.shared.incrementActionAndRequestReviewIfPossible()
        }
    }
    
    func updateExpense(_ expense: Expense, newImage: UIImage? = nil, isImageDeleted: Bool = false) {
        guard let index = expenses.firstIndex(where: { $0.id == expense.id }) else { return }
        
        // ★ 修正: 編集時もランクアップ判定
        let oldRank = getRankLevel(for: totalOshiAmount)
        
        var updated = expense
        if isImageDeleted {
            if let oldFile = updated.imageFileName { deleteExpenseImage(fileName: oldFile) }
            updated.imageFileName = nil
        } else if let img = newImage {
            // 既存の写真がある場合は削除する（カウントが減る）
            let hadExistingPhoto = updated.imageFileName != nil
            if let oldFile = updated.imageFileName { deleteExpenseImage(fileName: oldFile) }
            
            // 新しい写真を追加する場合のみ制限チェック（既存の写真があった場合はカウントが変わらない）
            if hadExistingPhoto || canSavePhoto() {
                updated.imageFileName = saveExpenseImage(img)
            } else {
                // 制限に達している場合はエラーフラグを立てる
                photoLimitReached = true
                // 既存の写真を削除した場合は nil のまま、新規追加の場合は保存をスキップ
            }
        }
        expenses[index] = updated
        save()
        
        let newRank = getRankLevel(for: totalOshiAmount)
        
        // 編集によってランクが上がった場合も表示（下がった場合は出さない）
        if updated.isOshi && isOshiMessageEnabled && newRank > oldRank {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                self.showingRankingPopup = true
            }
        }
    }
    
    func deleteExpenses(at offsets: IndexSet) {
        offsets.forEach { index in if let fileName = expenses[index].imageFileName { deleteExpenseImage(fileName: fileName) } }
        expenses.remove(atOffsets: offsets)
        save()
    }
    
    // MARK: - CRUD Operations (Income)
    func addIncome(title: String, amount: Int, date: Date, memo: String, image: UIImage? = nil) {
        var fileName: String? = nil
        // 写真保存前に制限チェック（新しい写真を追加する場合のみ）
        if let img = image {
            if canSavePhoto() {
                fileName = saveIncomeImage(img)
            } else {
                // 制限に達している場合はエラーフラグを立てる
                photoLimitReached = true
                // 写真なしで保存を続行
            }
        }
        let income = Income(id: UUID(), title: title, amount: amount, date: date, memo: memo, imageFileName: fileName)
        incomes.append(income)
        save()
        
        ReviewManager.shared.incrementActionAndRequestReviewIfPossible()
    }
    
    func updateIncome(_ income: Income, newImage: UIImage? = nil, isImageDeleted: Bool = false) {
        guard let index = incomes.firstIndex(where: { $0.id == income.id }) else { return }
        var updated = income
        if isImageDeleted {
            if let old = updated.imageFileName { deleteIncomeImage(fileName: old) }
            updated.imageFileName = nil
        } else if let img = newImage {
            // 既存の写真がある場合は削除する（カウントが減る）
            let hadExistingPhoto = updated.imageFileName != nil
            if let old = updated.imageFileName { deleteIncomeImage(fileName: old) }
            
            // 新しい写真を追加する場合のみ制限チェック（既存の写真があった場合はカウントが変わらない）
            if hadExistingPhoto || canSavePhoto() {
                updated.imageFileName = saveIncomeImage(img)
            } else {
                // 制限に達している場合はエラーフラグを立てる
                photoLimitReached = true
                // 既存の写真を削除した場合は nil のまま、新規追加の場合は保存をスキップ
            }
        }
        incomes[index] = updated
        save()
    }
    func deleteIncomes(at offsets: IndexSet) {
        offsets.forEach { index in if let fileName = incomes[index].imageFileName { deleteIncomeImage(fileName: fileName) } }
        incomes.remove(atOffsets: offsets)
        save()
    }
    
    // Labels / Events
    func addLabel(_ label: LabelTag) {
        // 推し活カテゴリを追加する場合のみ制限チェック
        if label.isOshi {
            if canAddOshiLabel() {
                labels.append(label)
                save()
            } else {
                // 制限に達している場合はエラーフラグを立てる
                oshiLabelLimitReached = true
                // 追加をスキップ
            }
        } else {
            labels.append(label)
            save()
        }
    }
    
    func updateLabel(_ label: LabelTag) {
        guard let i = labels.firstIndex(where: { $0.id == label.id }) else { return }
        
        let existingLabel = labels[i]
        let wasOshi = existingLabel.isOshi
        let willBeOshi = label.isOshi
        
        // 既存のラベルが推し活でなく、新しく推し活にする場合のみ制限チェック
        if !wasOshi && willBeOshi {
            if canAddOshiLabel() {
                labels[i] = label
                save()
            } else {
                // 制限に達している場合はエラーフラグを立てる
                oshiLabelLimitReached = true
                // 更新をスキップ
            }
        } else {
            // それ以外の場合は通常通り更新
            labels[i] = label
            save()
        }
    }
    func deleteLabels(at offsets: IndexSet) {
        let removedIDs = offsets.map { labels[$0].id }
        labels.remove(atOffsets: offsets)
        for id in removedIDs { budget.perLabel.removeValue(forKey: id) }
        save()
    }
    func addOrUpdateEvent(_ event: OshiEvent, newImage: UIImage? = nil, isImageDeleted: Bool = false) {
        if let index = events.firstIndex(where: { $0.id == event.id }) {
            var updated = event
            if isImageDeleted {
                if let old = updated.imageFileName { deleteEventImage(fileName: old) }
                updated.imageFileName = nil
            } else if let img = newImage {
                // 既存の写真がある場合は削除する（カウントが減る）
                let hadExistingPhoto = updated.imageFileName != nil
                if let old = updated.imageFileName { deleteEventImage(fileName: old) }
                
                // 新しい写真を追加する場合のみ制限チェック（既存の写真があった場合はカウントが変わらない）
                if hadExistingPhoto || canSavePhoto() {
                    updated.imageFileName = saveEventImage(img)
                } else {
                    // 制限に達している場合はエラーフラグを立てる
                    photoLimitReached = true
                    // 既存の写真を削除した場合は nil のまま、新規追加の場合は保存をスキップ
                }
            }
            events[index] = updated
        } else {
            var newEvent = event
            // 新規イベントで推しIDが設定されていない場合は選択中の推しIDを設定
            // 注意: OshiEventのoshiIDは必須なので、通常は既に設定されているはず
            // 念のため、もし設定されていない場合は選択中の推しIDを設定
            if newEvent.oshiID == UUID() || oshiProfiles.first(where: { $0.id == newEvent.oshiID }) == nil {
                newEvent.oshiID = selectedOshiID ?? oshiProfiles.first?.id ?? UUID()
            }
            // 新規イベントで写真を追加する場合のみ制限チェック
            if let img = newImage {
                if canSavePhoto() {
                    newEvent.imageFileName = saveEventImage(img)
                } else {
                    // 制限に達している場合はエラーフラグを立てる
                    photoLimitReached = true
                    // 写真なしで保存を続行
                }
            }
            events.append(newEvent)
        }
        save()
    }
    func deleteEvent(_ event: OshiEvent) {
        if let fileName = event.imageFileName { deleteEventImage(fileName: fileName) }
        events.removeAll { $0.id == event.id }
        save()
    }
    
    // Aggregation
    var totalAmount: Int { expenses.reduce(0) { $0 + $1.amount } }
    var totalIncome: Int { incomes.reduce(0) { $0 + $1.amount } }
    var totalOshiAmount: Int { expenses.filter { $0.isOshi }.reduce(0) { $0 + $1.amount } }
    func totalAmount(in interval: DateInterval) -> Int { expenses.filter { interval.contains($0.date) }.reduce(0) { $0 + $1.amount } }
    func totalIncome(in interval: DateInterval) -> Int { incomes.filter { interval.contains($0.date) }.reduce(0) { $0 + $1.amount } }
    func totalAmount(from start: Date, to end: Date, onlyLabelIDs: Set<UUID>? = nil) -> Int {
        expenses.filter { $0.date >= start && $0.date < end }.filter { exp in
            guard let ids = onlyLabelIDs else { return true }
            guard let id = exp.labelTagID else { return false }
            return ids.contains(id)
        }.reduce(0) { $0 + $1.amount }
    }
    func totalPerLabel(in interval: DateInterval) -> [(LabelTag, Int)] {
        var dict: [UUID: Int] = [:]
        for exp in expenses where interval.contains(exp.date) { if let id = exp.labelTagID { dict[id, default: 0] += exp.amount } }
        var result: [(LabelTag, Int)] = []
        for label in labels { if let value = dict[label.id], value > 0 { result.append((label, value)) } }
        return result.sorted { $0.1 > $1.1 }
    }
    func oshiProgress(for event: OshiEvent) -> (event: OshiEvent, expenses: [Expense], budget: Int?, spent: Int) {
        let related = expenses.filter { $0.eventID == event.id }
        let spent = related.reduce(0) { $0 + $1.amount }
        return (event, related, event.budget, spent)
    }
    
    // 写真の総数をカウント（無料版の制限チェック用）
    var totalPhotoCount: Int {
        let expensePhotos = expenses.filter { $0.imageFileName != nil }.count
        let incomePhotos = incomes.filter { $0.imageFileName != nil }.count
        let eventPhotos = events.filter { $0.imageFileName != nil }.count
        return expensePhotos + incomePhotos + eventPhotos
    }
    
    // 無料版の写真保存制限（50枚）
    private let freePhotoLimit = 50
    
    // 写真保存が可能かチェック
    func canSavePhoto() -> Bool {
        // プレミアムユーザーは無制限
        if isPremium {
            return true
        }
        // 無料ユーザーは50枚まで
        return totalPhotoCount < freePhotoLimit
    }
    
    // 推し活カテゴリの数をカウント（無料版の制限チェック用）
    var oshiLabelCount: Int {
        labels.filter { $0.isOshi }.count
    }
    
    // 無料版の推し活カテゴリ制限（1つまで）
    private let freeOshiLabelLimit = 1
    
    // 推し活カテゴリを追加できるかチェック
    func canAddOshiLabel() -> Bool {
        // プレミアムユーザーは無制限
        if isPremium {
            return true
        }
        // 無料ユーザーは1つまで
        return oshiLabelCount < freeOshiLabelLimit
    }
    
    // 推し活カテゴリ追加制限到達時のエラーフラグ
    @Published var oshiLabelLimitReached: Bool = false
    
    // Image & File
    private func saveExpenseImage(_ image: UIImage) -> String? {
        let fileName = UUID().uuidString + ".jpg"
        let fileURL = documentsDirectory.appendingPathComponent(fileName)
        if let data = image.jpegData(compressionQuality: 0.7) { try? data.write(to: fileURL); return fileName }
        return nil
    }
    func loadExpenseImage(fileName: String) -> UIImage? {
        let fileURL = documentsDirectory.appendingPathComponent(fileName)
        if let data = try? Data(contentsOf: fileURL) { return UIImage(data: data) }
        return nil
    }
    private func deleteExpenseImage(fileName: String) { try? FileManager.default.removeItem(at: documentsDirectory.appendingPathComponent(fileName)) }
    private func saveIncomeImage(_ image: UIImage) -> String? {
        let fileName = "income-" + UUID().uuidString + ".jpg"
        let fileURL = documentsDirectory.appendingPathComponent(fileName)
        if let data = image.jpegData(compressionQuality: 0.7) { try? data.write(to: fileURL); return fileName }
        return nil
    }
    func loadIncomeImage(fileName: String) -> UIImage? {
        let fileURL = documentsDirectory.appendingPathComponent(fileName)
        if let data = try? Data(contentsOf: fileURL) { return UIImage(data: data) }
        return nil
    }
    private func deleteIncomeImage(fileName: String) { try? FileManager.default.removeItem(at: documentsDirectory.appendingPathComponent(fileName)) }
    func saveEventImage(_ image: UIImage) -> String? {
        let fileName = UUID().uuidString + "_event.jpg"
        let fileURL = documentsDirectory.appendingPathComponent(fileName)
        if let data = image.jpegData(compressionQuality: 0.7) { try? data.write(to: fileURL); return fileName }
        return nil
    }
    func loadEventImage(fileName: String) -> UIImage? {
        let fileURL = documentsDirectory.appendingPathComponent(fileName)
        if let data = try? Data(contentsOf: fileURL) { return UIImage(data: data) }
        return nil
    }
    func deleteEventImage(fileName: String) { try? FileManager.default.removeItem(at: documentsDirectory.appendingPathComponent(fileName)) }
    
    // ラベルアイコン画像（プレミアム機能）
    func saveLabelIconImage(_ image: UIImage) -> String? {
        let fileName = "label-icon-" + UUID().uuidString + ".jpg"
        let fileURL = documentsDirectory.appendingPathComponent(fileName)
        if let data = image.jpegData(compressionQuality: 0.7) { try? data.write(to: fileURL); return fileName }
        return nil
    }
    func loadLabelIconImage(fileName: String) -> UIImage? {
        let fileURL = documentsDirectory.appendingPathComponent(fileName)
        if let data = try? Data(contentsOf: fileURL) { return UIImage(data: data) }
        return nil
    }
    func deleteLabelIconImage(fileName: String) { try? FileManager.default.removeItem(at: documentsDirectory.appendingPathComponent(fileName)) }
    
    // 背景画像
    func saveBackgroundImage(_ image: UIImage) {
        // 選択中の推しに背景画像を紐付けて保存
        if let oshiID = selectedOshiID,
           let index = oshiProfiles.firstIndex(where: { $0.id == oshiID }) {
            // 推し固有の背景画像として保存
            if let fileName = saveOshiBackgroundImage(image, for: oshiID) {
                oshiProfiles[index].backgroundImageFileName = fileName
            }
        }
        // グローバル背景画像としても保存（互換性のため）
        if let data = image.pngData() {
            try? data.write(to: backgroundImagePath)
        }
        DispatchQueue.main.async {
            self.backgroundImage = image
            self.theme.backgroundStyle = .image
            self.save()
        }
    }
    func loadBackgroundImage() {
        // 選択中の推しの背景画像を優先的に読み込む
        if let oshiID = selectedOshiID,
           let oshi = oshiProfiles.first(where: { $0.id == oshiID }),
           let bgFileName = oshi.backgroundImageFileName,
           let bgImage = loadOshiBackgroundImage(fileName: bgFileName) {
            DispatchQueue.main.async {
                self.backgroundImage = bgImage
                if self.theme.backgroundStyle != .image {
                    self.theme.backgroundStyle = .image
                }
            }
            return
        }

        // 推し固有の背景画像がない場合、グローバル背景画像を確認
        if FileManager.default.fileExists(atPath: backgroundImagePath.path) {
            if let data = try? Data(contentsOf: backgroundImagePath),
               let image = UIImage(data: data) {
                // グローバル背景画像が存在する場合、選択中の推しに紐付ける（マイグレーション）
                if let oshiID = selectedOshiID,
                   let index = oshiProfiles.firstIndex(where: { $0.id == oshiID }),
                   oshiProfiles[index].backgroundImageFileName == nil {
                    if let fileName = saveOshiBackgroundImage(image, for: oshiID) {
                        oshiProfiles[index].backgroundImageFileName = fileName
                    }
                }
                DispatchQueue.main.async {
                    self.backgroundImage = image
                    if self.theme.backgroundStyle != .image {
                        self.theme.backgroundStyle = .image
                    }
                }
            }
        } else {
            // 画像ファイルが存在しない場合、backgroundStyleを.themeColorに設定
            DispatchQueue.main.async {
                if self.theme.backgroundStyle == .image {
                    self.theme.backgroundStyle = .themeColor
                }
                self.backgroundImage = nil
            }
        }
    }
    func removeBackgroundImage() {
        // 選択中の推しの背景画像ファイル名もクリア
        if let oshiID = selectedOshiID,
           let index = oshiProfiles.firstIndex(where: { $0.id == oshiID }) {
            if let bgFileName = oshiProfiles[index].backgroundImageFileName {
                deleteOshiBackgroundImage(fileName: bgFileName)
            }
            oshiProfiles[index].backgroundImageFileName = nil
        }
        try? FileManager.default.removeItem(at: backgroundImagePath)
        DispatchQueue.main.async {
            self.backgroundImage = nil
            self.theme.backgroundStyle = .themeColor
            self.save()
        }
    }
    
    // MARK: - Oshi Profile Management
    
    /// デフォルト推しを作成
    private func createDefaultOshi() {
        let defaultOshi = OshiProfile(
            name: "推し",
            themeColorHex: theme.primaryColorHex,
            fontStyle: theme.fontStyle,
            budget: 0
        )
        oshiProfiles.append(defaultOshi)
        selectedOshiID = defaultOshi.id
        save()
    }
    
    /// 既存データをデフォルト推しに紐付け（初回マイグレーション）
    private func migrateExistingDataToDefaultOshi() {
        guard let defaultOshiID = oshiProfiles.first?.id else { return }

        var needsSave = false

        // 既存の推し活支出をデフォルト推しに紐付け
        for i in 0..<expenses.count {
            if expenses[i].isOshi && expenses[i].oshiID == nil {
                expenses[i].oshiID = defaultOshiID
                needsSave = true
            }
        }

        // 既存の推し活イベントをデフォルト推しに紐付け
        // 旧バージョンのデータはプレースホルダーIDでデコードされているので、それを置換
        for i in 0..<events.count {
            if events[i].oshiID == OshiEvent.migrationPlaceholderID {
                events[i].oshiID = defaultOshiID
                needsSave = true
            }
        }

        // 既存の推し活カテゴリをデフォルト推しに紐付け
        for i in 0..<labels.count {
            if labels[i].isOshi && labels[i].oshiID == nil {
                labels[i].oshiID = defaultOshiID
                needsSave = true
            }
        }

        if needsSave {
            save()
        }
    }
    
    /// 選択中の推しを取得
    var selectedOshi: OshiProfile? {
        guard let id = selectedOshiID else { return nil }
        return oshiProfiles.first { $0.id == id }
    }
    
    /// 推しを追加
    func addOshi(_ oshi: OshiProfile) {
        oshiProfiles.append(oshi)
        selectedOshiID = oshi.id
        save()
    }
    
    /// 推しを更新
    func updateOshi(_ oshi: OshiProfile, updateTheme: Bool = true) {
        guard let index = oshiProfiles.firstIndex(where: { $0.id == oshi.id }) else { return }
        oshiProfiles[index] = oshi
        
        // 選択中の推しが更新された場合はテーマも更新
        // ただし、フォント変更時など、呼び出し側で既にテーマを更新している場合はスキップ
        if oshi.id == selectedOshiID && updateTheme {
            updateThemeFromSelectedOshi()
        }
        
        save()
    }
    
    /// 推しを削除（過去の記録は残す）
    func deleteOshi(_ oshi: OshiProfile) {
        guard let index = oshiProfiles.firstIndex(where: { $0.id == oshi.id }) else { return }
        
        // アイコン画像を削除
        if let iconFileName = oshi.iconImageFileName {
            deleteOshiIconImage(fileName: iconFileName)
        }
        
        // 背景画像を削除
        if let bgFileName = oshi.backgroundImageFileName {
            deleteOshiBackgroundImage(fileName: bgFileName)
        }
        
        // 推しプロファイルを削除
        oshiProfiles.remove(at: index)
        
        // 選択中の推しが削除された場合は、別の推しを選択
        if oshi.id == selectedOshiID {
            selectedOshiID = oshiProfiles.first?.id
        }
        
        save()
    }
    
    /// 選択中の推しの設定をテーマに反映
    func updateThemeFromSelectedOshi() {
        guard let oshi = selectedOshi else { return }
        
        // themeオブジェクト全体を再作成して@Publishedが通知されるようにする
        var updatedTheme = theme
        updatedTheme.primaryColorHex = oshi.themeColorHex
        updatedTheme.fontStyle = oshi.fontStyle
        
        // ★ 修正: 推しごとに背景画像を独立管理（グローバル背景へのフォールバックを廃止）
        if let bgFileName = oshi.backgroundImageFileName,
           let bgImage = loadOshiBackgroundImage(fileName: bgFileName) {
            // 推し固有の背景画像がある場合はそれを使用
            backgroundImage = bgImage
            updatedTheme.backgroundStyle = .image
        } else {
            // 推し固有の背景画像がない場合はテーマカラーを使用
            backgroundImage = nil
            updatedTheme.backgroundStyle = .themeColor
        }
        
        // themeオブジェクト全体を再代入して@Publishedが通知されるようにする
        theme = updatedTheme
        
        save()
    }
    
    /// 推しのアイコン画像を保存
    func saveOshiIconImage(_ image: UIImage, for oshiID: UUID) -> String? {
        let fileName = "oshi-icon-\(oshiID.uuidString).jpg"
        let fileURL = documentsDirectory.appendingPathComponent(fileName)
        if let data = image.jpegData(compressionQuality: 0.7) {
            try? data.write(to: fileURL)
            return fileName
        }
        return nil
    }
    
    /// 推しのアイコン画像を読み込み
    func loadOshiIconImage(fileName: String) -> UIImage? {
        let fileURL = documentsDirectory.appendingPathComponent(fileName)
        if let data = try? Data(contentsOf: fileURL) {
            return UIImage(data: data)
        }
        return nil
    }
    
    /// 推しのアイコン画像を削除
    func deleteOshiIconImage(fileName: String) {
        try? FileManager.default.removeItem(at: documentsDirectory.appendingPathComponent(fileName))
    }
    
    /// 推しの背景画像を保存
    /// ★ 修正: PNG→JPEG(0.8)に変更（ファイルサイズ削減・メモリ使用量削減）
    func saveOshiBackgroundImage(_ image: UIImage, for oshiID: UUID) -> String? {
        // 旧PNGファイルがあれば削除
        let oldPngFileName = "oshi-bg-\(oshiID.uuidString).png"
        let oldPngURL = documentsDirectory.appendingPathComponent(oldPngFileName)
        if FileManager.default.fileExists(atPath: oldPngURL.path) {
            try? FileManager.default.removeItem(at: oldPngURL)
        }

        let fileName = "oshi-bg-\(oshiID.uuidString).jpg"
        let fileURL = documentsDirectory.appendingPathComponent(fileName)
        if let data = image.jpegData(compressionQuality: 0.8) {
            try? data.write(to: fileURL)
            return fileName
        }
        return nil
    }
    
    /// 推しの背景画像を読み込み
    func loadOshiBackgroundImage(fileName: String) -> UIImage? {
        let fileURL = documentsDirectory.appendingPathComponent(fileName)
        if let data = try? Data(contentsOf: fileURL) {
            return UIImage(data: data)
        }
        return nil
    }
    
    /// 推しの背景画像を削除
    func deleteOshiBackgroundImage(fileName: String) {
        try? FileManager.default.removeItem(at: documentsDirectory.appendingPathComponent(fileName))
    }
    
    /// 選択中の推しの支出総額を取得
    var selectedOshiTotalAmount: Int {
        guard let oshiID = selectedOshiID else { return 0 }
        return expenses
            .filter { $0.isOshi && $0.oshiID == oshiID }
            .reduce(0) { $0 + $1.amount }
    }
    
    /// 選択中の推しのイベント一覧を取得
    var selectedOshiEvents: [OshiEvent] {
        guard let oshiID = selectedOshiID else { return [] }
        return events.filter { $0.oshiID == oshiID }
    }
    
    /// 選択中の推しのカテゴリ一覧を取得（推し活カテゴリのみ）
    var selectedOshiLabels: [LabelTag] {
        guard let oshiID = selectedOshiID else { return [] }
        return labels.filter { $0.isOshi && $0.oshiID == oshiID }
    }
    
    // Persistence
    private struct Snapshot: Codable {
        var expenses: [Expense]
        var labels: [LabelTag]
        var events: [OshiEvent]
        var budget: Budget
        var theme: AppTheme
        var incomes: [Income]?
        var incomeColorHex: String?
        var incomeEmoji: String?
        var startOfWeek: StartOfWeek?
        var isOshiMessageEnabled: Bool?
        var oshiProfiles: [OshiProfile]?
        var selectedOshiID: UUID?
    }
    func save() {
        let s = Snapshot(expenses: expenses, labels: labels, events: events, budget: budget, theme: theme, incomes: incomes, incomeColorHex: incomeColorHex, incomeEmoji: incomeEmoji, startOfWeek: startOfWeek, isOshiMessageEnabled: isOshiMessageEnabled, oshiProfiles: oshiProfiles, selectedOshiID: selectedOshiID)
        do {
            let data = try JSONEncoder().encode(s)
            try data.write(to: dataFileURL, options: [.atomic])
            // デバイスロック時にファイルを暗号化（初回ロック解除後はアクセス可能）
            try FileManager.default.setAttributes(
                [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication],
                ofItemAtPath: dataFileURL.path
            )
        } catch { print("Failed to save: \(error)") }
        // ウィジェット用データを更新
        updateWidgetData()
    }

    /// ウィジェットに表示するデータをApp Group共有コンテナに書き出す
    private func updateWidgetData() {
        guard let containerURL = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: "group.com.mycolor.shared"
        ) else { return }

        let calendar = Calendar.current
        let startOfMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: Date()))!
        let endOfMonth = calendar.date(byAdding: .month, value: 1, to: startOfMonth)!
        let monthlySpent = expenses.filter { $0.date >= startOfMonth && $0.date < endOfMonth }.reduce(0) { $0 + $1.amount }

        // 次のイベント
        let nextEvent = selectedOshiEvents
            .filter { $0.date >= Date() || calendar.isDate($0.date, inSameDayAs: Date()) }
            .sorted(by: { $0.date < $1.date })
            .first

        let widgetData = WidgetSharedData(
            oshiName: selectedOshi?.name ?? "推し",
            totalOshiAmount: selectedOshiTotalAmount,
            themeColorHex: theme.primaryColorHex,
            nextEventTitle: nextEvent?.title,
            nextEventDate: nextEvent?.date,
            rankTitle: getOshiMessage().title,
            monthlySpent: monthlySpent,
            monthlyBudget: budget.monthly
        )

        let fileURL = containerURL.appendingPathComponent("widget_data.json")
        if let data = try? JSONEncoder().encode(widgetData) {
            try? data.write(to: fileURL, options: [.atomic])
        }

        // ウィジェットの更新をリクエスト（WidgetKitが利用可能な場合）
        if #available(iOS 14.0, *) {
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    /// ウィジェット共有用データ構造
    private struct WidgetSharedData: Codable {
        let oshiName: String
        let totalOshiAmount: Int
        let themeColorHex: String
        let nextEventTitle: String?
        let nextEventDate: Date?
        let rankTitle: String
        let monthlySpent: Int
        let monthlyBudget: Int
    }

    func load() {
        if let data = try? Data(contentsOf: dataFileURL), let s = try? JSONDecoder().decode(Snapshot.self, from: data) { self.applySnapshot(s); return }
        if let data = UserDefaults.standard.data(forKey: legacyStorageKey), let s = try? JSONDecoder().decode(Snapshot.self, from: data) { self.applySnapshot(s); save() }
    }
    private func applySnapshot(_ s: Snapshot) {
        self.expenses = s.expenses
        for index in 0..<self.expenses.count {
            if let labelID = self.expenses[index].labelTagID, let label = s.labels.first(where: { $0.id == labelID }), label.isOshi { self.expenses[index].isOshi = true }
        }
        self.labels = s.labels
        self.events = s.events
        self.budget = s.budget
        self.incomes = s.incomes ?? []
        self.incomeColorHex = s.incomeColorHex ?? "#34C759"
        self.incomeEmoji = s.incomeEmoji ?? "💰"
        self.startOfWeek = s.startOfWeek ?? .sunday
        self.isOshiMessageEnabled = s.isOshiMessageEnabled ?? true
        self.oshiProfiles = s.oshiProfiles ?? []
        self.selectedOshiID = s.selectedOshiID
        
        // まず、スナップショットから読み込んだテーマを設定（フォールバック用）
        self.theme = s.theme
        
        // 推しプロファイルが読み込まれた後、選択中の推しのテーマを反映
        // updateThemeFromSelectedOshi()を使用して、確実に@Publishedが通知されるようにする
        // メインスレッドで実行し、すべてのデータが読み込まれた後に確実に反映されるようにする
        DispatchQueue.main.async {
            if self.selectedOshiID != nil {
                self.updateThemeFromSelectedOshi()
            }
            // selectedOshiIDがnilの場合は、スナップショットから読み込んだテーマを使用
            // （既に上で設定済み）
        }
    }
}
