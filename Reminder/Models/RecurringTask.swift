import Foundation
import SwiftData

/// 一個週期任務，例如「吃藥（每 2 週）」「換床單（每週）」。
///
/// 所有屬性都有預設值、關聯（Relationship）是 optional，
/// 這樣之後要開 iCloud / CloudKit 同步時不用改資料結構。
@Model
final class RecurringTask {
    var title: String = ""
    var notes: String = ""
    var intervalValue: Int = 1
    var unitRaw: String = RecurrenceUnit.week.rawValue
    var nextDueDate: Date = Date.now
    var createdAt: Date = Date.now
    var notificationID: String = UUID().uuidString

    @Relationship(deleteRule: .cascade, inverse: \Completion.task)
    var completions: [Completion]? = []

    init(title: String, notes: String = "", intervalValue: Int, unit: RecurrenceUnit, nextDueDate: Date) {
        self.title = title
        self.notes = notes
        self.intervalValue = intervalValue
        self.unitRaw = unit.rawValue
        self.nextDueDate = nextDueDate
        self.createdAt = .now
        self.notificationID = UUID().uuidString
        self.completions = []
    }

    var unit: RecurrenceUnit {
        get { RecurrenceUnit(rawValue: unitRaw) ?? .week }
        set { unitRaw = newValue.rawValue }
    }

    var intervalText: String {
        Scheduler.intervalText(value: intervalValue, unit: unit)
    }

    /// 完成紀錄，最新的在前面
    var sortedCompletions: [Completion] {
        (completions ?? []).sorted { $0.completedAt > $1.completedAt }
    }

    var lastCompletion: Completion? {
        (completions ?? []).max { $0.completedAt < $1.completedAt }
    }

    func status(now: Date = .now) -> DueStatus {
        Scheduler.status(for: nextDueDate, now: now)
    }
}

/// 一次完成紀錄（打勾的那一刻）。
@Model
final class Completion {
    var completedAt: Date = Date.now
    /// 打勾當下原本的到期日：用來顯示「晚了幾天」，以及復原（Undo）時還原到期日。
    var previousDueDate: Date = Date.now
    var task: RecurringTask?

    init(completedAt: Date, previousDueDate: Date) {
        self.completedAt = completedAt
        self.previousDueDate = previousDueDate
    }
}

// MARK: - 打勾 / 復原

extension RecurringTask {

    /// 標記完成。下次到期日從「完成那天」重新起算。
    /// 如果補登的日期比最近一次紀錄還早，只記錄、不改到期日。
    @discardableResult
    func markComplete(at date: Date = .now, in context: ModelContext, calendar: Calendar = .current) -> Completion {
        let isNewest = date >= (lastCompletion?.completedAt ?? .distantPast)
        let completion = Completion(completedAt: date, previousDueDate: nextDueDate)
        context.insert(completion)
        completion.task = self
        if completions == nil { completions = [] }
        if !(completions?.contains(where: { $0 === completion }) ?? false) {
            completions?.append(completion)
        }
        if isNewest {
            nextDueDate = Scheduler.nextDueDate(completedAt: date, every: intervalValue, unit: unit, calendar: calendar)
        }
        return completion
    }

    /// 刪除一筆完成紀錄。如果刪的是最新一筆，就把到期日還原（等同 Undo）。
    func removeCompletion(_ completion: Completion, in context: ModelContext) {
        let isLatest = lastCompletion === completion
        if isLatest {
            nextDueDate = completion.previousDueDate
        }
        completions?.removeAll { $0 === completion }
        context.delete(completion)
    }
}
