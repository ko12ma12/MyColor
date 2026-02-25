import SwiftUI

/// プレミアム機能のリッチプレビューシート
/// ロックされた機能をタップした時に表示し、機能の魅力を見せてから購入画面へ誘導する
struct PremiumFeaturePreviewView: View {
    @EnvironmentObject private var appData: AppData
    @Environment(\.dismiss) private var dismiss
    @StateObject private var subscriptionManager = SubscriptionManager.shared

    let featureTitle: String
    let featureDescription: String
    let featureIcon: String
    let benefits: [(icon: String, text: String)]

    @State private var showPurchaseView = false

    var body: some View {
        NavigationStack {
            AppBackgroundView {
                VStack(spacing: 0) {
                    Spacer().frame(height: 40)

                    // 機能アイコン + タイトル
                    VStack(spacing: 16) {
                        ZStack {
                            Circle()
                                .fill(
                                    LinearGradient(
                                        colors: [appData.theme.primaryColor.opacity(0.3), appData.theme.primaryColor.opacity(0.1)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: 100, height: 100)

                            Image(systemName: featureIcon)
                                .font(.system(size: 44))
                                .foregroundColor(appData.theme.primaryColor)
                        }

                        Text(featureTitle)
                            .font(appData.theme.font(size: 24, weight: .bold))
                            .foregroundColor(appData.theme.textColor)
                            .multilineTextAlignment(.center)

                        Text("この機能はプレミアムで利用できます")
                            .font(appData.theme.font(relativeTo: .subheadline))
                            .foregroundColor(.secondary)
                    }

                    Spacer().frame(height: 32)

                    // 機能説明
                    VStack(alignment: .leading, spacing: 16) {
                        Text(featureDescription)
                            .font(appData.theme.font(relativeTo: .body))
                            .foregroundColor(appData.theme.textColor.opacity(0.8))
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)

                        Divider()

                        // メリット一覧
                        ForEach(Array(benefits.enumerated()), id: \.offset) { _, benefit in
                            HStack(spacing: 12) {
                                Image(systemName: benefit.icon)
                                    .font(.system(size: 18))
                                    .foregroundColor(appData.theme.primaryColor)
                                    .frame(width: 28)

                                Text(benefit.text)
                                    .font(appData.theme.font(size: 15))
                                    .foregroundColor(appData.theme.textColor)
                            }
                        }
                    }
                    .padding(20)
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .padding(.horizontal)

                    Spacer()

                    // ボタン群
                    VStack(spacing: 12) {
                        if subscriptionManager.isEligibleForTrial {
                            // トライアル対象: 「7日間無料で試す」ボタン
                            Button {
                                showPurchaseView = true
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "sparkles")
                                    Text("7日間無料で試す")
                                        .fontWeight(.bold)
                                }
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(
                                    LinearGradient(
                                        colors: [.orange, .pink],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .foregroundColor(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                            }
                        } else {
                            // トライアル非対象: 「詳しく見る」ボタン
                            Button {
                                showPurchaseView = true
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "crown.fill")
                                    Text("プレミアムを見る")
                                        .fontWeight(.bold)
                                }
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(appData.theme.primaryColor)
                                .foregroundColor(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                            }
                        }

                        Button {
                            dismiss()
                        } label: {
                            Text("閉じる")
                                .font(appData.theme.font(relativeTo: .subheadline))
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 30)
                }
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showPurchaseView) {
                PremiumPurchaseView()
                    .environmentObject(appData)
            }
            .onChange(of: subscriptionManager.isPremium) { _, newValue in
                if newValue {
                    dismiss()
                }
            }
            .task {
                await subscriptionManager.checkTrialEligibility()
            }
        }
    }
}
