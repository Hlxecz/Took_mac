import SwiftUI
import AppKit
import TookCore

struct UpcomingCalendarView<Row: View>: View {
    let tasks: [TaskItem]
    @Binding var month: Date
    @Binding var selection: Date
    let accent: Color
    let row: (TaskItem) -> Row
    private let calendar = Calendar.current

    var body: some View {
        GeometryReader { geometry in
            let cells = CalendarMonth.cells(for: month, calendar: calendar)
            let rows = max(cells.count / 7, 1)
            let compact = geometry.size.height < 320
            let calendarHeight = min(geometry.size.height * 0.48, 215)
            let cellHeight = max((calendarHeight - (compact ? 50 : 58) - CGFloat(rows - 1) * 3) / CGFloat(rows), 14)
            let counts = Dictionary(uniqueKeysWithValues: cells.compactMap { $0 }.map { day in
                (day, tasks.filter { $0.occurs(on: day, calendar: calendar) }.count)
            })
            let selected = tasks.filter { $0.occurs(on: selection, calendar: calendar) }
                .sorted { $0.scheduledDate < $1.scheduledDate }
            VStack(spacing: compact ? 8 : 12) {
                VStack(spacing: compact ? 5 : 9) {
                    HStack(spacing: 8) {
                        Text(month.formatted(.dateTime.year().month(.wide).locale(Locale(identifier: "ko_KR"))))
                            .font(.system(size: 17, weight: .semibold))
                        Spacer()
                        Button("오늘") { month = Date(); selection = Date() }
                            .font(.system(size: 11)).buttonStyle(.plain).foregroundStyle(accent)
                        Button { moveMonth(-1) } label: {
                            Image(systemName: "chevron.left").frame(width: 28, height: 28).contentShape(Rectangle())
                        }.buttonStyle(.plain).accessibilityLabel("이전 달")
                        Button { moveMonth(1) } label: {
                            Image(systemName: "chevron.right").frame(width: 28, height: 28).contentShape(Rectangle())
                        }.buttonStyle(.plain).accessibilityLabel("다음 달")
                    }
                    HStack(spacing: 0) {
                        ForEach(0..<7, id: \.self) { index in
                            Text(["일", "월", "화", "수", "목", "금", "토"][(calendar.firstWeekday - 1 + index) % 7])
                                .font(.system(size: 10, weight: .medium)).foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity)
                        }
                    }
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 3), count: 7), spacing: 3) {
                        ForEach(cells.indices, id: \.self) { index in
                            if let date = cells[index] {
                                day(date, count: counts[calendar.startOfDay(for: date)] ?? 0, height: cellHeight)
                            } else {
                                Color.clear.frame(height: cellHeight).accessibilityHidden(true)
                            }
                        }
                    }
                }
                .contentShape(Rectangle())
                .background(CalendarScrollBridge(onMove: moveMonth).frame(maxWidth: .infinity, maxHeight: .infinity))
                .simultaneousGesture(DragGesture(minimumDistance: 20).onEnded { value in
                    let x = value.translation.width, y = value.translation.height
                    if abs(x) >= 45 && abs(x) > abs(y) * 1.4 { moveMonth(x < 0 ? 1 : -1) }
                })
                Divider().opacity(0.5)
                HStack {
                    Text(selection.formatted(.dateTime.month().day().weekday(.wide).locale(Locale(identifier: "ko_KR"))))
                        .font(.system(size: 12, weight: .semibold))
                    Spacer()
                    Text("\(selected.count)개의 일정").font(.system(size: 10)).foregroundStyle(.secondary)
                }
                ScrollView {
                    LazyVStack(spacing: 0) {
                        if selected.isEmpty {
                            Text("이날은 잡힌 일정이 없어요.").font(.system(size: 12)).foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 18)
                        }
                        ForEach(selected) { task in row(task) }
                    }
                }.frame(maxHeight: .infinity)
            }
        }.padding(.horizontal, 24)
    }

    private func day(_ date: Date, count: Int, height: CGFloat) -> some View {
        let selected = calendar.isDate(date, inSameDayAs: selection)
        let today = calendar.isDateInToday(date)
        return Button { selection = date } label: {
            VStack(spacing: height < 25 ? 1 : 4) {
                Text("\(calendar.component(.day, from: date))")
                    .font(.system(size: height < 25 ? 11 : 13, weight: selected || today ? .semibold : .regular))
                    .foregroundStyle(selected || today || (height < 21 && count > 0) ? accent : .primary)
                if height >= 21 {
                    Circle().fill(count > 0 ? accent.opacity(selected ? 1 : 0.65) : .clear).frame(width: height < 25 ? 2 : 3, height: height < 25 ? 2 : 3)
                }
            }.frame(maxWidth: .infinity).frame(height: height)
                .background(selected ? accent.opacity(0.13) : .clear, in: RoundedRectangle(cornerRadius: 9))
                .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(today ? accent.opacity(0.45) : .clear))
                .contentShape(Rectangle())
        }.buttonStyle(.plain)
            .accessibilityLabel("\(date.formatted(date: .abbreviated, time: .omitted)), 일정 \(count)개")
            .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func moveMonth(_ offset: Int) {
        let start = calendar.dateInterval(of: .month, for: month)!.start
        month = calendar.date(byAdding: .month, value: offset, to: start)!
        selection = calendar.isDate(Date(), equalTo: month, toGranularity: .month) ? Date() : month
    }
}

private struct CalendarScrollBridge: NSViewRepresentable {
    let onMove: (Int) -> Void
    func makeNSView(context: Context) -> CalendarScrollView {
        let view = CalendarScrollView()
        view.onMove = onMove
        return view
    }
    func updateNSView(_ nsView: CalendarScrollView, context: Context) { nsView.onMove = onMove }
    static func dismantleNSView(_ nsView: CalendarScrollView, coordinator: ()) { nsView.stopMonitoring() }
}

private final class CalendarScrollView: NSView {
    var onMove: ((Int) -> Void)?
    private var monitor: Any?
    private var swipe = CalendarSwipe()

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        stopMonitoring()
        guard window != nil else { return }
        monitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { [weak self] event in
            // AppKit은 로컬 이벤트 모니터를 메인 스레드에서 호출한다.
            let handled = MainActor.assumeIsolated {
                guard let self, let window = self.window,
                      event.window === window || (event.window == nil && window.isKeyWindow) else { return false }
                let point = event.window == nil ? window.convertPoint(fromScreen: NSEvent.mouseLocation) : event.locationInWindow
                guard self.bounds.contains(self.convert(point, from: nil)) else { return false }
                let x = (event.scrollingDeltaX == 0 ? event.deltaX : event.scrollingDeltaX) * (event.hasPreciseScrollingDeltas ? 1 : 10)
                let y = (event.scrollingDeltaY == 0 ? event.deltaY : event.scrollingDeltaY) * (event.hasPreciseScrollingDeltas ? 1 : 10)
                let direction = self.swipe.consume(horizontal: x, vertical: y, time: event.timestamp,
                    newGesture: event.phase.contains(.began) || event.phase.contains(.mayBegin),
                    momentum: !event.momentumPhase.isEmpty, hasPhase: !event.phase.isEmpty)
                if let direction { self.onMove?(direction) }
                return abs(x) > abs(y) * 1.4 && x != 0
            }
            return handled ? nil : event
        }
    }

    func stopMonitoring() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
    }
}
