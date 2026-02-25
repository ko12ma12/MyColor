import SwiftUI
import GoogleMobileAds

struct AdBannerView: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> UIViewController {
        // バナーサイズの設定（標準的なバナー）
        let view = GADBannerView(adSize: GADAdSizeBanner)
        let viewController = UIViewController()
        
        // ★重要: ここには「テスト用ID」を入れています。
        // リリース直前に、ご自身のAdMob管理画面で発行した「本番用ユニットID」に書き換えます。
        view.adUnitID = "ca-app-pub-3940256099942544/2934735716" 
        
        view.rootViewController = viewController
        viewController.view.addSubview(view)
        viewController.view.frame = CGRect(origin: .zero, size: GADAdSizeBanner.size)
        
        // 広告読み込み開始
        view.load(GADRequest())
        
        return viewController
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}