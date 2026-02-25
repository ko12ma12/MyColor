import SwiftUI
import StoreKit

// 利用規約・プライバシーポリシーのURL
private let termsOfServiceURLString: String = "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/"
private let privacyPolicyURLString: String = "https://note.com/aiprompt_lab/n/n27be8aea3f2b"

struct PremiumPurchaseView: View {
    @EnvironmentObject private var appData: AppData
    @Environment(\.dismiss) private var dismiss
    @StateObject private var subscriptionManager = SubscriptionManager.shared
    
    @State private var products: [Product] = []
    @State private var isLoadingProducts = false
    @State private var isPurchasing = false
    @State private var showError = false
    @State private var errorMessage = ""
    @State private var selectedProductID: String? = nil
    
    var body: some View {
        NavigationStack {
            AppBackgroundView {
                ScrollView {
                    VStack(spacing: 24) {
                        // ヘッダー
                        VStack(spacing: 12) {
                            Image(systemName: "crown.fill")
                                .font(.system(size: 60))
                                .foregroundColor(.yellow)
                            
                            Text("プレミアム")
                                .font(appData.theme.font(size: 34, weight: .bold, relativeTo: .largeTitle))
                                .foregroundColor(appData.theme.primaryColor)
                            
                            if appData.isPremium {
                                Text("プレミアム機能を利用中です")
                                    .font(appData.theme.font(relativeTo: .subheadline))
                                    .foregroundColor(.green)
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 8)
                                    .background(Color.green.opacity(0.1))
                                    .clipShape(Capsule())
                            } else {
                                        if subscriptionManager.isEligibleForTrial {
                                    Text("7日間無料でお試し")
                                        .font(appData.theme.font(size: 13, weight: .bold))
                                        .foregroundColor(.white)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 6)
                                        .background(
                                            LinearGradient(
                                                colors: [.orange, .pink],
                                                startPoint: .leading,
                                                endPoint: .trailing
                                            )
                                        )
                                        .clipShape(Capsule())
                                }

                                Text("推し活をもっと楽しく、便利に")
                                    .font(appData.theme.font(relativeTo: .subheadline))
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding(.top, 20)
                        
                        // 機能一覧
                        VStack(alignment: .leading, spacing: 16) {
                            Text("プレミアム機能")
                                .font(appData.theme.font(relativeTo: .headline))
                                .foregroundColor(appData.theme.textColor)
                            
                            FeatureRow(icon: "xmark.circle.fill", title: "広告非表示", description: "広告を完全に非表示にできます", isPremium: appData.isPremium)
                            FeatureRow(icon: "person.2.fill", title: "複数推し活管理", description: "推し活カテゴリを無制限に追加", isPremium: appData.isPremium)
                            FeatureRow(icon: "photo.fill", title: "写真保存無制限", description: "写真を無制限に保存できます", isPremium: appData.isPremium)
                            FeatureRow(icon: "textformat", title: "フォント追加", description: "お好みのフォントを選択", isPremium: appData.isPremium)
                            FeatureRow(icon: "camera.fill", title: "アイコン写真", description: "カテゴリに写真を設定できます", isPremium: appData.isPremium)
                        }
                        .padding()
                        .background(.ultraThinMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        
                        // 価格と購入ボタン
                        if !appData.isPremium {
                            VStack(spacing: 16) {
                                if isLoadingProducts {
                                    ProgressView()
                                        .padding()
                                } else if !products.isEmpty {
                                    // 月額・年額プランを表示
                                    VStack(spacing: 12) {
                                        let monthlyProduct = products.first { $0.id == "com.mycolor.premium_monthly" }
                                        let yearlyProduct = products.first { $0.id == "com.mycolor.premium_yearly" }
                                        
                                        // 両方のプランがある場合
                                        if let monthly = monthlyProduct, let yearly = yearlyProduct {
                                            HStack(spacing: 12) {
                                                // 月額プラン
                                                SubscriptionPlanCard(
                                                    product: monthly,
                                                    isSelected: selectedProductID == monthly.id || (selectedProductID == nil && monthly.id == "com.mycolor.premium_monthly"),
                                                    onSelect: { selectedProductID = monthly.id },
                                                    isYearly: false
                                                )
                                                
                                                // 年額プラン
                                                SubscriptionPlanCard(
                                                    product: yearly,
                                                    isSelected: selectedProductID == yearly.id,
                                                    onSelect: { selectedProductID = yearly.id },
                                                    isYearly: true
                                                )
                                            }
                                        } else if let monthly = monthlyProduct {
                                            // 月額プランのみ
                                            SubscriptionPlanCard(
                                                product: monthly,
                                                isSelected: selectedProductID == monthly.id || selectedProductID == nil,
                                                onSelect: { selectedProductID = monthly.id },
                                                isYearly: false
                                            )
                                        } else if let yearly = yearlyProduct {
                                            // 年額プランのみ
                                            SubscriptionPlanCard(
                                                product: yearly,
                                                isSelected: selectedProductID == yearly.id || selectedProductID == nil,
                                                onSelect: { selectedProductID = yearly.id },
                                                isYearly: true
                                            )
                                        } else if let product = products.first {
                                            // その他の製品（フォールバック）
                                            SubscriptionPlanCard(
                                                product: product,
                                                isSelected: selectedProductID == product.id || selectedProductID == nil,
                                                onSelect: { selectedProductID = product.id },
                                                isYearly: product.id == "com.mycolor.premium_yearly"
                                            )
                                        }
                                    }
                                    
                                    // 購入ボタン
                                    Button {
                                        let productID = selectedProductID ?? products.first?.id ?? "com.mycolor.premium_monthly"
                                        if let selectedProduct = products.first(where: { $0.id == productID }) {
                                            Task {
                                                await purchaseProduct(selectedProduct)
                                            }
                                        } else {
                                            // 製品が選択されていない場合のエラー
                                            errorMessage = "製品を選択してください"
                                            showError = true
                                        }
                                    } label: {
                                        HStack {
                                            if isPurchasing {
                                                ProgressView()
                                                    .tint(.white)
                                            } else {
                                                let isTrialEligible = subscriptionManager.isEligibleForTrial && (selectedProductID ?? "com.mycolor.premium_monthly") == "com.mycolor.premium_monthly"
                                                Text(isTrialEligible ? "無料で始める" : "プレミアムを購入")
                                                    .fontWeight(.bold)
                                            }
                                        }
                                        .frame(maxWidth: .infinity)
                                        .padding()
                                        .background(
                                            subscriptionManager.isEligibleForTrial && (selectedProductID ?? "com.mycolor.premium_monthly") == "com.mycolor.premium_monthly"
                                            ? LinearGradient(colors: [.orange, .pink], startPoint: .leading, endPoint: .trailing)
                                            : LinearGradient(colors: [appData.theme.primaryColor, appData.theme.primaryColor], startPoint: .leading, endPoint: .trailing)
                                        )
                                        .foregroundColor(.white)
                                        .clipShape(RoundedRectangle(cornerRadius: 12))
                                    }
                                    .disabled(isPurchasing || products.isEmpty)
                                    
                                    Button {
                                        Task {
                                            await subscriptionManager.restorePurchases()
                                        }
                                    } label: {
                                        Text("購入を復元")
                                            .font(appData.theme.font(relativeTo: .subheadline))
                                            .foregroundColor(.secondary)
                                    }
                                    
                                    // 利用規約・プライバシーポリシーリンク（より目立つように改善）
                                    if let privacyURL = URL(string: privacyPolicyURLString),
                                       let termsURL = URL(string: termsOfServiceURLString) {
                                        VStack(spacing: 8) {
                                            HStack(spacing: 8) {
                                                Link("利用規約", destination: termsURL)
                                                    .font(appData.theme.font(size: 12, relativeTo: .caption))
                                                    .foregroundColor(appData.theme.primaryColor)
                                                
                                                Text("|")
                                                    .font(appData.theme.font(size: 12, relativeTo: .caption))
                                                    .foregroundColor(.secondary)
                                                
                                                Link("プライバシーポリシー", destination: privacyURL)
                                                    .font(appData.theme.font(size: 12, relativeTo: .caption))
                                                    .foregroundColor(appData.theme.primaryColor)
                                            }
                                        }
                                        .padding(.top, 8)
                                    }
                                } else {
                                    VStack(spacing: 12) {
                                        Text("製品情報の読み込みに失敗しました")
                                            .font(appData.theme.font(relativeTo: .subheadline))
                                            .foregroundColor(.secondary)
                                        
                                        if let error = subscriptionManager.errorMessage {
                                            Text(error)
                                                .font(appData.theme.font(relativeTo: .caption))
                                                .foregroundColor(.red)
                                                .multilineTextAlignment(.leading)
                                                .padding()
                                                .background(Color.red.opacity(0.1))
                                                .clipShape(RoundedRectangle(cornerRadius: 8))
                                        }
                                        
                                        Button {
                                            Task {
                                                await loadProducts()
                                            }
                                        } label: {
                                            Text("再試行")
                                                .font(appData.theme.font(relativeTo: .subheadline))
                                                .foregroundColor(appData.theme.primaryColor)
                                        }
                                    }
                                }
                            }
                            .padding()
                            .background(.ultraThinMaterial)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                        } else {
                            // プレミアムユーザー向けメッセージ
                            VStack(spacing: 12) {
                                Text("ありがとうございます！")
                                    .font(appData.theme.font(relativeTo: .headline))
                                    .foregroundColor(appData.theme.primaryColor)
                                
                                Text("プレミアム機能を引き続きお楽しみください")
                                    .font(appData.theme.font(relativeTo: .subheadline))
                                    .foregroundColor(.secondary)
                                    .multilineTextAlignment(.center)
                            }
                            .padding()
                            .background(.ultraThinMaterial)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                        }
                        
                        Color.clear.frame(height: 50)
                    }
                    .padding()
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("プレミアム")
            .navigationBarTitleDisplayMode(.inline)
            .task {
                await loadProducts()
                await subscriptionManager.checkTrialEligibility()
            }
            .onChange(of: subscriptionManager.isPremium) { _, newIsPremium in
                if newIsPremium {
                    // プレミアムになったらAppDataも更新（念のため）
                    appData.isPremium = true
                    // 少し遅延してから画面を閉じる（ユーザーが成功を確認できるように）
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                        dismiss()
                    }
                }
            }
            .onChange(of: subscriptionManager.errorMessage) { _, newError in
                if let newError = newError, !newError.isEmpty {
                    errorMessage = newError
                    showError = true
                }
            }
            .alert("エラー", isPresented: $showError) {
                Button("OK") {
                    subscriptionManager.errorMessage = nil
                }
            } message: {
                Text(errorMessage)
            }
        }
    }
    
    private func loadProducts() async {
        isLoadingProducts = true
        let loadedProducts = await subscriptionManager.loadProducts()
        await MainActor.run {
            products = loadedProducts
            // デフォルトで月額プランを選択（年額プランが読み込まれていない場合も考慮）
            if selectedProductID == nil {
                // 月額プランを優先的に選択
                if let monthlyProduct = loadedProducts.first(where: { $0.id == "com.mycolor.premium_monthly" }) {
                    selectedProductID = monthlyProduct.id
                } else if let firstProduct = loadedProducts.first {
                    selectedProductID = firstProduct.id
                }
            }
            isLoadingProducts = false
        }
    }
    
    private func purchaseProduct(_ product: Product) async {
        isPurchasing = true
        errorMessage = "" // エラーメッセージをクリア
        
        let success = await subscriptionManager.purchase(product)
        await MainActor.run {
            isPurchasing = false
            if !success {
                // エラーメッセージを取得（ユーザーキャンセルの場合は表示しない）
                if let error = subscriptionManager.errorMessage, !error.isEmpty {
                    errorMessage = error
                    showError = true
                } else if subscriptionManager.errorMessage == nil {
                    // エラーメッセージがない場合は一般的なメッセージ
                    errorMessage = "購入に失敗しました。もう一度お試しください。"
                    showError = true
                }
            } else {
                // 購入成功
                HapticManager.shared.success()
            }
        }
    }
}

// 機能行のコンポーネント
struct FeatureRow: View {
    @EnvironmentObject var appData: AppData
    let icon: String
    let title: String
    let description: String
    let isPremium: Bool
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(appData.theme.font(relativeTo: .title3))
                .foregroundColor(isPremium ? .yellow : .gray)
                .frame(width: 32)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(appData.theme.font(size: 17, weight: .medium, relativeTo: .body))
                    .foregroundColor(.primary)
                
                Text(description)
                    .font(appData.theme.font(relativeTo: .caption))
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            if isPremium {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.green)
            }
        }
    }
}

// サブスクリプションプランカード
struct SubscriptionPlanCard: View {
    @EnvironmentObject var appData: AppData
    let product: Product?
    let isSelected: Bool
    let onSelect: () -> Void
    let isYearly: Bool
    
    var body: some View {
        Button(action: onSelect) {
            VStack(spacing: 8) {
                if isYearly {
                    // 年額プラン：お得バッジ
                    HStack(spacing: 4) {
                        Image(systemName: "star.fill")
                            .font(.system(size: 10))
                        Text("お得")
                            .font(appData.theme.font(size: 10, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.orange)
                    .clipShape(Capsule())
                }
                
                Text(isYearly ? "年額" : "月額")
                    .font(appData.theme.font(relativeTo: .caption))
                    .foregroundColor(.secondary)

                if let product = product {
                    if !isYearly && SubscriptionManager.shared.isEligibleForTrial {
                        Text("7日間無料")
                            .font(appData.theme.font(size: 11, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(
                                LinearGradient(colors: [.orange, .pink], startPoint: .leading, endPoint: .trailing)
                            )
                            .clipShape(Capsule())
                    }

                    Text(product.displayPrice)
                        .font(appData.theme.font(size: 24, weight: .bold))
                        .foregroundColor(isSelected ? appData.theme.primaryColor : .primary)
                    
                    if isYearly {
                        // 月額換算を表示
                        if let monthlyPrice = calculateMonthlyPrice(from: product.displayPrice) {
                            Text("月額換算 \(monthlyPrice)円")
                                .font(appData.theme.font(size: 11))
                                .foregroundColor(.secondary)
                        }
                        Text("約17%お得")
                            .font(appData.theme.font(size: 11, weight: .medium))
                            .foregroundColor(.orange)
                    } else if SubscriptionManager.shared.isEligibleForTrial {
                        Text("→ \(product.displayPrice)/月")
                            .font(appData.theme.font(size: 11))
                            .foregroundColor(.secondary)
                    }
                } else {
                    Text("読み込み中...")
                        .font(appData.theme.font(relativeTo: .caption))
                        .foregroundColor(.secondary)
                }
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(isSelected ? appData.theme.primaryColor.opacity(0.1) : Color(.systemGray6))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? appData.theme.primaryColor : Color.clear, lineWidth: 2)
            )
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    private func calculateMonthlyPrice(from priceString: String) -> String? {
        // 価格文字列から数値を抽出（例: "¥6,000" → 6000）
        let numericString = priceString.replacingOccurrences(of: "[^0-9]", with: "", options: .regularExpression)
        if let price = Int(numericString) {
            let monthly = price / 12
            return String(monthly)
        }
        return nil
    }
}
