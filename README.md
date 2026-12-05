# 週期提醒（Rolling Reminder）

一個 iOS 週期任務提醒 App。和 Apple 內建 Reminders 的差別：

- **完成後重新計算（Repeat After Completion）**：下次到期日 = 實際完成那天 + 間隔，而不是固定在原本的日期。
- 每次打勾都會記錄完成時間，可以看到完整歷史，以及每次「準時 / 晚 N 天 / 提早 N 天」。
- 忘記做的任務會顯示**逾期（Overdue）**，直到你完成為止。

## 功能

- 間隔單位：天 / 週 / 月（例如每天、每 2 週、每 3 個月）
- 主畫面依「已逾期 / 今天 / 即將到來」分組
- 點圓圈或向右滑打勾，5 秒內可「復原（Undo）」
- 補登其他日期的完成紀錄
- 到期當天在指定時間收到本地通知（Local Notification），App 圖示會顯示待辦數量（Badge）
- 資料存在手機上（SwiftData），不需要帳號或伺服器

## 技術

- SwiftUI + SwiftData，最低支援 iOS 17
- 單元測試使用 Swift Testing（`ReminderTests/`）

```
Reminder/
├── ReminderApp.swift          App 進入點、通知 Delegate
├── Logic/Scheduler.swift      日期計算（核心規則，純邏輯）
├── Models/RecurringTask.swift 資料模型、打勾 / 復原
├── Services/NotificationManager.swift  本地通知排程
└── Views/                     各畫面
```

## 在 iPhone 上執行

1. 在 Mac 上安裝 Xcode（App Store 免費）
2. `git clone` 這個 repo，打開 `Reminder.xcodeproj`
3. 點左側專案 → Target **Reminder** → **Signing & Capabilities** → **Team** 選你的 Apple ID
   - 如果 Bundle Identifier 衝突，把 `com.gisellehong.reminder` 改成其他唯一名稱
4. iPhone 用線接 Mac（或同一個 Wi-Fi），第一次需在 iPhone 開啟 **設定 → 隱私權與安全性 → 開發者模式（Developer Mode）**
5. 上方選你的 iPhone，按 ▶︎ Run
6. 測試：`⌘U`

> 免費 Apple ID 安裝的 App 每 7 天要重新從 Xcode 安裝一次（資料會保留）。

## 上傳 TestFlight

需要 Apple Developer Program（US$99 / 年）。

1. Xcode 選單 **Product → Archive**
2. 完成後在 Organizer 按 **Distribute App → App Store Connect → Upload**
3. 到 [App Store Connect](https://appstoreconnect.apple.com) → 你的 App → **TestFlight**，把自己加為內部測試員（Internal Tester）
4. 在 iPhone 安裝 TestFlight App 即可下載
