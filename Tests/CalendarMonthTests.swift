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

    func testOneAllDayEventAppearsOnAllFourDaysAcrossNewYear() throws {
        let formatter = ISO8601DateFormatter()
        let start = formatter.date(from: "2026-12-30T00:00:00+09:00")!
        let end = formatter.date(from: "2027-01-03T00:00:00+09:00")!
        var doc = TaskDocument()
        try doc.addCalendarPlans([CalendarPlan(key: "trip", title: "연말 여행", calendarTitle: "달력",
                                              start: start, end: end, isAllDay: true)])
        let before = doc
        let id = doc.tasks[0].id
        for text in ["2026-12-30", "2026-12-31", "2027-01-01", "2027-01-02"] {
            XCTAssertEqual(doc.scheduled(on: date(text), calendar: calendar).map(\.id), [id])
        }
        XCTAssertTrue(doc.scheduled(on: date("2026-12-29"), calendar: calendar).isEmpty)
        XCTAssertTrue(doc.scheduled(on: date("2027-01-03"), calendar: calendar).isEmpty)
        XCTAssertEqual(doc.tasks.count, 1)
        XCTAssertEqual(doc, before)
    }

    func testTimedEventsUseOverlappingDaysAndExcludeMidnightEnd() throws {
        let formatter = ISO8601DateFormatter()
        let start = formatter.date(from: "2026-12-30T23:00:00+09:00")!
        let midnight = formatter.date(from: "2027-01-02T00:00:00+09:00")!
        var doc = TaskDocument()
        try doc.addCalendarPlans([
            CalendarPlan(key: "midnight", title: "자정 종료", calendarTitle: "달력", start: start, end: midnight, isAllDay: false),
            CalendarPlan(key: "morning", title: "오전 종료", calendarTitle: "달력", start: start, end: midnight.addingTimeInterval(3600), isAllDay: false),
            CalendarPlan(key: "instant", title: "시점 일정", calendarTitle: "달력", start: midnight, end: midnight, isAllDay: false)
        ])
        XCTAssertEqual(doc.scheduled(on: date("2026-12-31"), calendar: calendar).map(\.title), ["자정 종료", "오전 종료"])
        XCTAssertEqual(doc.scheduled(on: date("2027-01-01"), calendar: calendar).map(\.title), ["자정 종료", "오전 종료"])
        XCTAssertEqual(doc.scheduled(on: date("2027-01-02"), calendar: calendar).map(\.title), ["오전 종료", "시점 일정"])
        XCTAssertTrue(doc.scheduled(on: date("2027-01-03"), calendar: calendar).isEmpty)
    }

    func testCalendarOverlapUsesLocalDaysAcrossDaylightSavingTime() throws {
        var dst = calendar
        dst.timeZone = TimeZone(identifier: "America/New_York")!
        let formatter = ISO8601DateFormatter()
        let start = formatter.date(from: "2026-10-31T00:00:00-04:00")!
        let end = formatter.date(from: "2026-11-02T00:00:00-05:00")!
        var doc = TaskDocument()
        try doc.addCalendarPlans([CalendarPlan(key: "dst", title: "시계 변경 주말", calendarTitle: "달력", start: start, end: end, isAllDay: true)])
        let id = doc.tasks[0].id
        for text in ["2026-10-31T23:30:00-04:00", "2026-11-01T23:30:00-05:00"] {
            XCTAssertEqual(doc.scheduled(on: formatter.date(from: text)!, calendar: dst).map(\.id), [id])
        }
        XCTAssertTrue(doc.scheduled(on: end, calendar: dst).isEmpty)
    }

    func testOverlappingEventStartedBeforeMonthKeepsManualPlansOnTheirDate() throws {
        let formatter = ISO8601DateFormatter()
        let start = formatter.date(from: "2026-11-20T00:00:00+09:00")!
        let end = formatter.date(from: "2026-12-03T00:00:00+09:00")!
        var doc = TaskDocument()
        let manual = try doc.add(title: "직접 적은 계획", scheduledDate: date("2026-12-01"))
        try doc.addCalendarPlans([CalendarPlan(key: "overlap", title: "이어지는 일정", calendarTitle: "달력", start: start, end: end, isAllDay: true)])
        let linked = doc.tasks[1].id
        XCTAssertEqual(doc.scheduled(on: date("2026-12-01"), calendar: calendar).map(\.id), [manual, linked])
        XCTAssertEqual(doc.scheduled(on: date("2026-12-02"), calendar: calendar).map(\.id), [linked])
        XCTAssertTrue(doc.scheduled(on: date("2026-12-03"), calendar: calendar).isEmpty)
        XCTAssertEqual(doc.manualPlans(on: date("2026-12-03"), calendar: calendar).map(\.id), [manual])
    }
}
