import AppKit
import Combine
import EventKit
import TookCore

struct CalendarChoice: Identifiable {
    let id: String
    let title: String
    let account: String
    let writable: Bool
}

@MainActor
final class CalendarSync: ObservableObject {
    @Published private(set) var calendars: [CalendarChoice] = []
    @Published private(set) var selectedIDs: Set<String>
    @Published private(set) var authorized = false
    @Published private(set) var requesting = false
    @Published private(set) var status = "맥 캘린더에 연결된 구글 일정을 가져올 수 있어요."
    @Published private(set) var lastSynced: Date?
    private let events = EKEventStore()
    private let store: TaskStore
    private var subscriptions = Set<AnyCancellable>()
    private var visibleMonth: DateInterval?
    var writableCalendars: [CalendarChoice] { calendars.filter(\.writable) }
    var defaultWriteCalendarID: String {
        let preferred = UserDefaults.standard.string(forKey: "aiCalendarID")
        return writableCalendars.first { $0.id == preferred }?.id
            ?? writableCalendars.first { selectedIDs.contains($0.id) }?.id
            ?? writableCalendars.first { $0.id == events.defaultCalendarForNewEvents?.calendarIdentifier }?.id
            ?? writableCalendars.first?.id ?? ""
    }

    init(store: TaskStore) {
        self.store = store
        selectedIDs = Set(UserDefaults.standard.stringArray(forKey: "calendarIDs") ?? [])
        NotificationCenter.default.publisher(for: .EKEventStoreChanged, object: events)
            .debounce(for: .seconds(1), scheduler: RunLoop.main)
            .sink { [weak self] _ in self?.refresh() }.store(in: &subscriptions)
        Timer.publish(every: 300, on: .main, in: .common).autoconnect()
            .sink { [weak self] _ in self?.refresh() }.store(in: &subscriptions)
        refresh()
    }

    func connect() {
        guard !requesting else { return }
        requesting = true
        events.requestFullAccessToEvents { [weak self] granted, error in
            let message = error?.localizedDescription
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.requesting = false
                if let message { self.status = "캘린더에 연결하지 못했어요: \(message)" }
                else if granted { self.refresh() }
                else { self.authorized = false; self.status = "시스템 설정 → 개인정보 보호 및 보안 → 캘린더에서 Took Mac을 허용해 주세요." }
            }
        }
    }

    func select(_ id: String, enabled: Bool) {
        if enabled { selectedIDs.insert(id) } else { selectedIDs.remove(id) }
        UserDefaults.standard.set(selectedIDs.sorted(), forKey: "calendarIDs")
        refresh()
    }

    func deselectAll() {
        selectedIDs = []
        UserDefaults.standard.removeObject(forKey: "calendarIDs")
        _ = store.syncCalendarPlans([], now: Date())
        refresh()
    }

    func refreshFromServer() {
        guard authorized else { return }
        events.refreshSourcesIfNecessary()
        refresh()
    }

    func showMonth(_ date: Date) {
        let month = Calendar.current.dateInterval(of: .month, for: date)!
        let today = Calendar.current.startOfDay(for: Date())
        visibleMonth = month.end > today ? DateInterval(start: max(month.start, today), end: month.end) : nil
        refresh()
    }

    func refresh() {
        authorized = EKEventStore.authorizationStatus(for: .event) == .fullAccess
        guard authorized else {
            calendars = []
            if !selectedIDs.isEmpty { status = "캘린더 권한이 필요해요. 기존에 가져온 일정은 유지됩니다." }
            return
        }
        let available = events.calendars(for: .event)
        calendars = available.sorted { ($0.source.title, $0.title) < ($1.source.title, $1.title) }
            .map { CalendarChoice(id: $0.calendarIdentifier, title: $0.title, account: $0.source.title, writable: $0.allowsContentModifications) }
        let selected = available.filter { selectedIDs.contains($0.calendarIdentifier) }
        // 계정 동기화가 잠깐 끊겨도 캐시된 일정을 비우지 않는다.
        guard selectedIDs.isEmpty || Set(selected.map(\.calendarIdentifier)) == selectedIDs else {
            status = "선택한 캘린더를 찾을 수 없어요. 맥 캘린더의 계정 연결을 확인해 주세요."
            return
        }
        let now = Date()
        let window = CalendarPlan.window(from: now)
        let monthWindow = visibleMonth.flatMap { month in
            month.end > window.start ? DateInterval(start: max(month.start, window.start), end: month.end) : nil
        }
        var matching = selected.isEmpty ? [] : events.events(matching: events.predicateForEvents(withStart: window.start, end: window.end, calendars: selected))
        if let monthWindow, !selected.isEmpty {
            matching += events.events(matching: events.predicateForEvents(withStart: monthWindow.start, end: monthWindow.end, calendars: selected))
        }
        let existingPins = store.document.tasks.compactMap(\.calendarPlan).filter { $0.createdByTook == true }
        let pinnedKeys = Set(existingPins.map(\.key))
        var plans = matching.filter { event in
            event.status != .canceled && !(event.attendees?.contains { $0.isCurrentUser && $0.participantStatus == .declined } ?? false)
        }.map { event in
            let snapshot = snapshot(event)
            return pinnedKeys.contains(snapshot.key) ? self.snapshot(event, createdByTook: true) : snapshot
        }
        for pin in existingPins where !plans.contains(where: { $0.key == pin.key }) {
            guard let calendarID = pin.calendarID, selectedIDs.contains(calendarID) else { continue }
            if let eventID = pin.eventIdentifier, let event = events.event(withIdentifier: eventID) {
                if event.status != .canceled { plans.append(snapshot(event, createdByTook: true)) }
            } else {
                // 직접 만든 계획은 계정 동기화 중 ID 조회가 빠져도 완료할 때까지 보존한다.
                plans.append(pin)
            }
        }
        var unique: [String: CalendarPlan] = [:]
        for plan in plans { unique[plan.key] = plan }
        plans = Array(unique.values)
        if store.syncCalendarPlans(plans, now: now, additionalWindow: monthWindow) {
            lastSynced = now
            status = selected.isEmpty ? "가져올 캘린더를 선택해 주세요." : "\(visibleMonth == nil ? "앞으로 7일" : "일주일·선택한 달") 일정 \(plans.count)개를 확인했어요."
        } else { status = "일정을 저장하지 못했어요. 계획 화면의 오류를 확인해 주세요." }
    }

    func createEvents(_ drafts: [AIEventDraft], calendarID: String) throws -> (count: Int, savedToTook: Bool) {
        guard EKEventStore.authorizationStatus(for: .event) == .fullAccess else { throw CalendarWriteError.permission }
        guard !store.loadFailed else { throw CalendarWriteError.storage }
        guard let calendar = events.calendar(withIdentifier: calendarID), calendar.allowsContentModifications else {
            throw CalendarWriteError.calendar
        }
        guard !drafts.isEmpty, drafts.count <= 20 else { throw AIPlanError.invalidResult }
        let dates = try drafts.map { try $0.dates() }
        var created: [EKEvent] = []
        do {
            for (draft, dates) in zip(drafts, dates) {
                let event = EKEvent(eventStore: events)
                event.calendar = calendar
                event.title = draft.title.trimmingCharacters(in: .whitespacesAndNewlines)
                event.startDate = dates.start
                event.endDate = dates.end
                event.isAllDay = draft.allDay
                event.timeZone = draft.allDay ? nil : .current
                try events.save(event, span: .thisEvent, commit: false)
                created.append(event)
            }
            try events.commit()
        } catch { events.reset(); throw error }
        selectedIDs.insert(calendarID)
        UserDefaults.standard.set(selectedIDs.sorted(), forKey: "calendarIDs")
        UserDefaults.standard.set(calendarID, forKey: "aiCalendarID")
        let plans = created.map { snapshot($0, createdByTook: true) }
        let saved = store.change("AI가 정리한 일정 \(plans.count)개를 추가했어요", allowsUndo: false) {
            try $0.addCalendarPlans(plans)
        }
        // 캘린더 저장 성공 후 로컬 저장 실패를 재시도로 오인해 중복 등록하지 않게 결과를 구분한다.
        if saved { refresh() }
        return (created.count, saved)
    }

    @discardableResult
    func deleteLinkedTask(id: UUID) throws -> Bool {
        store.refresh()
        guard !store.loadFailed else { throw CalendarWriteError.storage }
        guard let task = store.document.tasks.first(where: { $0.id == id }) else { return true }
        guard let plan = task.calendarPlan else {
            return store.change("휴지통으로 옮겼어요") { $0.delete(id: id) }
        }
        guard EKEventStore.authorizationStatus(for: .event) == .fullAccess else { throw CalendarWriteError.permission }
        let calendarID = plan.calendarID ?? String(plan.key.split(separator: "|").first ?? "")
        guard let calendar = events.calendar(withIdentifier: calendarID) else { throw CalendarWriteError.sourceCalendar }
        guard calendar.allowsContentModifications else { throw CalendarWriteError.readOnly }
        if let event = try sourceEvent(for: plan, calendar: calendar) {
            try events.remove(event, span: .thisEvent, commit: true)
        }
        let saved = store.change("캘린더에서도 삭제하고 휴지통으로 옮겼어요", allowsUndo: false) {
            $0.delete(id: id, calendarDeleted: true)
        }
        if !saved { store.error = "원본 캘린더에서는 삭제했지만 Took 휴지통 저장에 실패했어요. 저장 파일을 확인해 주세요." }
        return saved
    }

    @discardableResult
    func restoreLinkedRecord(id: UUID) throws -> Bool {
        store.refresh()
        guard !store.loadFailed else { throw CalendarWriteError.storage }
        guard let record = store.document.history.first(where: { $0.id == id }) else { return true }
        guard record.calendarDeleted == true, let plan = record.task.calendarPlan else {
            return store.change("계획을 복원했어요") { $0.restore(recordID: id) }
        }
        guard EKEventStore.authorizationStatus(for: .event) == .fullAccess else { throw CalendarWriteError.permission }
        let calendarID = plan.calendarID ?? String(plan.key.split(separator: "|").first ?? "")
        guard let calendar = events.calendar(withIdentifier: calendarID) else { throw CalendarWriteError.sourceCalendar }
        guard calendar.allowsContentModifications else { throw CalendarWriteError.readOnly }
        let event = EKEvent(eventStore: events)
        event.calendar = calendar; event.title = plan.title
        event.startDate = plan.start; event.endDate = plan.end; event.isAllDay = plan.isAllDay
        event.timeZone = plan.isAllDay ? nil : .current
        try events.save(event, span: .thisEvent, commit: true)
        let replacement = snapshot(event, createdByTook: true)
        selectedIDs.insert(calendarID)
        UserDefaults.standard.set(selectedIDs.sorted(), forKey: "calendarIDs")
        let saved = store.change("캘린더와 Took에 복원했어요", allowsUndo: false) {
            $0.restore(recordID: id, replacementCalendarPlan: replacement)
        }
        if !saved { store.error = "캘린더에는 다시 추가했지만 Took 기록 저장에 실패했어요. 중복 추가하지 말고 저장 파일을 확인해 주세요." }
        return saved
    }

    private func sourceEvent(for plan: CalendarPlan, calendar: EKCalendar) throws -> EKEvent? {
        let predicate = events.predicateForEvents(withStart: plan.start.addingTimeInterval(-1),
                                                 end: max(plan.end, plan.start.addingTimeInterval(1)).addingTimeInterval(1),
                                                 calendars: [calendar])
        let matching = events.events(matching: predicate)
        if let found = matching.first(where: { plan.isSameSourceOccurrence(as: snapshot($0)) }) { return found }
        if let eventID = plan.eventIdentifier, let found = events.event(withIdentifier: eventID),
           plan.isSameSourceOccurrence(as: snapshot(found)) { return found }
        let pieces = plan.key.split(separator: "|", omittingEmptySubsequences: false)
        let externalID = pieces.dropFirst().dropLast().joined(separator: "|")
        let related = events.calendarItems(withExternalIdentifier: externalID).compactMap { $0 as? EKEvent }
            .filter { $0.calendar.calendarIdentifier == calendar.calendarIdentifier }
        if let found = related.first(where: { plan.isSameSourceOccurrence(as: snapshot($0)) }) { return found }
        if !related.isEmpty { throw CalendarWriteError.changedEvent }
        return nil
    }

    private func snapshot(_ event: EKEvent, createdByTook: Bool = false) -> CalendarPlan {
        let identity = event.calendarItemExternalIdentifier ?? event.calendarItemIdentifier
        let occurrence = event.occurrenceDate ?? event.startDate!
        let key = "\(event.calendar.calendarIdentifier)|\(identity)|\(event.hasRecurrenceRules || event.isDetached ? String(occurrence.timeIntervalSince1970) : "single")"
        let title = (event.title ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return CalendarPlan(key: key, title: title.isEmpty ? "제목 없는 일정" : String(title.prefix(300)),
                            calendarTitle: event.calendar.title, start: event.startDate, end: event.endDate,
                            isAllDay: event.isAllDay, calendarID: event.calendar.calendarIdentifier,
                            eventIdentifier: event.eventIdentifier, createdByTook: createdByTook ? true : nil)
    }
}

enum CalendarWriteError: LocalizedError {
    case permission, calendar, storage, changedEvent, sourceCalendar, readOnly
    var errorDescription: String? {
        switch self {
        case .permission: "캘린더 연결에서 접근을 먼저 허용해 주세요."
        case .calendar: "일정을 추가할 수 있는 캘린더를 선택해 주세요."
        case .storage: "Took 저장 파일을 확인한 뒤 다시 시도해 주세요."
        case .changedEvent: "원본 반복 일정이 변경됐어요. 캘린더를 새로고침한 뒤 다시 삭제해 주세요."
        case .sourceCalendar: "원본 캘린더를 찾지 못했어요. 계정 연결을 확인해 주세요."
        case .readOnly: "읽기 전용 캘린더라 원본 일정을 변경할 수 없어요."
        }
    }
}
