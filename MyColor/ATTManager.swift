import AppTrackingTransparency
import AdSupport

final class ATTManager {
    static let shared = ATTManager()
    private let key = "didRequestATT"

    func requestIfNeeded(completion: (() -> Void)? = nil) {
        guard !UserDefaults.standard.bool(forKey: key) else {
            completion?()
            return
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            ATTrackingManager.requestTrackingAuthorization { _ in
                UserDefaults.standard.set(true, forKey: self.key)
                DispatchQueue.main.async {
                    completion?()
                }
            }
        }
    }
}
