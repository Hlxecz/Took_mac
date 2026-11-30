import Foundation

public struct AIEventDraft: Codable, Equatable, Sendable, Identifiable {
    public var title: String
    public var start: String
    public var end: String
    public var allDay: Bool
    public var id: String { "\(title)|\(start)|\(end)|\(allDay)" }

    public init(title: String, start: String, end: String, allDay: Bool) {
        self.title = title
        self.start = start
        self.end = end
        self.allDay = allDay
    }

    public func dates(calendar: Calendar = .current) throws -> (start: Date, end: Date) {
        let formatter = ISO8601DateFormatter()
        guard let startDate = formatter.date(from: start), let endDate = formatter.date(from: end),
              endDate > startDate, endDate.timeIntervalSince(startDate) <= 366 * 86400,
              !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, title.count <= 300 else {
            throw AIPlanError.invalidResult
        }
        if allDay && (calendar.startOfDay(for: startDate) != startDate || calendar.startOfDay(for: endDate) != endDate) {
            throw AIPlanError.invalidResult
        }
        return (startDate, endDate)
    }
}

public struct AIPlanResult: Codable, Equatable, Sendable {
    public let events: [AIEventDraft]
    public let question: String

    public static func decode(_ data: Data, calendar: Calendar = .current) throws -> AIPlanResult {
        guard data.count <= 65536 else { throw AIPlanError.invalidResult }
        let result = try JSONDecoder().decode(Self.self, from: data)
        guard result.events.count <= 20, result.question.count <= 1000,
              !result.events.isEmpty || !result.question.isEmpty else { throw AIPlanError.invalidResult }
        for event in result.events { _ = try event.dates(calendar: calendar) }
        var seen = Set<String>()
        return AIPlanResult(events: result.events.filter { seen.insert($0.id).inserted }, question: result.question)
    }

    public static let schema = #"""
    {"type":"object","properties":{"events":{"type":"array","items":{"type":"object","properties":{"title":{"type":"string"},"start":{"type":"string"},"end":{"type":"string"},"allDay":{"type":"boolean"}},"required":["title","start","end","allDay"],"additionalProperties":false}},"question":{"type":"string"}},"required":["events","question"],"additionalProperties":false}
    """#
}

public enum AIPlanError: LocalizedError {
    case invalidResult
    public var errorDescription: String? {
        "날짜와 시간을 정리하지 못했어요. 날짜·시간을 조금 더 구체적으로 적어 주세요."
    }
}
