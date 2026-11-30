import XCTest
@testable import TookCore

final class CalendarDeletionTests: XCTestCase {
    private let start = Date(timeIntervalSinceReferenceDate: 800000000)
    private func plan(_ key: String, eventID: String = "event", calendarID: String = "calendar") -> CalendarPlan {
        CalendarPlan(key: key, title: "회의", calendarTitle: "달력", start: start,
                     end: start.addingTimeInterval(3600), isAllDay: false,
                     calendarID: calendarID, eventIdentifier: eventID, createdByTook: true)
    }

    func testRecurringEventNeverMatchesADifferentOccurrenceOrCalendar() {
        let selected = plan("calendar|uid|100")
        XCTAssertTrue(selected.isSameSourceOccurrence(as: plan("calendar|uid|100", eventID: "new-local-id")))
        XCTAssertTrue(selected.isSameSourceOccurrence(as: plan("calendar|new-uid|100")))
        XCTAssertFalse(selected.isSameSourceOccurrence(as: plan("calendar|uid|200")))
        XCTAssertFalse(selected.isSameSourceOccurrence(as: plan("other|uid|100", calendarID: "other")))
    }

    func testRemoteDeletionRecordPersistsAndRestoreUsesNewCalendarIdentity() throws {
        let original = plan("calendar|old|single")
        let restored = plan("calendar|restored|single", eventID: "restored")
        var doc = TaskDocument()
        let manual = try doc.add(title: "남길 계획", scheduledDate: start)
        try doc.addCalendarPlans([original], now: start)
        let id = doc.tasks[1].id
        doc.delete(id: id, now: start, calendarDeleted: true)
        XCTAssertEqual(doc.tasks.map(\.id), [manual])
        XCTAssertEqual(doc.history.first?.calendarDeleted, true)
        doc = try JSONDecoder().decode(TaskDocument.self, from: JSONEncoder().encode(doc))
        doc.restore(recordID: doc.history[0].id, replacementCalendarPlan: restored)
        XCTAssertTrue(doc.history.isEmpty)
        XCTAssertEqual(doc.tasks.map(\.id), [manual, id])
        XCTAssertEqual(doc.tasks[1].calendarPlan, restored)
        try doc.syncCalendarPlans([original, restored], now: start)
        XCTAssertEqual(doc.tasks.compactMap { $0.calendarPlan?.key }, [restored.key])
    }

    func testLegacyHistoryWithoutCalendarDeletionMarkerStillLoads() throws {
        let legacy = #"{"version":1,"tasks":[],"history":[{"id":"00000000-0000-0000-0000-000000000001","task":{"id":"00000000-0000-0000-0000-000000000002","title":"기존 기록","scheduledDate":0,"repeatRule":"none","createdAt":0},"date":0,"kind":"deleted"}]}"#
        var doc = try JSONDecoder().decode(TaskDocument.self, from: Data(legacy.utf8))
        XCTAssertNil(doc.history[0].calendarDeleted)
        doc.restore(recordID: doc.history[0].id)
        XCTAssertEqual(doc.tasks.count, 1)
        XCTAssertTrue(doc.history.isEmpty)
    }
}
