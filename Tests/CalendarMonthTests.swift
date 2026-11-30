import XCTest
@testable import TookCore

final class CalendarMonthTests: XCTestCase {
    private var calendar: Calendar {
        var value = Calendar(identifier: .gregorian)
        value.timeZone = TimeZone(identifier: "Asia/Seoul")!
        value.firstWeekday = 1
        return value
    }
    private func date(_ text: String) -> Date {
        ISO8601DateFormatter().date(from: text + "T12:00:00+09:00")!
    }

    func testMonthPadsWeeksAndIncludesEveryDayOnce() {
        let cells = CalendarMonth.cells(for: date("2026-11-30"), calendar: calendar)
        XCTAssertEqual(cells.count, 35)
        XCTAssertEqual(cells.compactMap { $0 }.map { calendar.component(.day, from: $0) }, Array(1...30))
        XCTAssertNotNil(cells[0])
        XCTAssertNil(cells[34])
    }

    func testLeapYearAndMondayFirstWeek() {
        var monday = calendar
        monday.firstWeekday = 2
        let cells = CalendarMonth.cells(for: date("2028-02-15"), calendar: monday)
        XCTAssertNil(cells[0])
        XCTAssertEqual(monday.component(.day, from: cells[1]!), 1)
        XCTAssertEqual(cells.compactMap { $0 }.count, 29)
        XCTAssertEqual(cells.count % 7, 0)
    }

    func testDSTMonthUsesCalendarDays() {
        var dst = calendar
        dst.timeZone = TimeZone(identifier: "America/New_York")!
        let dates = CalendarMonth.cells(for: date("2026-11-15"), calendar: dst).compactMap { $0 }
        XCTAssertEqual(dates.count, 30)
        XCTAssertEqual(dates[1].timeIntervalSince(dates[0]), 25 * 3600)
        XCTAssertTrue(dates.allSatisfy { dst.component(.hour, from: $0) == 0 })
    }

    func testVisibleMonthLoadsBeyondWeekAndSwitchingDoesNotDeleteManualPlans() throws {
        let now = date("2026-11-30")
        let future = date("2026-12-10")
        let plan = CalendarPlan(key: "month", title: "월간 일정", calendarTitle: "달력", start: future,
                                end: future.addingTimeInterval(3600), isAllDay: false)
        var doc = TaskDocument()
        let manual = try doc.add(title: "수동 계획", scheduledDate: future)
        try doc.syncCalendarPlans([plan], now: now, calendar: calendar,
                                  additionalWindow: calendar.dateInterval(of: .month, for: future))
        XCTAssertEqual(doc.scheduled(on: future, calendar: calendar).count, 2)
        try doc.syncCalendarPlans([], now: now, calendar: calendar)
        XCTAssertEqual(doc.tasks.map(\.id), [manual])
    }
}
