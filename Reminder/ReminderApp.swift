import SwiftUI
import SwiftData
import UserNotifications

@main
struct ReminderApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        WindowGroup {
            TaskListView()
        }
        .modelContainer(for: [RecurringTask.self, Completion.self])
    }
}

/// 讓 App 開著的時候也能看到通知橫幅（Banner）。
final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .list, .sound])
    }
}

/// 使用者設定的 Key（@AppStorage）
enum SettingsKey {
    static let reminderHour = "reminderHour"
    static let reminderMinute = "reminderMinute"
}
