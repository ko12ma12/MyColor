import SwiftUI
import GoogleMobileAds

// MARK: - Background
struct AppBackgroundView<Content: View>: View {
    @EnvironmentObject private var appData: AppData
    let content: () -> Content
    init(@ViewBuilder content: @escaping () -> Content) { self.content = content }
    
    var body: some View {
        ZStack {
            switch appData.theme.backgroundStyle {
            case .themeColor:
                ZStack {
                    Color(uiColor: .systemBackground)
                    LinearGradient(gradient: Gradient(colors: [appData.theme.primaryColor.opacity(0.6), appData.theme.primaryColor.opacity(0.3), Color.clear]), startPoint: .topLeading, endPoint: .bottomTrailing)
                    RadialGradient(gradient: Gradient(colors: [appData.theme.primaryColor.opacity(0.4), Color.clear]), center: .bottomTrailing, startRadius: 50, endRadius: 400)
                }.ignoresSafeArea()
            case .solidColor: appData.theme.primaryColor.ignoresSafeArea()
            case .systemBackground: Color(uiColor: .systemBackground).ignoresSafeArea()
            case .image:
                if let image = appData.backgroundImage {
                    GeometryReader { geo in Image(uiImage: image).resizable().scaledToFill().frame(width: geo.size.width, height: geo.size.height).clipped().overlay(Color.black.opacity(0.3)) }.ignoresSafeArea()
                } else { Color(uiColor: .systemBackground).ignoresSafeArea() }
            }
            content()
        }.tint(appData.theme.primaryColor)
    }
}

// MARK: - Ads
struct BannerAdView: UIViewRepresentable {
    let adUnitID = "ca-app-pub-3940256099942544/2934735716"
    func makeUIView(context: Context) -> BannerView {
        let banner = BannerView(adSize: AdSizeBanner)
        banner.adUnitID = adUnitID
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene, let root = windowScene.windows.first?.rootViewController { banner.rootViewController = root }
        banner.load(Request())
        return banner
    }
    func updateUIView(_ uiView: BannerView, context: Context) {}
}

struct ClosableBannerView: View {
    @EnvironmentObject var appData: AppData
    var body: some View {
        if appData.isAdVisible {
            ZStack(alignment: .topTrailing) {
                BannerAdView().frame(height: 50).frame(maxWidth: .infinity).background(Color.white)
                Button { withAnimation { appData.isAdVisible = false } } label: {
                    Image(systemName: "xmark.circle.fill").font(.caption).foregroundColor(.gray).padding(4).background(Color.white.opacity(0.8)).clipShape(Circle())
                }.padding(2)
            }.background(Color.white)
        }
    }
}

// MARK: - Buttons & Haptics
struct ActionButton: View {
    let icon: String; let label: String; let color: Color; let action: () -> Void
    var body: some View {
        Button(action: { HapticManager.shared.light(); action() }) {
            VStack(spacing: 8) {
                Image(systemName: icon).font(.title2).foregroundColor(color).frame(width: 50, height: 50).background(color.opacity(0.1)).clipShape(Circle())
                Text(label).font(.subheadline).fontWeight(.medium).foregroundColor(.primary)
            }.frame(maxWidth: .infinity).padding(.vertical, 16).background(.ultraThinMaterial).clipShape(RoundedRectangle(cornerRadius: 16)).shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
        }.buttonStyle(ScaleButtonStyle())
    }
}
struct ScaleButtonStyle: ButtonStyle {
