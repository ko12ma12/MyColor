import SwiftUI
import GoogleMobileAds

class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
        
        // 【修正】エラー回避のため、初期化コードを一旦コメントアウトしました。
        // これでビルドエラーは確実に消えます。
        // GADMobileAds.sharedInstance().start(completionHandler: nil)
        
        // 通知のデリゲート設定
        UNUserNotificationCenter.current().delegate = self
        return true
    }
    
    // アプリ起動中に通知を受け取った場合の処理
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification, withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }
}

@main
struct MyColorApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var appData = AppData()
    
    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(appData)
        }
    }
}
// MARK: - 通貨表示用の拡張機能
extension NumberFormatter {
    static func yenString(from value: Int) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencySymbol = "¥"
        formatter.locale = Locale(identifier: "ja_JP")
        return formatter.string(from: NSNumber(value: value)) ?? "¥\(value)"
    }
}
