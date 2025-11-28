import SwiftUI

struct AppBackgroundView<Content: View>: View {
    @EnvironmentObject private var appData: AppData
    let content: () -> Content

    init(@ViewBuilder content: @escaping () -> Content) {
        self.content = content
    }

    var body: some View {
        ZStack {
            // 背景レイヤー
            switch appData.theme.backgroundStyle {
            case .themeColor:
                ZStack {
                    Color(uiColor: .systemBackground)
                    LinearGradient(
                        gradient: Gradient(colors: [
                            appData.theme.primaryColor.opacity(0.6),
                            appData.theme.primaryColor.opacity(0.3),
                            Color.clear
                        ]),
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    RadialGradient(
                        gradient: Gradient(colors: [
                            appData.theme.primaryColor.opacity(0.4),
                            Color.clear
                        ]),
                        center: .bottomTrailing,
                        startRadius: 50,
                        endRadius: 400
                    )
                }
                .ignoresSafeArea()
                
            case .solidColor:
                appData.theme.primaryColor
                    .ignoresSafeArea()
                
            case .systemBackground:
                Color(uiColor: .systemBackground)
                    .ignoresSafeArea()
                
            case .image:
                if let image = appData.backgroundImage {
                    GeometryReader { geo in
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                            .frame(width: geo.size.width, height: geo.size.height)
                            .clipped()
                            .overlay(Color.black.opacity(0.3))
                    }
                    .ignoresSafeArea()
                } else {
                    Color(uiColor: .systemBackground).ignoresSafeArea()
                }
            }

            // コンテンツレイヤー
            content()
        }
        .tint(appData.theme.primaryColor)
    }
}
