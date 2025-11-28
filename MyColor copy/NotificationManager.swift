//
//  NotificationManager.swift
//  MyColor
//

import Foundation
import UserNotifications

/// アプリ全体で使い回すローカル通知の管理クラス
final class NotificationManager {

    static let shared = NotificationManager()
    private init() {}

    // MARK: - 権限リクエスト

    /// アプリ起動時や、通知ONスイッチを初めてONにしたタイミングで呼ぶ
    func requestAuthorizationIfNeeded() {
        let center = UNUserNotificationCenter.current()
        center.getNotificationSettings { settings in
            // まだ「未決定」のときだけダイアログを出す
            guard settings.authorizationStatus == .notDetermined else { return }

            center.requestAuthorization(options: [.alert, .badge, .sound]) { granted, error in
                if let error {
                    print("Notification auth error: \(error)")
                } else {
                    print("Notification granted: \(granted)")
                }
            }
        }
    }

    // MARK: - 単発通知（イベント〇日前など）

    /// 指定日時に1回だけ飛ばす基本の通知
    ///
    /// - Parameters:
    ///   - id: 後でキャンセルしたいときに使うID（"event-\(eventID)-3days" など）
    ///   - title: 通知タイトル
    ///   - body: 本文
    ///   - date: 発火する日時
    func scheduleOneShot(
        id: String,
        title: String,
        body: String,
        at date: Date
    ) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body  = body
        content.sound = .default

        let triggerDate = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute],
            from: date
        )
        let trigger = UNCalendarNotificationTrigger(dateMatching: triggerDate, repeats: false)

        let request = UNNotificationRequest(
            identifier: id,
            content: content,
            trigger: trigger
        )

        UNUserNotificationCenter.current().add(request) { error in
            if let error {
                print("Notification add error: \(error)")
            } else {
                print("Notification scheduled id=\(id) at=\(date)")
            }
        }
    }

    // MARK: - 週間サマリー通知（毎週日曜夜など）

    /// 毎週決まった曜日・時刻に通知（例：毎週日曜21:00に「今週の推し活ペース」）
    ///
    /// - Parameters:
    ///   - id: 複数作るなら識別用ID（デフォルト1つだけならそのままでOK）
    ///   - weekday: 1=日, 2=月 ... 7=土
    ///   - hour: 24時間表記
    ///   - minute: 分
    func scheduleWeeklySummary(
        id: String = "weekly-oshikatsu-summary",
        title: String,
        body: String,
        weekday: Int = 1,
        hour: Int = 21,
        minute: Int = 0
    ) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body  = body
        content.sound = .default

        var date = DateComponents()
        date.weekday = weekday
        date.hour    = hour
        date.minute  = minute

        let trigger = UNCalendarNotificationTrigger(dateMatching: date, repeats: true)

        let request = UNNotificationRequest(
            identifier: id,
            content: content,
            trigger: trigger
        )

        UNUserNotificationCenter.current().add(request) { error in
            if let error {
                print("Weekly notification error: \(error)")
            } else {
                print("Weekly notification scheduled id=\(id)")
            }
        }
    }

    // MARK: - キャンセル系

    /// 特定IDの通知をキャンセル
    func cancelNotification(id: String) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id])
    }

    /// 全ての未発火通知をキャンセル
    func cancelAll() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }
}
