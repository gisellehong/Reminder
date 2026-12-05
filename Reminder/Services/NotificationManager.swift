import Foundation
import UserNotifications

/// 管理本地通知（Local Notifications）。
///
/// 策略很單純：每次任務有變動，就把所有待發通知清掉、依目前資料重新排程。
/// iOS 最多保留 64 個待發通知，個人用途綽綽有餘。
@MainActor
final class NotificationManager {
    static let shared = NotificationManager()

    private let center = UNUserNotificationCenter.current()
    private let maxPending = 60

    struct Item {
        let id: String
        let title: String
        let interval: String
        let dueDate: Date
    }

    @discardableResult
    func requestAuthorization() async -> Bool {
        do {
            return try await center.requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
    }

    func authorizationStatus() async -> UNAuthorizationStatus {
        await center.notificationSettings().authorizationStatus
    }

    /// 依到期日重新排程所有通知，並更新 App 圖示上的紅色數字（Badge）。
    func reschedule(_ items: [Item], hour: Int, minute: Int, now: Date = .now) async {
        center.removeAllPendingNotificationRequests()

        let calendar = Calendar.current
        let sorted = items.sorted { $0.dueDate < $1.dueDate }

        // App 圖示 Badge：目前已到期或逾期的數量
        let dueNow = sorted.filter { Scheduler.daysUntil($0.dueDate, from: now) <= 0 }.count
        try? await center.setBadgeCount(dueNow)

        var scheduled = 0
        for item in sorted {
            guard scheduled < maxPending else { break }

            var comps = calendar.dateComponents([.year, .month, .day], from: item.dueDate)
            comps.hour = hour
            comps.minute = minute
            guard let fireDate = calendar.date(from: comps), fireDate > now else { continue }

            let content = UNMutableNotificationContent()
            content.title = item.title
            content.body = "今天該做了（\(item.interval)）"
            content.sound = .default
            // 通知送達時的 Badge = 那天為止會到期的任務數
            let badge = sorted.filter { calendar.startOfDay(for: $0.dueDate) <= calendar.startOfDay(for: item.dueDate) }.count
            content.badge = NSNumber(value: badge)

            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            let request = UNNotificationRequest(identifier: item.id, content: content, trigger: trigger)
            try? await center.add(request)
            scheduled += 1
        }
    }
}
