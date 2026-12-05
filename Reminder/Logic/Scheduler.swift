import Foundation

/// 重複間隔的單位（Recurrence Unit）
enum RecurrenceUnit: String, Codable, CaseIterable, Identifiable {
    case day
    case week
    case month

    var id: String { rawValue }

    /// 畫面上顯示的單位文字
    var label: String {
        switch self {
        case .day: return "天"
        case .week: return "週"
        case .month: return "個月"
        }
    }
}

/// 任務目前的到期狀態
enum DueStatus: Equatable {
    case overdue(days: Int)   // 已逾期 N 天
    case today                // 今天到期
    case upcoming(days: Int)  // N 天後到期

    var text: String {
        switch self {
        case .overdue(let days): return "逾期 \(days) 天"
        case .today: return "今天"
        case .upcoming(let days): return days == 1 ? "明天" : "\(days) 天後"
        }
    }

    var isDueOrOverdue: Bool {
        switch self {
        case .overdue, .today: return true
        case .upcoming: return false
        }
    }
}

/// 純日期計算邏輯，沒有 UI 或資料庫依賴，方便寫單元測試。
enum Scheduler {

    /// 核心規則：下次到期日 = 「實際完成那天」+ 間隔（Repeat After Completion）
    static func nextDueDate(
        completedAt: Date,
        every value: Int,
        unit: RecurrenceUnit,
        calendar: Calendar = .current
    ) -> Date {
        let start = calendar.startOfDay(for: completedAt)
        let amount = max(1, value)
        let result: Date?
        switch unit {
        case .day:
            result = calendar.date(byAdding: .day, value: amount, to: start)
        case .week:
            result = calendar.date(byAdding: .day, value: amount * 7, to: start)
        case .month:
            // 1/31 + 1 個月 → 2/28（Calendar 會自動處理月底）
            result = calendar.date(byAdding: .month, value: amount, to: start)
        }
        return result ?? start
    }

    /// 從 `now` 到 `due` 相差幾天（以日曆日計算）。負數代表已逾期。
    static func daysUntil(_ due: Date, from now: Date = .now, calendar: Calendar = .current) -> Int {
        let from = calendar.startOfDay(for: now)
        let to = calendar.startOfDay(for: due)
        return calendar.dateComponents([.day], from: from, to: to).day ?? 0
    }

    static func status(for due: Date, now: Date = .now, calendar: Calendar = .current) -> DueStatus {
        let days = daysUntil(due, from: now, calendar: calendar)
        if days < 0 { return .overdue(days: -days) }
        if days == 0 { return .today }
        return .upcoming(days: days)
    }

    /// 例如「每天」「每週」「每 2 週」「每個月」「每 3 個月」
    static func intervalText(value: Int, unit: RecurrenceUnit) -> String {
        if value == 1 {
            switch unit {
            case .day: return "每天"
            case .week: return "每週"
            case .month: return "每個月"
            }
        }
        return "每 \(value) \(unit.label)"
    }

    /// 完成時間相對於原本到期日的描述，用在歷史紀錄。
    static func punctualityText(completedAt: Date, dueDate: Date, calendar: Calendar = .current) -> String {
        let diff = daysUntil(dueDate, from: completedAt, calendar: calendar)
        if diff == 0 { return "準時" }
        if diff > 0 { return "提早 \(diff) 天" }
        return "晚 \(-diff) 天"
    }
}
