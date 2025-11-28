import SwiftUI

struct ClosableBannerView: View {
    @EnvironmentObject var appData: AppData
    
    var body: some View {
        // 広告表示がオンの場合のみ表示
        if appData.isAdVisible {
            VStack(spacing: 4) {
                HStack {
                    Spacer()
                    // 閉じるボタン
                    Button(action: {
                        withAnimation {
                            appData.isAdVisible = false
                        }
                    }) {
                        Image(systemName: "xmark")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .padding(4)
                    }
                }
                
                // 広告バナー本体（UIComponentsにあるBannerAdViewを使用）
                BannerAdView()
            }
            .padding(8)
            .background(Color(UIColor.secondarySystemBackground))
            .cornerRadius(8)
        }
    }
}
