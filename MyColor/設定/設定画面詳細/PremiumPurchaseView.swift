import SwiftUI
import StoreKit

// 利用規約・プライバシーポリシーのURL
private let termsOfServiceURLString: String = "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/"
private let privacyPolicyURLString: String = "https://ko12ma12.github.io/MyColor/privacy.html"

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

                            Text(L("premium_title", "プレミアム"))
                                .font(appData.theme.font(size: 34, weight: .bold, relativeTo: .largeTitle))
                                .foregroundColor(appData.theme.primaryColor)

                            if appData.isPremium {
                                Text(L("premium_active", "プレミアム機能を利用中です"))
                                    .font(appData.theme.font(relativeTo: .subheadline))
                                    .foregroundColor(.green)
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 8)
                                    .background(Color.green.opacity(0.1))
                                    .clipShape(Capsule())
                            } else {
                                Text(L("premium_subtitle", "推し活をもっと楽しく、便利に"))
                                    .font(appData.theme.font(relativeTo: .subheadline))
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding(.top, 20)

                        // 機能一覧
                        VStack(alignment: .leading, spacing: 16) {
                            Text(L("premium_features_header", "プレミアム機能"))
                                .font(appData.theme.font(relativeTo: .headline))
                                .foregroundColor(appData.theme.textColor)

                            FeatureRow(icon: "xmark.circle.fill", title: L("premium_feature_no_ads", "広告非表示"), description: L("premium_feature_no_ads_desc", "広告を完全に非表示にできます"), isPremium: appData.isPremium)
                            FeatureRow(icon: "person.2.fill", title: L("premium_feature_multi_oshi", "複数推し活管理"), description: L("premium_feature_multi_oshi_desc", "推し活カテゴリを無制限に追加"), isPremium: appData.isPremium)
                            FeatureRow(icon: "photo.fill", title: L("premium_feature_unlimited_photos", "写真保存無制限"), description: L("premium_feature_unlimited_photos_desc", "写真を無制限に保存できます"), isPremium: appData.isPremium)
                            FeatureRow(icon: "textformat", title: L("premium_feature_fonts", "フォント追加"), description: L("premium_feature_fonts_desc", "お好みのフォントを選択"), isPremium: appData.isPremium)
                            FeatureRow(icon: "camera.fill", title: L("premium_feature_icon_photo", "アイコン写真"), description: L("premium_feature_icon_photo_desc", "カテゴリに写真を設定できます"), isPremium: appData.isPremium)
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
                                                SubscriptionPlanCard(
                                                    product: monthly,
                                                    isSelected: selectedProductID == monthly.id || (selectedProductID == nil && monthly.id == "com.mycolor.premium_monthly"),
                                                    onSelect: { selectedProductID = monthly.id },
                                                    isYearly: false
                                                )

                                                SubscriptionPlanCard(
                                                    product: yearly,
                                                    isSelected: selectedProductID == yearly.id,
                                                    onSelect: { selectedProductID = yearly.id },
                                                    isYearly: true
                                                )
                                            }
                                        } else if let monthly = monthlyProduct {
                                            SubscriptionPlanCard(
                                                product: monthly,
                                                isSelected: selectedProductID == monthly.id || selectedProductID == nil,
                                                onSelect: { selectedProductID = monthly.id },
                                                isYearly: false
                                            )
                                        } else if let yearly = yearlyProduct {
                                            SubscriptionPlanCard(
                                                product: yearly,
                                                isSelected: selectedProductID == yearly.id || selectedProductID == nil,
                                                onSelect: { selectedProductID = yearly.id },
                                                isYearly: true
                                            )
                                        } else if let product = products.first {
                                            SubscriptionPlanCard(
                                                product: product,
                                                isSelected: selectedProductID == product.id || selectedProductID == nil,
                                                onSelect: { selectedProductID = product.id },
                                                isYearly: product.id == "com.mycolor.premium_yearly"
                                            )
                                        }
                                    }

                                    // トライアル後の自動課金説明（Apple Guideline 3.1.2 準拠）
                                    if subscriptionManager.isEligibleForTrial && (selectedProductID ?? "com.mycolor.premium_monthly") == "com.mycolor.premium_monthly",
                                       let monthlyProduct = products.first(where: { $0.id == "com.mycolor.premium_monthly" }) {
                                        Text(String(format: L("premium_trial_auto_billing", "7日間の無料トライアル終了後、自動的に%@/月が課金されます。トライアル期間中にいつでもキャンセルできます。"), monthlyProduct.displayPrice))
                                            .font(appData.theme.font(size: 12, relativeTo: .caption))
                                            .foregroundColor(.secondary)
                                            .multilineTextAlignment(.center)
                                            .padding(.horizontal, 4)
                                    }

                                    // 購入ボタン
                                    Button {
                                        let productID = selectedProductID ?? products.first?.id ?? "com.mycolor.premium_monthly"
                                        if let selectedProduct = products.first(where: { $0.id == productID }) {
                                            Task {
                                                await purchaseProduct(selectedProduct)
                                            }
                                        } else {
                                            errorMessage = L("premium_select_product_error", "製品を選択してください")
                                            showError = true
                                        }
                                    } label: {
                                        VStack(spacing: 4) {
                                            if isPurchasing {
                                                ProgressView()
                                                    .tint(.white)
                                            } else {
                                                let currentProductID = selectedProductID ?? "com.mycolor.premium_monthly"
                                                let isTrialEligible = subscriptionManager.isEligibleForTrial && currentProductID == "com.mycolor.premium_monthly"

                                                if isTrialEligible, let monthlyProduct = products.first(where: { $0.id == "com.mycolor.premium_monthly" }) {
                                                    Text(L("premium_start_trial", "無料トライアルを開始"))
                                                        .fontWeight(.bold)
                                                    Text(String(format: L("premium_trial_billing_note", "7日間無料、その後%@/月"), monthlyProduct.displayPrice))
                                                        .font(appData.theme.font(size: 11, relativeTo: .caption2))
                                                } else if let selectedProduct = products.first(where: { $0.id == currentProductID }) {
                                                    Text(String(format: L("premium_subscribe_with_price", "%@で購入"), selectedProduct.displayPrice))
                                                        .fontWeight(.bold)
                                                }
                                            }
                                        }
                                        .frame(maxWidth: .infinity)
                                        .padding()
                                        .background(
                                            LinearGradient(
                                                colors: [appData.theme.primaryColor, appData.theme.primaryColor.opacity(0.8)],
                                                startPoint: .leading,
                                                endPoint: .trailing
                                            )
                                        )
                                        .foregroundColor(.white)
                                        .clipShape(RoundedRectangle(cornerRadius: 12))
                                    }
                                    .disabled(isPurchasing || products.isEmpty)

                                    // サブスクリプション条件の説明（Apple Guideline 3.1.2 準拠）
                                    Text(L("premium_subscription_terms", "サブスクリプションは購入確認時にApple IDアカウントに請求されます。現在の期間終了の24時間前までにキャンセルしない限り、自動的に更新されます。アカウント設定から管理・キャンセルできます。"))
                                        .font(appData.theme.font(size: 11, relativeTo: .caption2))
                                        .foregroundColor(.secondary)
                                        .multilineTextAlignment(.center)
                                        .padding(.horizontal, 4)

                                    Button {
                                        Task {
                                            await subscriptionManager.restorePurchases()
                                        }
                                    } label: {
                                        Text(L("premium_restore_purchase", "購入を復元"))
                                            .font(appData.theme.font(relativeTo: .subheadline))
                                            .foregroundColor(.secondary)
                                    }

                                    // 利用規約・プライバシーポリシーリンク
                                    if let privacyURL = URL(string: privacyPolicyURLString),
                                       let termsURL = URL(string: termsOfServiceURLString) {
                                        VStack(spacing: 8) {
                                            HStack(spacing: 8) {
                                                Link(L("premium_terms_of_service", "利用規約"), destination: termsURL)
                                                    .font(appData.theme.font(size: 12, relativeTo: .caption))
                                                    .foregroundColor(appData.theme.primaryColor)

                                                Text("|")
                                                    .font(appData.theme.font(size: 12, relativeTo: .caption))
                                                    .foregroundColor(.secondary)

                                                Link(L("premium_privacy_policy", "プライバシーポリシー"), destination: privacyURL)
                                                    .font(appData.theme.font(size: 12, relativeTo: .caption))
                                                    .foregroundColor(appData.theme.primaryColor)
                                            }
                                        }
                                        .padding(.top, 4)
                                    }
                                } else {
                                    VStack(spacing: 12) {
                                        Text(L("premium_load_failed", "製品情報の読み込みに失敗しました"))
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
                                            Text(L("premium_retry", "再試行"))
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
                                Text(L("premium_thank_you", "ありがとうございます！"))
                                    .font(appData.theme.font(relativeTo: .headline))
                                    .foregroundColor(appData.theme.primaryColor)

                                Text(L("premium_enjoy_message", "プレミアム機能を引き続きお楽しみください"))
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
            .navigationTitle(L("premium_title", "プレミアム"))
            .navigationBarTitleDisplayMode(.inline)
            .task {
                await loadProducts()
                await subscriptionManager.checkTrialEligibility()
            }
            .onChange(of: subscriptionManager.isPremium) { _, newIsPremium in
                if newIsPremium {
                    appData.isPremium = true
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
            .alert(L("error_alert_title", "エラー"), isPresented: $showError) {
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
            if selectedProductID == nil {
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
        errorMessage = ""

        let success = await subscriptionManager.purchase(product)
        await MainActor.run {
            isPurchasing = false
            if !success {
                if let error = subscriptionManager.errorMessage, !error.isEmpty {
                    errorMessage = error
                    showError = true
                } else if subscriptionManager.errorMessage == nil {
                    errorMessage = L("premium_purchase_failed", "購入に失敗しました。もう一度お試しください。")
                    showError = true
                }
            } else {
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
                        Text(L("premium_plan_deal", "お得"))
                            .font(appData.theme.font(size: 10, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.orange)
                    .clipShape(Capsule())
                }

                Text(isYearly ? L("premium_plan_yearly", "年額") : L("premium_plan_monthly", "月額"))
                    .font(appData.theme.font(relativeTo: .caption))
                    .foregroundColor(.secondary)

                if let product = product {
                    // 請求金額を最も目立つ要素に（Apple Guideline 3.1.2 準拠）
                    Text(product.displayPrice)
                        .font(appData.theme.font(size: 28, weight: .bold))
                        .foregroundColor(isSelected ? appData.theme.primaryColor : .primary)

                    if isYearly {
                        // 月額換算を表示
                        if let monthlyPrice = calculateMonthlyEquivalent(from: product) {
                            Text(String(format: L("premium_monthly_equivalent", "月額換算 %@"), monthlyPrice))
                                .font(appData.theme.font(size: 11))
                                .foregroundColor(.secondary)
                        }
                        Text(L("premium_discount_percent", "約34%お得"))
                            .font(appData.theme.font(size: 11, weight: .medium))
                            .foregroundColor(.orange)
                    } else if SubscriptionManager.shared.isEligibleForTrial {
                        // トライアル情報は請求金額より小さく控えめに表示
                        Text(L("premium_trial_7days_subdued", "7日間無料トライアル付き"))
                            .font(appData.theme.font(size: 11))
                            .foregroundColor(.secondary)
                    }
                } else {
                    Text(L("premium_loading", "読み込み中..."))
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

    private func calculateMonthlyEquivalent(from product: Product) -> String? {
        let monthly = product.price / 12
        return monthly.formatted(product.priceFormatStyle)
    }
}
