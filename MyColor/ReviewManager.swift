import StoreKit
import SwiftUI

class ReviewManager {
    static let shared = ReviewManager()
    
    // アクション回数を保存するキー
    private let actionCountKey = "action_count_for_review"
    
    // レビュー依頼を表示するタイミング（回数）
    // 例: 5回目、20回目、50回目、100回目...
    private let reviewThresholds: [Int] = [5, 20, 50, 100, 200, 300, 500]
    
    private init() {}
    
    /// アクション回数を増やし、条件を満たせばレビュー依頼を表示
    /// - Parameter force: テスト用に強制表示したい場合true
    func incrementActionAndRequestReviewIfPossible() {
        let currentCount = UserDefaults.standard.integer(forKey: actionCountKey)
        let newCount = currentCount + 1
        
        // カウントを保存
        UserDefaults.standard.set(newCount, forKey: actionCountKey)
        print("📊 Action Count: \(newCount)") // デバッグ用
        
        // 条件チェック
        if reviewThresholds.contains(newCount) {
            requestReview()
        }
    }
    
    /// レビュー依頼を表示
    func requestReview() {
        // メインスレッドで少し遅らせて実行（UIの競合を防ぐため）
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            if let scene = UIApplication.shared.connectedScenes.first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene {
                SKStoreReviewController.requestReview(in: scene)
            }
        }
    }
}