import Foundation

public struct ScheduleNotice: Identifiable, Sendable {
    public let date: Date
    public let dayOffset: Int
    public let items: [TaskItem]
    public var id: Date { date }
    public var shortTitle: String { dayOffset == 0 ? "오늘" : dayOffset == 1 ? "내일" : "모레" }
    public var title: String {
        "\(shortTitle)\(dayOffset == 2 ? "는" : "은") 이런 일정이 잡혀 있습니다"
    }
}

extension TaskDocument {
    public func manualPlans(on date: Date, calendar: Calendar = .current) -> [TaskItem] {
        pending(on: date, calendar: calendar).filter { $0.calendarPlan == nil }
    }

    public func scheduleNotices(on date: Date, calendar: Calendar = .current) -> [ScheduleNotice] {
        let today = calendar.startOfDay(for: date)
        return (0...2).compactMap { offset in
            let day = calendar.date(byAdding: .day, value: offset, to: today)!
            let items = tasks.filter { item in
                if let plan = item.calendarPlan {
                    guard !item.hasEnded(on: date, calendar: calendar) else { return false }
                    return offset == 0 ? calendar.startOfDay(for: plan.start) <= today
                        : calendar.isDate(plan.start, inSameDayAs: day)
                }
                return offset == 1 && calendar.isDate(item.scheduledDate, inSameDayAs: day)
            }.sorted { $0.scheduledDate == $1.scheduledDate ? $0.createdAt < $1.createdAt : $0.scheduledDate < $1.scheduledDate }
            return items.isEmpty ? nil : ScheduleNotice(date: day, dayOffset: offset, items: items)
        }
    }
}
