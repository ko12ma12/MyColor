import Foundation
import StoreKit
import SwiftUI
import Combine

/// サブスクリプション管理クラス
/// StoreKit 2を使用してプレミアム機能の購読状態を管理
final class SubscriptionManager: ObservableObject {
    static let shared = SubscriptionManager()
    
    // プレミアム状態
    @Published var isPremium: Bool = false
    @Published var isLoading: Bool = false
    @Published var errorMessage: String? = nil

    // トライアル状態
    @Published var isTrialActive: Bool = false
    @Published var isEligibleForTrial: Bool = false
    
    // StoreKit 2の製品ID（月額・年額）
    private let subscriptionProductIDs = [
        "com.mycolor.premium_monthly",
        "com.mycolor.premium_yearly"
    ]
    
    // StoreKit 2の更新リスナー
    private var updateListenerTask: Task<Void, Error>?
    
    private init() {
        // サブスクリプション更新を監視
        updateListenerTask = listenForTransactions()

        // アプリ起動時に購読状態を確認
        Task {
            await checkSubscriptionStatus()
            await checkTrialEligibility()
        }
    }
    
    deinit {
        updateListenerTask?.cancel()
    }
    
    /// 購読状態を確認
    @MainActor
    func checkSubscriptionStatus() async {
        isLoading = true
        errorMessage = nil
        
        // 現在の取引状態を確認
        var hasActiveSubscription = false
        
        // StoreKit 2で全ての取引を確認
        var trialActive = false

        for await result in Transaction.currentEntitlements {
            switch result {
            case .verified(let transaction):
                // 月額・年額のいずれかの製品IDの取引があるかチェック
                if subscriptionProductIDs.contains(transaction.productID) {
                    // 取引が有効かチェック（期限切れでない）
                    let now = Date()
                    if let expirationDate = transaction.expirationDate {
                        if expirationDate > now {
                            hasActiveSubscription = true

                            // トライアル中かを判定
                            if transaction.offerType == .introductory {
                                trialActive = true
                            }
                        }
                    } else {
                        // 期限がない場合は永久購入（今回はサブスクのみ）
                        hasActiveSubscription = true
                    }
                }
            case .unverified:
                break
            }
        }

        isPremium = hasActiveSubscription
        isTrialActive = trialActive
        isLoading = false
    }
    
    /// 製品情報を取得
    @MainActor
    func loadProducts() async -> [Product] {
        isLoading = true
        errorMessage = nil
        
        do {
            let products = try await Product.products(for: subscriptionProductIDs)
            isLoading = false
            
            if products.isEmpty {
                let productIDsString = subscriptionProductIDs.joined(separator: ", ")
                let detailedError = """
                製品が見つかりませんでした。
                
                製品ID: \(productIDsString)
                
                【確認事項】
                1. Xcodeで「File」→「New」→「File...」から「StoreKit Configuration File」を作成
                2. 製品ID「\(productIDsString)」を設定
                3. 「Product」→「Scheme」→「Edit Scheme...」→「Run」→「Options」タブでStoreKit Configurationファイルを選択
                4. アプリを再ビルド・実行
                """
                errorMessage = detailedError
                print("❌ StoreKit: 製品が見つかりませんでした。製品ID: \(productIDsString)")
            }
            
            return products
        } catch {
            let productIDsString = subscriptionProductIDs.joined(separator: ", ")
            let detailedError = """
            製品情報の取得に失敗しました
            
            製品ID: \(productIDsString)
            エラー: \(error.localizedDescription)
            
            【確認事項】
            1. StoreKit Configurationファイルが作成されているか
            2. スキームでStoreKit Configurationが選択されているか
            3. 製品IDが正しく設定されているか
            4. ネットワーク接続を確認
            """
            errorMessage = detailedError
            print("❌ StoreKit Error: \(error)")
            isLoading = false
            return []
        }
    }
    
    /// 購入を実行
    @MainActor
    func purchase(_ product: Product) async -> Bool {
        isLoading = true
        errorMessage = nil
        
        do {
            let result = try await product.purchase()
            
            switch result {
            case .success(let verification):
                switch verification {
                case .verified(let transaction):
                    // 取引が確認できた
                    await transaction.finish()
                    // 購読状態を更新
                    await checkSubscriptionStatus()
                    isLoading = false
                    return true
                    
                case .unverified:
                    errorMessage = "購入の確認に失敗しました"
                    isLoading = false
                    return false
                }
                
            case .userCancelled:
                errorMessage = nil // キャンセルはエラーではない
                isLoading = false
                return false
                
            case .pending:
                errorMessage = "購入が保留中です"
                isLoading = false
                return false
                
            @unknown default:
                errorMessage = "予期しないエラーが発生しました"
                isLoading = false
                return false
            }
        } catch {
            errorMessage = "購入に失敗しました: \(error.localizedDescription)"
            isLoading = false
            return false
        }
    }
    
    /// 購読を復元（他のデバイスで購入した場合など）
    @MainActor
    func restorePurchases() async {
        isLoading = true
        errorMessage = nil
        
        do {
            try await AppStore.sync()
            await checkSubscriptionStatus()
        } catch {
            errorMessage = "復元に失敗しました: \(error.localizedDescription)"
        }
        
        isLoading = false
    }
    
    /// トライアル対象かを確認
    @MainActor
    func checkTrialEligibility() async {
        do {
            let products = try await Product.products(for: subscriptionProductIDs)
            if let monthlyProduct = products.first(where: { $0.id == "com.mycolor.premium_monthly" }) {
                let eligible = await monthlyProduct.subscription?.isEligibleForIntroOffer ?? false
                isEligibleForTrial = eligible
            }
        } catch {
            print("❌ Trial eligibility check failed: \(error)")
            isEligibleForTrial = false
        }
    }

    /// 取引の更新を監視（バックグラウンドでの更新も検知）
    private func listenForTransactions() -> Task<Void, Error> {
        return Task.detached { @MainActor in
            for await result in Transaction.updates {
                let transaction = try? self.checkVerified(result)
                
                if let transaction = transaction {
                    // 取引を完了させる
                    await transaction.finish()
                    
                    // 購読状態を更新
                    await self.checkSubscriptionStatus()
                }
                // 検証失敗は無視（エラーハンドリングは必要に応じて追加）
            }
        }
    }
    
    /// 取引の検証（非同期コンテキストから呼び出し可能）
    @MainActor
    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified:
            throw SubscriptionError.unverifiedTransaction
        case .verified(let safe):
            return safe
        }
    }
}

/// サブスクリプションエラー
enum SubscriptionError: Error {
    case unverifiedTransaction
}
