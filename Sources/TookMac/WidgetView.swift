import SwiftUI
import TookCore

struct WidgetView: View {
    @ObservedObject var store: TaskStore
    @ObservedObject var preferences: WidgetPreferences
    @ObservedObject var calendarSync: CalendarSync
    @ObservedObject var aiPlanner: AIPlanner
    private var accent: Color { Color(red: store.accentColor.red, green: store.accentColor.green, blue: store.accentColor.blue) }
    let showSettings: () -> Void
    @State private var tab: TaskTab = .plans
    @State private var title = ""
    @State private var scheduledDate = Date()
    @State private var repeatRule: RepeatRule = .none
    @State private var showOptions = false
    @State private var editingTask: TaskItem?
    @State private var confirmClearHistory = false
    @State private var aiEnabled = false
    @State private var aiCalendarID = ""
    @State private var aiMessage: String?
    @State private var calendarMonth = Date()
    @State private var calendarSelection = Date()
    @State private var calendarDeletion: TaskItem?
    @State private var calendarRestoration: ActivityRecord?
    @FocusState private var inputFocused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme
    private enum TaskTab: String, CaseIterable { case plans = "계획", upcoming = "예정", history = "기록" }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { context in
            content(now: context.date)
        }
        .background {
            ZStack {
                // 배경 화면과 창 포커스에 상관없이 같은 색을 사용한다.
                colorScheme == .dark ? Color(white: 0.075) : Color(white: 0.97)
                LinearGradient(colors: [accent.opacity(0.04), .clear], startPoint: .top, endPoint: .center)
                if preferences.particlesEnabled {
                    FloatingDotsBackground(color: accent, paused: !preferences.planWindowVisible)
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(LinearGradient(colors: [.white.opacity(0.36), .white.opacity(0.10)], startPoint: .topLeading, endPoint: .bottomTrailing)))
        .tint(accent)
        .onChange(of: title) { _, _ in aiPlanner.reset(); if !title.isEmpty { aiMessage = nil } }
        .onChange(of: aiEnabled) { _, _ in aiPlanner.reset(); aiMessage = nil }
        .confirmationDialog("모든 기록을 비울까요?", isPresented: $confirmClearHistory, titleVisibility: .visible) {
            Button("기록 비우기", role: .destructive) {
                _ = store.change("기록을 비웠어요", allowsUndo: false) { $0.clearHistory() }
            }
            Button("취소", role: .cancel) {}
        } message: {
            Text("완료 기록과 휴지통에 있는 계획을 모두 영구 삭제합니다. 진행 중인 계획과 예정된 계획은 유지되며, 지운 기록은 복원할 수 없어요.")
        }
        .sheet(item: $editingTask) { task in
            EditTaskView(task: task, store: store)
        }
        .confirmationDialog("원본 캘린더에서도 삭제할까요?", isPresented: Binding(get: { calendarDeletion != nil },
            set: { if !$0 { calendarDeletion = nil } }), titleVisibility: .visible, presenting: calendarDeletion) { task in
            Button("캘린더에서도 삭제", role: .destructive) { deleteLinkedTask(task) }
            Button("취소", role: .cancel) {}
        } message: { task in
            Text("‘\(task.title)’를 원본 캘린더에서도 삭제합니다. 반복 일정은 선택한 회차만 삭제합니다.")
        }
        .confirmationDialog("캘린더에 다시 추가할까요?", isPresented: Binding(get: { calendarRestoration != nil },
            set: { if !$0 { calendarRestoration = nil } }), titleVisibility: .visible, presenting: calendarRestoration) { record in
            Button("캘린더와 Took에 복원") { restoreLinkedRecord(record) }
            Button("취소", role: .cancel) {}
        } message: { _ in
            Text("같은 제목과 날짜·시간으로 새 일정을 만듭니다. 참석자 초대와 반복 설정은 복원되지 않습니다.")
        }
        .alert("확인이 필요해요", isPresented: Binding(get: { store.error != nil }, set: { if !$0 { store.error = nil } })) {
            Button("확인") { store.error = nil }
        } message: { Text(store.error ?? "") }
    }

    private func content(now: Date) -> some View {
        let pending = store.document.manualPlans(on: now)
        let notices = store.document.scheduleNotices(on: now)
        let trashed = store.document.history.filter { $0.kind == .deleted }.count
        let historyCount = store.document.history.count
        return VStack(spacing: 0) {
            Spacer().frame(height: 24)
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 14) {
                    Text(tab.rawValue)
                        .font(.system(size: 30, weight: .bold)).tracking(-0.8)
                    Text(tab == .history ? "기록" : tab == .upcoming ? "날짜별로 일정을 확인해요" : "\(pending.count)개의 계획")
                        .font(.system(size: 12, weight: .semibold)).foregroundStyle(.secondary)
                }
                Spacer(minLength: 4)
                Button(action: showSettings) {
                    Image(systemName: "ellipsis").font(.system(size: 14, weight: .semibold))
                        .frame(width: 36, height: 36).contentShape(Rectangle())
                }
                    .buttonStyle(.plain).foregroundStyle(.secondary).help("설정").accessibilityLabel("설정")
            }.padding(.horizontal, 24).padding(.top, 4).padding(.bottom, 18)

            HStack(spacing: 4) {
                ForEach(TaskTab.allCases, id: \.self) { item in
                    Button { tab = item } label: {
                        Text(item.rawValue).font(.system(size: 12, weight: tab == item ? .semibold : .medium))
                            .frame(maxWidth: .infinity).padding(.vertical, 9)
                            .contentShape(Rectangle())
                            .background(tab == item ? accent.opacity(0.10) : .clear, in: RoundedRectangle(cornerRadius: 8))
                            .foregroundStyle(tab == item ? accent : .secondary)
                    }.buttonStyle(.plain).accessibilityAddTraits(tab == item ? .isSelected : [])
                }
            }.padding(.horizontal, 20).padding(.bottom, 12)

            if !calendarSync.authorized && !calendarSync.selectedIDs.isEmpty {
                HStack {
                    Label("캘린더 접근 권한을 다시 허용해 주세요", systemImage: "calendar.badge.exclamationmark")
                        .font(.system(size: 11)).foregroundStyle(.secondary)
                    Spacer(minLength: 4)
                    Button("다시 연결") { calendarSync.connect() }.font(.system(size: 11))
                        .disabled(calendarSync.requesting)
                }.padding(.horizontal, 24).padding(.bottom, 10)
            }
            if store.loadFailed {
                VStack(spacing: 12) {
                    Image(systemName: "externaldrive.badge.exclamationmark").font(.largeTitle).foregroundStyle(.secondary)
                    Text("저장 파일을 확인해 주세요").font(.headline)
                    Text("기존 파일을 보호하기 위해 편집을 멈췄어요.").font(.caption).foregroundStyle(.secondary)
                    Button("다시 불러오기") { store.reload() }
                    Button("저장 폴더 열기") { store.openDataFolder() }
                }.frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if tab == .upcoming {
                UpcomingCalendarView(tasks: store.document.tasks, month: $calendarMonth, selection: $calendarSelection, accent: accent) { task in
                    taskRow(task, now: now)
                }
                .onAppear { calendarSync.showMonth(calendarMonth) }
                .onChange(of: calendarMonth) { _, month in calendarSync.showMonth(month) }
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        if tab == .history {
                            HStack {
                                Text(historyCount == 0 ? "기록이 비어 있어요" : "완료 \(historyCount - trashed)개 · 휴지통 \(trashed)개")
                                    .font(.system(size: 11)).foregroundStyle(.secondary)
                                Spacer()
                                Button("기록 비우기", role: .destructive) { confirmClearHistory = true }
                                    .font(.system(size: 11)).buttonStyle(.plain)
                                    .disabled(historyCount == 0)
                            }.padding(.vertical, 10)
                            if store.document.history.isEmpty {
                                emptyState(symbol: "clock.arrow.circlepath", title: "아직 기록이 없어요", detail: "완료하거나 지운 계획을 여기서 복원해요.")
                            }
                            ForEach(store.document.history) { record in historyRow(record) }
                        } else {
                            let items = pending
                            if items.isEmpty && !notices.isEmpty {
                                Text("직접 적은 계획이 없어요").font(.system(size: 12)).foregroundStyle(.secondary)
                                    .frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 18)
                            } else if items.isEmpty {
                                emptyState(symbol: "checkmark", title: "남은 계획이 없어요",
                                           detail: "새 계획을 적어 보세요. 직접 적은 계획은 완료할 때까지 남아 있어요.")
                            }
                            ForEach(items) { task in
                                taskRow(task, now: now)
                                        .draggable(task.id.uuidString)
                                        .dropDestination(for: String.self) { ids, _ in
                                            guard let text = ids.first, let source = UUID(uuidString: text),
                                                  source != task.id, pending.contains(where: { $0.id == source }) else { return false }
                                            return store.change("계획 순서를 바꿨어요") { $0.move(id: source, to: task.id) }
                                        }
                                        .accessibilityAction(named: "위로 이동") { move(task, in: items, direction: -1) }
                                        .accessibilityAction(named: "아래로 이동") { move(task, in: items, direction: 1) }
                            }
                            ForEach(notices) { notice in
                                VStack(alignment: .leading, spacing: 8) {
                                    Label(notice.title, systemImage: "calendar")
                                        .font(.system(size: 11, weight: .semibold)).foregroundStyle(.secondary)
                                    ForEach(notice.items.prefix(3)) { task in
                                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                                            if let plan = task.calendarPlan {
                                                Text(plan.isAllDay ? "종일" : plan.start.formatted(date: .omitted, time: .shortened))
                                                    .font(.system(size: 10)).foregroundStyle(.secondary)
                                            }
                                            Text(task.title).font(.system(size: 11)).lineLimit(2)
                                        }
                                    }
                                    Button(notice.items.count > 3 ? "외 \(notice.items.count - 3)개 · 예정에서 보기" : "예정에서 보기") {
                                        calendarSelection = notice.items.first?.scheduledDate ?? notice.date
                                        calendarMonth = calendarSelection; tab = .upcoming
                                    }
                                    .font(.system(size: 10)).buttonStyle(.plain).foregroundStyle(accent)
                                    .accessibilityLabel("\(notice.shortTitle) 일정 예정에서 보기")
                                }.frame(maxWidth: .infinity, alignment: .leading).padding(12)
                                    .background(.primary.opacity(0.025), in: RoundedRectangle(cornerRadius: 12))
                                    .padding(.top, 16)
                            }
                        }
                    }.padding(.horizontal, 24).padding(.bottom, 12)
                }.frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            VStack(spacing: 10) {
                if aiEnabled { aiInputDetails }
                if let notice = store.notice {
                    HStack(spacing: 6) {
                        Text(notice).font(.system(size: 11)).foregroundStyle(.secondary).lineLimit(1)
                        Spacer(minLength: 0)
                        if store.undoDocument != nil {
                            Button("되돌리기") { animate { store.undo() } }.font(.system(size: 11, weight: .semibold)).buttonStyle(.plain).foregroundStyle(accent)
                        }
                        Button { store.dismissNotice() } label: { Image(systemName: "xmark").font(.system(size: 9)).frame(width: 20, height: 20) }.buttonStyle(.plain).accessibilityLabel("알림 닫기")
                    }
                }
                if showOptions {
                    HStack {
                        DatePicker("날짜", selection: $scheduledDate, displayedComponents: .date).labelsHidden().datePickerStyle(.field).accessibilityLabel("계획 날짜")
                        Spacer()
                        if !aiEnabled { Picker("반복", selection: $repeatRule) {
                            ForEach(RepeatRule.allCases, id: \.self) { Text($0.title).tag($0) }
                        }.labelsHidden().frame(width: 115) }
                    }.font(.system(size: 11))
                }
                HStack(spacing: 7) {
                    TextField("새로운 계획", text: $title)
                        .textFieldStyle(.plain).font(.system(size: 13)).focused($inputFocused)
                        .onSubmit(submitInput).accessibilityLabel("새 계획")
                    Button { aiEnabled.toggle() } label: {
                        Text("AI").font(.system(size: 11, weight: .bold))
                            .frame(width: 32, height: 28)
                            .background(aiEnabled ? accent : .clear, in: RoundedRectangle(cornerRadius: 7))
                            .foregroundStyle(aiEnabled ? .white : .secondary)
                    }.buttonStyle(.plain).accessibilityLabel("AI 일정 정리").accessibilityValue(aiEnabled ? "켬" : "끔")
                        .help(aiEnabled ? "AI 모드 끄기" : "AI 모드 켜기")
                    Button { showOptions.toggle() } label: {
                        Image(systemName: showOptions || repeatRule != .none ? "calendar.badge.clock" : "calendar").frame(width: 25, height: 28)
                    }.buttonStyle(.plain).foregroundStyle(showOptions ? accent : .secondary).help("날짜와 반복 설정").accessibilityLabel("날짜와 반복 설정")
                    Button(action: submitInput) {
                        Image(systemName: "plus").font(.system(size: 12, weight: .bold)).foregroundStyle(.white)
                            .frame(width: 28, height: 28).background(accent, in: RoundedRectangle(cornerRadius: 8))
                    }.buttonStyle(.plain).disabled(aiPlanner.busy || title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        .accessibilityLabel(aiEnabled ? "AI로 일정 정리" : "계획 추가")
                }.padding(.horizontal, 12).padding(.vertical, 8)
                    .background(.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(inputFocused ? accent.opacity(0.5) : .clear))
                    .disabled(store.loadFailed)
            }.padding(.horizontal, 20).padding(.top, 10).padding(.bottom, 16)
        }
        .frame(minWidth: 330, minHeight: 400)
    }

    private var aiInputDetails: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("날짜·시간을 AI가 정리해요", systemImage: "sparkles")
                    .font(.system(size: 11, weight: .medium)).foregroundStyle(accent)
                Spacer()
                if aiPlanner.busy {
                    ProgressView().controlSize(.small)
                    Button("중단") { aiPlanner.reset() }.font(.system(size: 11)).buttonStyle(.plain)
                }
            }
            if !calendarSync.authorized {
                Button("캘린더 연결") { calendarSync.connect() }.font(.system(size: 11))
            } else if calendarSync.writableCalendars.isEmpty {
                Text("일정을 추가할 수 있는 캘린더가 없어요.").font(.system(size: 11)).foregroundStyle(.secondary)
            } else {
                Picker("저장할 캘린더", selection: Binding(get: {
                    calendarSync.writableCalendars.contains { $0.id == aiCalendarID } ? aiCalendarID : calendarSync.defaultWriteCalendarID
                }, set: { aiCalendarID = $0 })) {
                    ForEach(calendarSync.writableCalendars) { calendar in
                        Text("\(calendar.title) (\(calendar.account))").tag(calendar.id)
                    }
                }.font(.system(size: 11))
            }
            if let result = aiPlanner.result {
                if !result.question.isEmpty {
                    Text(result.question).font(.system(size: 12)).foregroundStyle(.secondary)
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 7) {
                            ForEach(result.events) { event in
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(event.title).font(.system(size: 12, weight: .medium))
                                    if let dates = try? event.dates() {
                                        Text(periodText(start: dates.start, end: dates.end, allDay: event.allDay))
                                            .font(.system(size: 10)).foregroundStyle(.secondary)
                                    }
                                }
                            }
                        }.frame(maxWidth: .infinity, alignment: .leading)
                    }.frame(height: min(CGFloat(result.events.count) * 42, 100))
                    Button("캘린더에 \(result.events.count)개 추가") { saveAIEvents(result.events) }
                        .font(.system(size: 11, weight: .semibold)).disabled(!calendarSync.authorized || calendarSync.writableCalendars.isEmpty)
                }
            }
            if let error = aiPlanner.error { Text(error).font(.system(size: 11)).foregroundStyle(.red) }
            if let message = aiMessage { Text(message).font(.system(size: 11)).foregroundStyle(.secondary) }
        }.frame(maxWidth: .infinity, alignment: .leading)
    }

    private func submitInput() {
        if aiEnabled {
            aiMessage = nil
            aiPlanner.analyze(title, reference: Date(), defaultDate: inputDate)
        } else { addTask() }
    }

    private func saveAIEvents(_ drafts: [AIEventDraft]) {
        let target = calendarSync.writableCalendars.contains { $0.id == aiCalendarID } ? aiCalendarID : calendarSync.defaultWriteCalendarID
        do {
            let result = try calendarSync.createEvents(drafts, calendarID: target)
            if let first = drafts.compactMap({ try? $0.dates().start }).min() {
                calendarSelection = first; calendarMonth = first
                let twoDaysLater = Calendar.current.date(byAdding: .day, value: 2, to: Calendar.current.startOfDay(for: Date()))!
                tab = Calendar.current.startOfDay(for: first) > twoDaysLater ? .upcoming : .plans
            }
            title = ""
            aiPlanner.reset()
            aiMessage = result.savedToTook ? "캘린더와 Took에 \(result.count)개 추가했어요." : "캘린더에 추가했지만 Took 저장은 실패했어요. 다시 추가하지 말고 저장 파일을 확인해 주세요."
        } catch { aiMessage = error.localizedDescription }
    }

    private func taskRow(_ task: TaskItem, now: Date) -> some View {
        HStack(alignment: .top, spacing: 11) {
            if task.calendarPlan == nil {
                Button {
                    animate { _ = store.change("계획을 완료했어요") { $0.complete(id: task.id) } }
                } label: {
                    Image(systemName: "circle").font(.system(size: 22, weight: .light)).foregroundStyle(.secondary.opacity(0.6)).frame(width: 24, height: 25)
                }.buttonStyle(.plain).accessibilityLabel("\(task.title) 완료")
                    .disabled(!task.isReady(on: now))
            } else {
                Image(systemName: "calendar").font(.system(size: 18)).foregroundStyle(.secondary)
                    .frame(width: 24, height: 25).accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 5) {
                Text(task.title).font(.system(size: 14, weight: .medium)).fixedSize(horizontal: false, vertical: true)
                if let plan = task.calendarPlan {
                    let multipleDays = plan.end > plan.start && !Calendar.current.isDate(plan.start, inSameDayAs: plan.end.addingTimeInterval(-1))
                    Label("\(plan.calendarTitle) · \(multipleDays ? periodText(start: plan.start, end: plan.end, allDay: plan.isAllDay) : plan.isAllDay ? "종일" : plan.start.formatted(date: .omitted, time: .shortened))", systemImage: "calendar")
                        .font(.system(size: 10)).foregroundStyle(.secondary)
                }
                if task.repeatRule != .none || (tab != .upcoming && task.calendarPlan != nil) {
                    HStack(spacing: 5) {
                        if task.repeatRule != .none {
                            Image(systemName: "repeat"); Text(task.repeatRule.title)
                        }
                        if tab != .upcoming && task.calendarPlan != nil { Text(task.scheduledDate, format: .dateTime.month().day().locale(Locale(identifier: "ko_KR"))) }
                    }.font(.system(size: 10)).foregroundStyle(.secondary)
                }
            }.frame(maxWidth: .infinity, alignment: .leading).padding(.top, 3)
            if tab == .plans {
                Image(systemName: "line.3.horizontal").font(.system(size: 10)).foregroundStyle(.tertiary)
                    .padding(.top, 8).help("계획을 끌어서 순서를 바꿀 수 있어요")
            }
            Menu {
                Button(task.calendarPlan == nil ? "수정" : "캘린더에서 수정", systemImage: "pencil") { editingTask = task }
                    .disabled(task.calendarPlan != nil)
                Button("내일로 미루기", systemImage: "calendar") {
                    _ = store.change("내일 계획으로 옮겼어요") {
                        try $0.edit(id: task.id, title: task.title, scheduledDate: Calendar.current.date(byAdding: .day, value: 1, to: Date())!, repeatRule: task.repeatRule)
                    }
                }.disabled(task.calendarPlan != nil)
                Button(task.calendarPlan == nil ? "휴지통으로" : "캘린더에서도 삭제", systemImage: "trash", role: .destructive) {
                    if task.calendarPlan != nil { calendarDeletion = task }
                    else { animate { _ = store.change("휴지통으로 옮겼어요") { $0.delete(id: task.id) } } }
                }
            } label: { Image(systemName: "ellipsis").frame(width: 18, height: 25) }
                .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize().foregroundStyle(.secondary).accessibilityLabel("\(task.title) 메뉴")
        }.padding(.vertical, 12).padding(.horizontal, 12)
            .background(.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(.white.opacity(0.08)))
            .padding(.bottom, 8)
    }

    private func periodText(start: Date, end: Date, allDay: Bool) -> String {
        let lastDay = allDay ? Calendar.current.date(byAdding: .day, value: -1, to: end)! : end
        let first = start.formatted(date: .abbreviated, time: allDay ? .omitted : .shortened)
        let last = Calendar.current.isDate(start, inSameDayAs: lastDay)
            ? (allDay ? "" : " ~ " + end.formatted(date: .omitted, time: .shortened))
            : " ~ " + lastDay.formatted(date: .abbreviated, time: allDay ? .omitted : .shortened)
        return first + last + (allDay ? " · 종일" : "")
    }

    private func historyRow(_ record: ActivityRecord) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: record.kind == .completed ? "checkmark.circle.fill" : "trash")
                .foregroundStyle(record.kind == .completed ? accent.opacity(0.6) : .secondary).frame(width: 24, height: 23)
            VStack(alignment: .leading, spacing: 4) {
                Text(record.task.title).font(.system(size: 13)).strikethrough(record.kind == .completed).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                Text("\(record.date.formatted(.dateTime.month().day().hour().minute().locale(Locale(identifier: "ko_KR")))) · \(record.kind == .completed ? "완료" : "휴지통")")
                    .font(.system(size: 10)).foregroundStyle(.tertiary)
            }.frame(maxWidth: .infinity, alignment: .leading)
            Button(record.calendarDeleted == true ? "캘린더에 복원" : "복원") {
                if record.calendarDeleted == true { calendarRestoration = record }
                else { restoreLinkedRecord(record) }
            }
                .font(.system(size: 11)).buttonStyle(.plain).foregroundStyle(accent).padding(.top, 4)
                .accessibilityLabel("\(record.task.title) 복원")
        }.padding(.vertical, 12)
    }

    private func deleteLinkedTask(_ task: TaskItem) {
        do { _ = try calendarSync.deleteLinkedTask(id: task.id) }
        catch { store.error = error.localizedDescription }
    }

    private func restoreLinkedRecord(_ record: ActivityRecord) {
        do { _ = try calendarSync.restoreLinkedRecord(id: record.id) }
        catch { store.error = error.localizedDescription }
    }

    private func emptyState(symbol: String, title: String, detail: String) -> some View {
        VStack(spacing: 10) {
            Image(systemName: symbol).font(.system(size: 25, weight: .light)).foregroundStyle(accent.opacity(0.7))
                .frame(width: 58, height: 58).background(accent.opacity(0.055), in: Circle())
            Text(title).font(.system(size: 14, weight: .semibold))
            Text(detail).font(.system(size: 11)).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }.frame(maxWidth: .infinity).padding(.vertical, 38)
    }

    private func addTask() {
        let date = inputDate
        if store.change("계획을 추가했어요", { try $0.add(title: title, scheduledDate: date, repeatRule: repeatRule) }) {
            calendarSelection = date
            calendarMonth = calendarSelection
            tab = Calendar.current.startOfDay(for: date) > Calendar.current.startOfDay(for: Date()) ? .upcoming : .plans
            title = ""; scheduledDate = Date(); repeatRule = .none; showOptions = false
            inputFocused = true
        }
    }

    private var inputDate: Date {
        showOptions ? scheduledDate : tab == .upcoming ? calendarSelection : Date()
    }

    private func move(_ task: TaskItem, in items: [TaskItem], direction: Int) {
        guard let index = items.firstIndex(where: { $0.id == task.id }), items.indices.contains(index + direction) else { return }
        _ = store.change("계획 순서를 바꿨어요") { $0.move(id: task.id, to: items[index + direction].id) }
    }

    private func animate(_ action: () -> Void) {
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.18), action)
    }
}

private struct FloatingDotsBackground: View {
    let color: Color
    let paused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24, paused: paused || reduceMotion)) { timeline in
            Canvas { context, size in
                let time = reduceMotion ? 0 : timeline.date.timeIntervalSinceReferenceDate
                for index in 0..<12 {
                    let dot = EdgeParticle(index: index, time: time, width: size.width, height: size.height)
                    let rect = CGRect(x: dot.x - dot.radius, y: dot.y - dot.radius, width: dot.radius * 2, height: dot.radius * 2)
                    context.fill(Path(ellipseIn: rect), with: .color(color.opacity(dot.opacity)))
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

struct EditTaskView: View {
    let task: TaskItem
    @ObservedObject var store: TaskStore
    @Environment(\.dismiss) private var dismiss
    @State private var title: String
    @State private var date: Date
    @State private var rule: RepeatRule
    init(task: TaskItem, store: TaskStore) {
        self.task = task; self.store = store
        _title = State(initialValue: task.title)
        _date = State(initialValue: task.scheduledDate)
        _rule = State(initialValue: task.repeatRule)
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("계획 수정").font(.title3.bold())
            TextField("계획", text: $title).textFieldStyle(.roundedBorder)
            DatePicker("날짜", selection: $date, displayedComponents: .date)
            Picker("반복", selection: $rule) { ForEach(RepeatRule.allCases, id: \.self) { Text($0.title).tag($0) } }
            HStack {
                Spacer()
                Button("취소") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("저장") {
                    if store.change("계획을 수정했어요", { try $0.edit(id: task.id, title: title, scheduledDate: date, repeatRule: rule) }) { dismiss() }
                }.keyboardShortcut(.defaultAction).disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }.padding(24).frame(width: 320)
    }
}
