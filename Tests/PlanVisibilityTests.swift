import XCTest
@testable import TookCore

final class PlanVisibilityTests: XCTestCase {
    private var calendar: Calendar {
        var value = Calendar(identifier: .gregorian)
        value.timeZone = TimeZone(identifier: "Asia/Seoul")!
        return value
    }
    private func date(_ value: String) -> Date { ISO8601DateFormatter().date(from: value)! }
    private func plan(_ key: String, start: Date, end: Date, created: Bool = false, allDay: Bool = false) -> CalendarPlan {
        CalendarPlan(key: key, title: key, calendarTitle: "달력", start: start, end: end,
                     isAllDay: allDay, createdByTook: created)
    }

    func testImportedAndAICreatedSchedulesHideAtEndWithoutDeletingData() throws {
        let start = date("2026-12-05T10:00:00+09:00")
        let end = date("2026-12-05T11:00:00+09:00")
        var doc = TaskDocument()
        try doc.addCalendarPlans([plan("가져온 일정", start: start, end: end),
                                  plan("AI 일정", start: start, end: end, created: true)], now: start)
        let before = doc
        XCTAssertEqual(doc.pending(on: end.addingTimeInterval(-1), calendar: calendar).count, 2)
        XCTAssertTrue(doc.pending(on: end, calendar: calendar).isEmpty)
        XCTAssertTrue(doc.pending(on: end.addingTimeInterval(86400), calendar: calendar).isEmpty)
        XCTAssertTrue(doc.upcoming(after: end, calendar: calendar).isEmpty)
        XCTAssertEqual(doc.scheduled(on: start, calendar: calendar).count, 2)
        XCTAssertEqual(doc, before)
        XCTAssertTrue(doc.history.isEmpty)
    }

    func testManualPlansRemainAfterTheirDayAndTomorrowJoinsTheList() throws {
        let today = date("2026-12-05T00:00:00+09:00")
        let tomorrow = date("2026-12-06T00:00:00+09:00")
        var doc = TaskDocument()
        let old = try doc.add(title: "끝낼 때까지 남을 계획", scheduledDate: today)
        let next = try doc.add(title: "내일 계획", scheduledDate: tomorrow)
        XCTAssertEqual(doc.pending(on: tomorrow.addingTimeInterval(-1), calendar: calendar).map(\.id), [old])
        XCTAssertEqual(doc.pending(on: tomorrow, calendar: calendar).map(\.id), [old, next])
        XCTAssertEqual(doc.scheduled(on: today, calendar: calendar).map(\.id), [old])
        XCTAssertEqual(doc.tasks.count, 2)
    }

    func testAllDayAndMultidayPlansStayUntilExclusiveEnd() throws {
        let start = date("2026-12-04T00:00:00+09:00")
        let end = date("2026-12-07T00:00:00+09:00")
        var doc = TaskDocument()
        try doc.addCalendarPlans([plan("여러 날 일정", start: start, end: end, allDay: true)], now: start)
        XCTAssertEqual(doc.pending(on: date("2026-12-05T12:00:00+09:00"), calendar: calendar).count, 1)
        XCTAssertEqual(doc.pending(on: end.addingTimeInterval(-1), calendar: calendar).count, 1)
        XCTAssertTrue(doc.pending(on: end, calendar: calendar).isEmpty)
    }

    func testLegacyFileKeepsPastPlansVisibleWithoutChangingStoredContents() throws {
        let data = Data(#"{"version":1,"tasks":[{"id":"00000000-0000-0000-0000-000000000001","title":"기존 계획","scheduledDate":0,"repeatRule":"none","createdAt":0}],"history":[]}"#.utf8)
        let doc = try JSONDecoder().decode(TaskDocument.self, from: data)
        XCTAssertEqual(doc.manualPlans(on: date("2026-12-05T12:00:00+09:00"), calendar: calendar).map(\.title), ["기존 계획"])
        XCTAssertEqual(doc.scheduled(on: Date(timeIntervalSinceReferenceDate: 0), calendar: calendar).count, 1)
        let loaded = try JSONDecoder().decode(TaskDocument.self, from: JSONEncoder().encode(doc))
        XCTAssertEqual(loaded, doc)
    }

    func testWidgetTimelineIncludesDistinctEndingsAndDSTMidnight() throws {
        var dst = Calendar(identifier: .gregorian)
        dst.timeZone = TimeZone(identifier: "America/New_York")!
        let now = date("2026-11-01T00:30:00-04:00")
        let first = date("2026-11-01T01:30:00-04:00")
        let second = date("2026-11-01T01:30:00-05:00")
        let midnight = date("2026-11-02T00:00:00-05:00")
        var doc = TaskDocument()
        try doc.addCalendarPlans([plan("첫 종료", start: now, end: first), plan("중복 종료", start: now, end: first),
                                  plan("두 번째 종료", start: now, end: second), plan("다음 날", start: now, end: midnight.addingTimeInterval(3600))], now: now)
        XCTAssertEqual(doc.planTimelineDates(from: now, calendar: dst), [now, first, second, midnight])
        XCTAssertEqual(doc.planTimelineDates(from: first, calendar: dst), [first, second, midnight])
    }
}
