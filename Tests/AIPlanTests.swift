import XCTest
@testable import TookCore

final class AIPlanTests: XCTestCase {
    private var calendar: Calendar {
        var value = Calendar(identifier: .gregorian)
        value.timeZone = TimeZone(identifier: "Asia/Seoul")!
        return value
    }

    func testStructuredTimingsAndDuplicateResults() throws {
        let json = #"{"events":[{"title":"회의","start":"2026-12-01T15:00:00+09:00","end":"2026-12-01T16:00:00+09:00","allDay":false},{"title":"회의","start":"2026-12-01T15:00:00+09:00","end":"2026-12-01T16:00:00+09:00","allDay":false}],"question":""}"#
        let result = try AIPlanResult.decode(Data(json.utf8), calendar: calendar)
        XCTAssertEqual(result.events.count, 1)
        let dates = try result.events[0].dates(calendar: calendar)
        XCTAssertEqual(dates.end.timeIntervalSince(dates.start), 3600)
    }

    func testInvalidOutputCannotBecomeCalendarEvents() throws {
        let invalid = [
            #"{"events":[],"question":""}"#,
            #"{"events":[{"title":"회의","start":"내일","end":"2026-12-01T16:00:00+09:00","allDay":false}],"question":""}"#,
            #"{"events":[{"title":"회의","start":"2026-12-01T16:00:00+09:00","end":"2026-12-01T15:00:00+09:00","allDay":false}],"question":""}"#,
            #"{"events":[{"title":" ","start":"2026-12-01T15:00:00+09:00","end":"2026-12-01T16:00:00+09:00","allDay":false}],"question":""}"#,
            #"{"events":[{"title":"종일","start":"2026-12-01T15:00:00+09:00","end":"2026-12-02T15:00:00+09:00","allDay":true}],"question":""}"#
        ]
        for json in invalid { XCTAssertThrowsError(try AIPlanResult.decode(Data(json.utf8), calendar: calendar)) }
    }

    func testAllDayUsesExclusiveEndAndAmbiguityCanAskAQuestion() throws {
        let json = #"{"events":[{"title":"보고서","start":"2026-12-01T00:00:00+09:00","end":"2026-12-02T00:00:00+09:00","allDay":true}],"question":""}"#
        let result = try AIPlanResult.decode(Data(json.utf8), calendar: calendar)
        XCTAssertEqual(try result.events[0].dates(calendar: calendar).end.timeIntervalSince(result.events[0].dates(calendar: calendar).start), 86400)
        let question = try AIPlanResult.decode(Data(#"{"events":[],"question":"몇 주 동안 반복할까요?"}"#.utf8), calendar: calendar)
        XCTAssertTrue(question.events.isEmpty)
        XCTAssertFalse(question.question.isEmpty)
    }

    func testMultiDayAllDayResultRemainsOneEventAcrossNewYear() throws {
        let json = #"{"events":[{"title":"연말 여행","start":"2026-12-30T00:00:00+09:00","end":"2027-01-03T00:00:00+09:00","allDay":true}],"question":""}"#
        let result = try AIPlanResult.decode(Data(json.utf8), calendar: calendar)
        XCTAssertEqual(result.events.count, 1)
        let event = try XCTUnwrap(result.events.first)
        let dates = try event.dates(calendar: calendar)
        XCTAssertTrue(event.allDay)
        XCTAssertEqual(calendar.dateComponents([.day], from: dates.start, to: dates.end).day, 4)
        XCTAssertEqual(calendar.component(.year, from: dates.start), 2026)
        XCTAssertEqual(calendar.component(.year, from: dates.end), 2027)
        XCTAssertEqual(calendar.component(.day, from: dates.end), 3)
    }

    func testAICreatedFutureEventsSurviveWeekWindowWithoutDuplicates() throws {
        let now = ISO8601DateFormatter().date(from: "2026-11-30T12:00:00+09:00")!
        let start = ISO8601DateFormatter().date(from: "2027-01-10T15:00:00+09:00")!
        let event = CalendarPlan(key: "created", title: "발표", calendarTitle: "달력", start: start,
                                 end: start.addingTimeInterval(3600), isAllDay: false,
                                 calendarID: "calendar", eventIdentifier: "event", createdByTook: true)
        var doc = TaskDocument()
        let manual = try doc.add(title: "수동 계획", scheduledDate: now)
        try doc.addCalendarPlans([event], now: now)
        let created = doc.tasks[1].id
        try doc.syncCalendarPlans([event], now: now, calendar: calendar)
        XCTAssertEqual(doc.tasks.map(\.id), [manual, created])
        let loaded = try JSONDecoder().decode(TaskDocument.self, from: JSONEncoder().encode(doc))
        XCTAssertEqual(loaded.tasks[1].calendarPlan, event)
        XCTAssertEqual(loaded.upcoming(after: now, calendar: calendar).map(\.id), [created])
        doc.delete(id: created, now: now)
        try doc.syncCalendarPlans([event], now: now, calendar: calendar)
        XCTAssertEqual(doc.tasks.map(\.id), [manual])
    }
}
