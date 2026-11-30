import Foundation

public struct CalendarPlan: Codable, Equatable, Sendable {
    public let key: String
    public let title: String
    public let calendarTitle: String
    public let start: Date
    public let end: Date
    public let isAllDay: Bool
    public let calendarID: String?
    public let eventIdentifier: String?
    public let createdByTook: Bool?

    public init(key: String, title: String, calendarTitle: String, start: Date, end: Date, isAllDay: Bool,
                calendarID: String? = nil, eventIdentifier: String? = nil, createdByTook: Bool? = nil) {
        self.key = key
        self.title = title
        self.calendarTitle = calendarTitle
        self.start = start
        self.end = end
        self.isAllDay = isAllDay
        self.calendarID = calendarID
        self.eventIdentifier = eventIdentifier
        self.createdByTook = createdByTook
    }

    public static func window(from date: Date, calendar: Calendar = .current) -> DateInterval {
        let start = calendar.startOfDay(for: date)
        return DateInterval(start: start, end: calendar.date(byAdding: .day, value: 7, to: start)!)
    }

    public func reminderDate(calendar: Calendar = .current) -> Date {
        let day = calendar.date(byAdding: .day, value: -2, to: calendar.startOfDay(for: start))!
        return calendar.date(bySettingHour: 9, minute: 0, second: 0, of: day)!
    }

    public func isSameSourceOccurrence(as other: CalendarPlan) -> Bool {
        if key == other.key { return true }
        guard let eventIdentifier, eventIdentifier == other.eventIdentifier,
              let calendarID, calendarID == other.calendarID else { return false }
        // 같은 반복 일정 ID라도 회차가 다르면 다른 일정이다.
        return key.split(separator: "|").last == other.key.split(separator: "|").last
    }
}

extension TaskDocument {
    public mutating func syncCalendarPlans(_ plans: [CalendarPlan], now: Date = Date(), calendar: Calendar = .current,
                                          additionalWindow: DateInterval? = nil) throws {
        let window = CalendarPlan.window(from: now, calendar: calendar)
        var incoming: [String: CalendarPlan] = [:]
        for plan in plans where plan.createdByTook == true || (plan.end > window.start && plan.start < window.end)
            || (additionalWindow.map { plan.end > $0.start && plan.start < $0.end } ?? false) {
            guard !plan.key.isEmpty, plan.end >= plan.start else { throw TaskError.invalidDocument }
            incoming[plan.key] = plan
        }
        suppressedCalendarPlans = suppressedCalendarPlans?.filter { $0.value > window.start }
        tasks.removeAll { task in
            guard let plan = task.calendarPlan else { return false }
            return incoming[plan.key] == nil || suppressedCalendarPlans?[plan.key] != nil
        }
        for plan in incoming.values.sorted(by: { $0.start == $1.start ? $0.key < $1.key : $0.start < $1.start }) {
            guard suppressedCalendarPlans?[plan.key] == nil else { continue }
            upsertCalendarPlan(plan, now: now)
        }
        try validate()
    }

    public mutating func addCalendarPlans(_ plans: [CalendarPlan], now: Date = Date()) throws {
        for plan in plans { upsertCalendarPlan(plan, now: now) }
        try validate()
    }

    private mutating func upsertCalendarPlan(_ plan: CalendarPlan, now: Date) {
        if let index = tasks.firstIndex(where: { $0.calendarPlan?.key == plan.key }) {
            tasks[index].title = plan.title
            tasks[index].scheduledDate = plan.start
            tasks[index].calendarPlan = plan
        } else {
            var task = TaskItem(title: plan.title, scheduledDate: plan.start, createdAt: now)
            task.calendarPlan = plan
            tasks.append(task)
        }
    }
}
