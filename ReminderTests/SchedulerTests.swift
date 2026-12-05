import Foundation
import Testing
@testable import Reminder

struct SchedulerTests {
    let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Taipei")!
        return calendar
    }()

    func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: y, month: m, day: d, hour: h))!
    }

    @Test func everyTwoWeeksCountsFromCompletionDay() {
        let next = Scheduler.nextDueDate(completedAt: date(2026, 12, 5, 21), every: 2, unit: .week, calendar: calendar)
        #expect(next == date(2026, 12, 19))
    }

    @Test func dailyInterval() {
        let next = Scheduler.nextDueDate(completedAt: date(2026, 12, 31, 8), every: 1, unit: .day, calendar: calendar)
        #expect(next == date(2027, 1, 1))
    }

    @Test func monthlyClampsToMonthEnd() {
        let next = Scheduler.nextDueDate(completedAt: date(2027, 1, 31, 10), every: 1, unit: .month, calendar: calendar)
        #expect(next == date(2027, 2, 28))
    }

    @Test func statusOverdueTodayUpcoming() {
        let now = date(2026, 12, 5, 15)
        #expect(Scheduler.status(for: date(2026, 12, 2), now: now, calendar: calendar) == .overdue(days: 3))
        #expect(Scheduler.status(for: date(2026, 12, 5), now: now, calendar: calendar) == .today)
        #expect(Scheduler.status(for: date(2026, 12, 6), now: now, calendar: calendar) == .upcoming(days: 1))
    }

    @Test func intervalText() {
        #expect(Scheduler.intervalText(value: 1, unit: .day) == "每天")
        #expect(Scheduler.intervalText(value: 1, unit: .week) == "每週")
        #expect(Scheduler.intervalText(value: 2, unit: .week) == "每 2 週")
        #expect(Scheduler.intervalText(value: 3, unit: .month) == "每 3 個月")
    }

    @Test func punctuality() {
        #expect(Scheduler.punctualityText(completedAt: date(2026, 12, 5, 20), dueDate: date(2026, 12, 5), calendar: calendar) == "準時")
        #expect(Scheduler.punctualityText(completedAt: date(2026, 12, 8), dueDate: date(2026, 12, 5), calendar: calendar) == "晚 3 天")
        #expect(Scheduler.punctualityText(completedAt: date(2026, 12, 3), dueDate: date(2026, 12, 5), calendar: calendar) == "提早 2 天")
    }
}
