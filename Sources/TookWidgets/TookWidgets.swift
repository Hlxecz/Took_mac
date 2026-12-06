import SwiftUI
import WidgetKit
import TookCore

struct TookEntry: TimelineEntry {
    let date: Date
    let tasks: [TaskItem]
    var scheduleNotices: [ScheduleNotice] = []
    var error: String? = nil
    var accentColor: AccentColor = .coral
}

struct TookProvider: TimelineProvider {
    func placeholder(in context: Context) -> TookEntry {
        TookEntry(date: .now, tasks: [TaskItem(title: "새 계획을 적어 보세요")])
    }

    func getSnapshot(in context: Context, completion: @escaping (TookEntry) -> Void) {
        completion(context.isPreview ? placeholder(in: context) : read())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TookEntry>) -> Void) {
        let now = Date()
        do {
            let doc = try SharedTaskStorage.repository().load()
            let entries = doc.planTimelineDates(from: now).map { entry(for: $0, document: doc) }
            completion(Timeline(entries: entries, policy: .after(now.addingTimeInterval(15 * 60))))
        } catch {
            completion(Timeline(entries: [TookEntry(date: now, tasks: [], error: "앱에서 공유 저장소를 확인해 주세요")],
                                policy: .after(now.addingTimeInterval(60))))
        }
    }

    private func entry(for date: Date, document: TaskDocument) -> TookEntry {
        let colorURL = try? SharedTaskStorage.repository().fileURL.deletingLastPathComponent().appendingPathComponent("accent.json")
        let color = colorURL.map { AccentColor.load(from: $0) } ?? .coral
        return TookEntry(date: date, tasks: document.manualPlans(on: date), scheduleNotices: document.scheduleNotices(on: date), accentColor: color)
    }

    private func read() -> TookEntry {
        do { return entry(for: .now, document: try SharedTaskStorage.repository().load()) }
        catch { return TookEntry(date: .now, tasks: [], error: "앱에서 공유 저장소를 확인해 주세요") }
    }
}

struct TookWidgetView: View {
    let entry: TookEntry
    @Environment(\.widgetFamily) private var family
    private var accent: Color { Color(red: entry.accentColor.red, green: entry.accentColor.green, blue: entry.accentColor.blue) }
    private var limit: Int { entry.scheduleNotices.isEmpty ? (family == .systemLarge ? 8 : 3) : (family == .systemLarge ? 6 : 2) }
    private var noticeLimit: Int { family == .systemSmall ? 1 : family == .systemMedium ? 2 : 3 }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text("계획")
                    .font(.system(size: family == .systemSmall ? 13 : 16, weight: .bold))
                Spacer(minLength: 3)
                Link(destination: URL(string: "tookmac://add")!) {
                    Image(systemName: "plus").font(.system(size: 12, weight: .semibold)).foregroundStyle(accent)
                }.accessibilityLabel("앱에서 계획 추가")
            }
            if let error = entry.error {
                Text(error).font(.caption).foregroundStyle(.secondary)
            } else if entry.tasks.isEmpty {
                Spacer(minLength: 0)
                HStack(spacing: 7) {
                    if entry.scheduleNotices.isEmpty { Image(systemName: "checkmark").foregroundStyle(accent) }
                    Text(entry.scheduleNotices.isEmpty ? "남은 계획이 없어요" : "직접 적은 계획이 없어요")
                        .font(.system(size: 12)).foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            } else {
                ForEach(Array(entry.tasks.prefix(limit))) { task in
                    Button(intent: CompleteTaskIntent(taskID: task.id.uuidString)) {
                        HStack(spacing: 8) {
                            Image(systemName: "circle").font(.system(size: 19, weight: .light)).foregroundStyle(.secondary)
                            Text(task.title).font(.system(size: family == .systemSmall ? 12 : 14, weight: .medium))
                                .lineLimit(1).frame(maxWidth: .infinity, alignment: .leading)
                        }.contentShape(Rectangle())
                    }.buttonStyle(.plain).accessibilityLabel("\(task.title) 완료")
                }
                Spacer(minLength: 0)
            }
            if entry.tasks.count > limit {
                Link("외 \(entry.tasks.count - limit)개 · 앱에서 보기", destination: URL(string: "tookmac://list")!)
                    .font(.system(size: 10)).foregroundStyle(.secondary)
            }
            ForEach(entry.scheduleNotices.prefix(noticeLimit)) { notice in
                if let first = notice.items.first {
                    Text("\(notice.shortTitle): \(first.title)\(notice.items.count > 1 ? " 외 \(notice.items.count - 1)개" : "")")
                        .font(.system(size: 10)).foregroundStyle(.secondary).lineLimit(1)
                }
            }
            if entry.scheduleNotices.count > noticeLimit {
                let remaining = entry.scheduleNotices.dropFirst(noticeLimit).reduce(0) { $0 + $1.items.count }
                Link("외 \(remaining)개 일정 · 앱에서 보기", destination: URL(string: "tookmac://list")!)
                    .font(.system(size: 10)).foregroundStyle(.secondary)
            }
        }
        .containerBackground(for: .widget) { Color.clear }
        .widgetURL(URL(string: "tookmac://list"))
    }
}

@main
struct TookWidgets: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: SharedTaskStorage.widgetKind, provider: TookProvider()) { entry in
            TookWidgetView(entry: entry)
        }
        .configurationDisplayName("Took Mac")
        .description("직접 적은 계획은 체크하고, 다가오는 캘린더 일정은 하단에서 확인하세요.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
        .containerBackgroundRemovable(true)
    }
}
