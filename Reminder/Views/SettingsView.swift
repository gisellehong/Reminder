import SwiftUI
import UserNotifications

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    @AppStorage(SettingsKey.reminderHour) private var reminderHour = 9
    @AppStorage(SettingsKey.reminderMinute) private var reminderMinute = 0

    @State private var authStatus: UNAuthorizationStatus = .notDetermined

    private var reminderTime: Binding<Date> {
        Binding {
            Calendar.current.date(from: DateComponents(hour: reminderHour, minute: reminderMinute)) ?? .now
        } set: { newValue in
            let comps = Calendar.current.dateComponents([.hour, .minute], from: newValue)
            reminderHour = comps.hour ?? 9
            reminderMinute = comps.minute ?? 0
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DatePicker("提醒時間", selection: reminderTime, displayedComponents: .hourAndMinute)
                } header: {
                    Text("通知")
                } footer: {
                    Text("任務到期當天的這個時間，會收到一則通知。")
                }

                Section("通知權限") {
                    LabeledContent("狀態", value: statusText)
                    if authStatus == .denied {
                        Button("到「設定」開啟通知") {
                            if let url = URL(string: UIApplication.openSettingsURLString) {
                                openURL(url)
                            }
                        }
                    } else if authStatus == .notDetermined {
                        Button("允許通知") {
                            Task {
                                await NotificationManager.shared.requestAuthorization()
                                authStatus = await NotificationManager.shared.authorizationStatus()
                            }
                        }
                    }
                }

                Section("運作方式") {
                    Text("打勾時會記錄完成時間，並從「完成那天」重新計算下次到期日。忘記做的任務會顯示為逾期（紅色），直到你完成為止。")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("設定")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
            .task {
                authStatus = await NotificationManager.shared.authorizationStatus()
            }
        }
    }

    private var statusText: String {
        switch authStatus {
        case .authorized, .provisional, .ephemeral: return "已允許"
        case .denied: return "已關閉"
        case .notDetermined: return "尚未設定"
        @unknown default: return "未知"
        }
    }
}
