import Foundation

public enum CalendarMonth {
    public static func cells(for date: Date, calendar: Calendar = .current) -> [Date?] {
        let start = calendar.dateInterval(of: .month, for: date)!.start
        let days = calendar.range(of: .day, in: .month, for: start)!
        let padding = (calendar.component(.weekday, from: start) - calendar.firstWeekday + 7) % 7
        var result: [Date?] = Array(repeating: nil, count: padding)
        result += days.map { calendar.date(byAdding: .day, value: $0 - 1, to: start) }
        result += Array(repeating: nil, count: (7 - result.count % 7) % 7)
        return result
    }
}
