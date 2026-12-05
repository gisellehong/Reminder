import Foundation
import SwiftData
import Testing
@testable import Reminder

@MainActor
struct RecurringTaskTests {
    let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Taipei")!
        return calendar
    }()

    func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: y, month: m, day: d, hour: h))!
    }

    /// 回傳 container 讓測試持有它，避免 container 被釋放
    func makeContainer() throws -> ModelContainer {
        try ModelContainer(
            for: RecurringTask.self, Completion.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
    }

    @Test func lateCompletionShiftsNextDueDate() throws {
        let container = try makeContainer()
        let context = container.mainContext
        // 原本 12/1 到期，拖到 12/5 才做 → 下次應該是 12/19，而不是 12/15
        let task = RecurringTask(title: "吃藥", intervalValue: 2, unit: .week, nextDueDate: date(2026, 12, 1))
        context.insert(task)

        task.markComplete(at: date(2026, 12, 5, 21), in: context, calendar: calendar)

        #expect(task.nextDueDate == date(2026, 12, 19))
        #expect(task.completions?.count == 1)
        #expect(task.lastCompletion?.previousDueDate == date(2026, 12, 1))
    }

    @Test func removingLatestCompletionRestoresDueDate() throws {
        let container = try makeContainer()
        let context = container.mainContext
        let task = RecurringTask(title: "換床單", intervalValue: 1, unit: .week, nextDueDate: date(2026, 12, 1))
        context.insert(task)

        let completion = task.markComplete(at: date(2026, 12, 3), in: context, calendar: calendar)
        #expect(task.nextDueDate == date(2026, 12, 10))

        task.removeCompletion(completion, in: context)
        #expect(task.nextDueDate == date(2026, 12, 1))
        #expect(task.completions?.isEmpty == true)
    }

    @Test func backdatingOlderEntryDoesNotChangeDueDate() throws {
        let container = try makeContainer()
        let context = container.mainContext
        let task = RecurringTask(title: "澆花", intervalValue: 3, unit: .day, nextDueDate: date(2026, 12, 1))
        context.insert(task)

        task.markComplete(at: date(2026, 12, 5), in: context, calendar: calendar)
        #expect(task.nextDueDate == date(2026, 12, 8))

        // 補登一筆更早的紀錄：只記錄，不影響下次到期日
        task.markComplete(at: date(2026, 11, 28), in: context, calendar: calendar)
        #expect(task.nextDueDate == date(2026, 12, 8))
        #expect(task.completions?.count == 2)
    }
}
