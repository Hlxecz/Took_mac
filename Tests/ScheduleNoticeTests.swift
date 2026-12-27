import XCTest
@testable import TookCore

final class ScheduleNoticeTests: XCTestCase {
    private var calendar: Calendar {
        var value = Calendar(identifier: .gregorian)
        value.timeZone = TimeZone(identifier: "Asia/Seoul")!
        return value
    }
    private func date(_ value: String) -> Date { ISO8601DateFormatter().date(from: value)! }
    private let now = ISO8601DateFormatter().date(from: "2026-12-06T12:00:00+09:00")!
    private func plan(_ key: String, start: String, end: String, ai: Bool = false) -> CalendarPlan {
        CalendarPlan(key: key, title: key, calendarTitle: "일상", start: date(start), end: date(end),
                     isAllDay: false, createdByTook: ai)
    }

    func testOnlyManualPlansCanAppearInTheCheckableList() throws {
        var doc = TaskDocument()
        let manual = try doc.add(title: "직접 적은 계획", scheduledDate: now)
        try doc.addCalendarPlans([
            plan("가져온 일정", start: "2026-12-06T13:00:00+09:00", end: "2026-12-06T14:00:00+09:00"),
            plan("AI 일정", start: "2026-12-07T13:00:00+09:00", end: "2026-12-07T14:00:00+09:00", ai: true)
        ], now: now)
        XCTAssertEqual(doc.manualPlans(on: now, calendar: calendar).map(\.id), [manual])
        doc.complete(id: manual, now: now, calendar: calendar)
        XCTAssertTrue(doc.manualPlans(on: now, calendar: calendar).isEmpty)
        XCTAssertEqual(doc.history.map(\.task.id), [manual])
        XCTAssertEqual(doc.scheduleNotices(on: now, calendar: calendar).flatMap(\.items).count, 2)
        XCTAssertNil(doc.suppressedCalendarPlans)
    }

    func testNoticesGroupOnlyTodayAndTomorrowWithoutChangingData() throws {
        var doc = TaskDocument()
        let plans = [
            plan("진행 중", start: "2026-12-05T09:00:00+09:00", end: "2026-12-07T09:00:00+09:00"),
            plan("오늘", start: "2026-12-06T14:00:00+09:00", end: "2026-12-06T15:00:00+09:00"),
            plan("내일", start: "2026-12-07T14:00:00+09:00", end: "2026-12-07T15:00:00+09:00"),
            plan("모레 AI", start: "2026-12-08T14:00:00+09:00", end: "2026-12-08T15:00:00+09:00", ai: true),
            plan("먼 미래", start: "2026-12-09T14:00:00+09:00", end: "2026-12-09T15:00:00+09:00"),
            plan("종료됨", start: "2026-12-06T11:00:00+09:00", end: "2026-12-06T12:00:00+09:00")
        ]
        try doc.addCalendarPlans(plans, now: now)
        let before = doc
        let notices = doc.scheduleNotices(on: now, calendar: calendar)
        XCTAssertEqual(notices.map(\.dayOffset), [0, 1])
        XCTAssertEqual(notices.map { $0.items.map(\.title) }, [["진행 중", "오늘"], ["내일"]])
        XCTAssertEqual(notices.last?.title, "내일은 이런 일정이 잡혀 있습니다")
        XCTAssertEqual(Set(notices.map(\.id)).count, 2)
        XCTAssertEqual(doc.scheduled(on: date("2026-12-08T00:00:00+09:00"), calendar: calendar).map(\.title), ["모레 AI"])
        XCTAssertEqual(doc.scheduled(on: now, calendar: calendar).count, 3)
        XCTAssertEqual(doc, before)
    }

    func testManualTomorrowPreviewBecomesACheckablePlanOnItsDate() throws {
        var doc = TaskDocument()
        let tomorrow = date("2026-12-07T00:00:00+09:00")
        let manual = try doc.add(title: "내일 직접 할 일", scheduledDate: tomorrow)
        XCTAssertTrue(doc.manualPlans(on: now, calendar: calendar).isEmpty)
        XCTAssertEqual(doc.scheduleNotices(on: now, calendar: calendar).first?.items.map(\.id), [manual])
        XCTAssertEqual(doc.manualPlans(on: tomorrow, calendar: calendar).map(\.id), [manual])
        XCTAssertTrue(doc.scheduleNotices(on: tomorrow, calendar: calendar).isEmpty)
    }

    func testOverdueManualPlansRemainUntilCompletedAndFuturePlansWait() throws {
        let past = date("2026-12-01T00:00:00+09:00")
        var doc = TaskDocument()
        let old = try doc.add(title: "지난 날짜 계획", scheduledDate: past)
        let today = try doc.add(title: "오늘 계획", scheduledDate: now)
        let tomorrow = date("2026-12-07T00:00:00+09:00")
        let future = try doc.add(title: "내일 계획", scheduledDate: tomorrow)
        let before = doc
        XCTAssertEqual(doc.manualPlans(on: now, calendar: calendar).map(\.id), [old, today])
        XCTAssertEqual(doc.manualPlans(on: tomorrow, calendar: calendar).map(\.id), [old, today, future])
        XCTAssertEqual(doc.scheduled(on: past, calendar: calendar).map(\.id), [old])
        XCTAssertEqual(doc.tasks.count, 3)
        XCTAssertTrue(doc.history.isEmpty)
        XCTAssertEqual(doc, before)
        doc.complete(id: old, now: now, calendar: calendar)
        XCTAssertEqual(doc.manualPlans(on: now, calendar: calendar).map(\.id), [today])
        XCTAssertEqual(doc.history.map(\.task.id), [old])
    }

    func testMidnightRegroupsNoticesAndEndedEventsDisappearOnlyFromNotices() throws {
        var doc = TaskDocument()
        let midnight = date("2026-12-07T00:00:00+09:00")
        try doc.addCalendarPlans([
            plan("내일 약속", start: "2026-12-07T14:00:00+09:00", end: "2026-12-07T15:00:00+09:00"),
            plan("종일 AI", start: "2026-12-06T00:00:00+09:00", end: "2026-12-07T00:00:00+09:00", ai: true)
        ], now: now)
        XCTAssertEqual(doc.scheduleNotices(on: midnight.addingTimeInterval(-1), calendar: calendar).map(\.dayOffset), [0, 1])
        let notices = doc.scheduleNotices(on: midnight, calendar: calendar)
        XCTAssertEqual(notices.map(\.dayOffset), [0])
        XCTAssertEqual(notices.first?.items.map(\.title), ["내일 약속"])
        XCTAssertEqual(doc.tasks.count, 2)
        XCTAssertTrue(doc.history.isEmpty)
    }

    func testNoticeDaysUseLocalCalendarAcrossDaylightSavingTime() throws {
        var dst = Calendar(identifier: .gregorian)
        dst.timeZone = TimeZone(identifier: "America/New_York")!
        let start = date("2026-10-31T12:00:00-04:00")
        var doc = TaskDocument()
        try doc.addCalendarPlans([
            plan("시계 변경 뒤", start: "2026-11-01T23:30:00-05:00", end: "2026-11-02T00:30:00-05:00"),
            plan("다음 날", start: "2026-11-02T12:00:00-05:00", end: "2026-11-02T13:00:00-05:00")
        ], now: start)
        let notices = doc.scheduleNotices(on: start, calendar: dst)
        XCTAssertEqual(notices.map(\.dayOffset), [1])
        XCTAssertEqual(notices.map(\.date), [date("2026-11-01T00:00:00-04:00")])
        XCTAssertEqual(notices.map { $0.items.map(\.title) }, [["시계 변경 뒤"]])
    }
}
