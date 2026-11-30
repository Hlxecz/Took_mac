import AppKit
import SwiftUI
import ServiceManagement
import TookCore

@MainActor
final class FirstClickHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    let store = TaskStore()
    private lazy var calendarSync = CalendarSync(store: store)
    private lazy var calendarNotifications = CalendarNotifications(store: store)
    private let aiPlanner = AIPlanner()
    let preferences = WidgetPreferences()
    let motion = MotionMonitor()
    private var mainWindow: NSWindow!
    private var settingsWindow: NSWindow?
    private var statusItem: NSStatusItem!

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        let others = NSRunningApplication.runningApplications(withBundleIdentifier: Bundle.main.bundleIdentifier ?? "local.tookmac.desktop")
            .filter { $0.processIdentifier != ProcessInfo.processInfo.processIdentifier }
        if !others.isEmpty { NSApp.terminate(nil); return }
        createMainMenu()
        createMainWindow()
        createStatusMenu()
        _ = calendarSync
        calendarNotifications.openPlans = { [weak self] in self?.showMainWindow() }
        calendarNotifications.requestAccess()
        preferences.windowChanged = { [weak self] in self?.applyPreferences() }
        motion.onDoubleKnock = { [weak self] in self?.togglePlanWindow() }
        applyPreferences()
        if CommandLine.arguments.contains("--verify-window-toggle") {
            showMainWindow()
            let original = mainWindow.windowNumber
            precondition(preferences.planWindowVisible)
            togglePlanWindow()
            precondition(!mainWindow.isVisible && !preferences.planWindowVisible)
            togglePlanWindow()
            precondition(mainWindow.isVisible && mainWindow.windowNumber == original && preferences.planWindowVisible)
            hideWindows()
            print("계획 창 열기 → 숨기기 → 같은 창 다시 열기 검증 통과")
            NSApp.terminate(nil)
        } else if CommandLine.arguments.contains("--show-plans") { showMainWindow() }
    }

    private func createMainMenu() {
        let bar = NSMenu()
        let app = NSMenu()
        app.addItem(item("Took Mac 설정…", action: #selector(openSettings), key: ","))
        app.addItem(.separator())
        app.addItem(item("Took Mac 종료", action: #selector(quit), key: "q"))
        let appRoot = NSMenuItem(); appRoot.submenu = app; bar.addItem(appRoot)
        let edit = NSMenu(title: "편집")
        for (title, selector, key) in [("오려두기", "cut:", "x"), ("복사", "copy:", "c"), ("붙여넣기", "paste:", "v"), ("전체 선택", "selectAll:", "a")] {
            edit.addItem(NSMenuItem(title: title, action: Selector(selector), keyEquivalent: key))
        }
        let editRoot = NSMenuItem(title: "편집", action: nil, keyEquivalent: "")
        editRoot.submenu = edit; bar.addItem(editRoot)
        let window = NSMenu(title: "윈도우")
        window.addItem(item("계획 열기", action: #selector(showMainWindow), key: "0"))
        window.addItem(item("백그라운드로 숨기기", action: #selector(hideWindows), key: "w"))
        let windowRoot = NSMenuItem(title: "윈도우", action: nil, keyEquivalent: "")
        windowRoot.submenu = window; bar.addItem(windowRoot)
        NSApp.mainMenu = bar
    }

    private func createMainWindow() {
        mainWindow = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 480, height: 650),
                              styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
        mainWindow.title = "Took Mac"
        mainWindow.titlebarAppearsTransparent = true
        mainWindow.isOpaque = false
        mainWindow.backgroundColor = .windowBackgroundColor
        mainWindow.isReleasedWhenClosed = false
        mainWindow.delegate = self
        mainWindow.level = .floating
        mainWindow.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        mainWindow.minSize = NSSize(width: 400, height: 520)
        mainWindow.contentView = FirstClickHostingView(rootView: WidgetView(store: store, preferences: preferences, calendarSync: calendarSync, aiPlanner: aiPlanner,
            showSettings: { [weak self] in self?.openSettings() })
            .onExitCommand { [weak self] in self?.hideWindows() })
        mainWindow.setFrameAutosaveName("TookMainWindow")
        if !mainWindow.setFrameUsingName("TookMainWindow") { mainWindow.center() }
    }

    private func createStatusMenu() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.image = NSImage(systemSymbolName: "checkmark.circle", accessibilityDescription: "Took Mac")
        statusItem.button?.toolTip = "Took Mac — 계획"
        let menu = NSMenu()
        menu.addItem(item("계획 열기", action: #selector(showMainWindow), key: "o"))
        menu.addItem(item("백그라운드로 숨기기", action: #selector(hideWindows)))
        menu.addItem(item("설정…", action: #selector(openSettings), key: ","))
        menu.addItem(.separator())
        menu.addItem(item("Took Mac 종료", action: #selector(quit), key: "q"))
        statusItem.menu = menu
    }

    private func item(_ title: String, action: Selector, key: String = "") -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        return item
    }

    private func applyPreferences() {
        let appearance: NSAppearance? = switch preferences.appearance {
        case "light": NSAppearance(named: .aqua)
        case "dark": NSAppearance(named: .darkAqua)
        default: nil
        }
        mainWindow.appearance = appearance
        settingsWindow?.appearance = appearance
        motion.configure(enabled: preferences.knockEnabled, threshold: preferences.knockThreshold)
    }

    @objc func showMainWindow() {
        store.refresh()
        calendarSync.refresh()
        mainWindow.makeKeyAndOrderFront(nil)
        preferences.planWindowVisible = true
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.orderOut(nil)
    }

    @objc private func togglePlanWindow() {
        if mainWindow.isVisible || settingsWindow?.isVisible == true {
            hideWindows()
            NSApp.deactivate()
        } else { showMainWindow() }
    }

    @objc private func hideWindows() {
        preferences.planWindowVisible = false
        mainWindow?.orderOut(nil)
        settingsWindow?.orderOut(nil)
    }

    @objc func openSettings() {
        if settingsWindow == nil {
            let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 430, height: 680),
                                  styleMask: [.titled, .closable], backing: .buffered, defer: false)
            window.title = "Took Mac 설정"
            window.isReleasedWhenClosed = false
            window.level = .floating
            window.contentView = FirstClickHostingView(rootView: SettingsView(preferences: preferences, store: store, motion: motion, calendarSync: calendarSync, calendarNotifications: calendarNotifications, aiPlanner: aiPlanner)
                .onExitCommand { [weak self] in self?.hideWindows() })
            window.center()
            settingsWindow = window
        }
        calendarSync.refresh()
        calendarNotifications.refresh()
        aiPlanner.refreshConnection()
        settingsWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        mainWindow.orderOut(nil)
        preferences.planWindowVisible = false
    }

    func windowWillClose(_ notification: Notification) {
        if notification.object as? NSWindow === mainWindow { preferences.planWindowVisible = false }
    }
    func windowDidMiniaturize(_ notification: Notification) {
        if notification.object as? NSWindow === mainWindow { preferences.planWindowVisible = false }
    }
    func windowDidDeminiaturize(_ notification: Notification) {
        if notification.object as? NSWindow === mainWindow { preferences.planWindowVisible = true }
    }

    func applicationDidResignActive(_ notification: Notification) {
        if !CommandLine.arguments.contains("--show-plans") && !calendarSync.requesting && !calendarNotifications.requesting { hideWindows() }
    }
    func applicationWillTerminate(_ notification: Notification) { motion.stop(); aiPlanner.reset(); aiPlanner.cancelConnection() }
    @objc private func quit() { NSApp.terminate(nil) }
    func application(_ application: NSApplication, open urls: [URL]) {
        guard urls.contains(where: { $0.scheme == "tookmac" }) else { return }
        showMainWindow()
    }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool { showMainWindow(); return true }
}

struct SettingsView: View {
    @ObservedObject var preferences: WidgetPreferences
    @ObservedObject var store: TaskStore
    @ObservedObject var motion: MotionMonitor
    @ObservedObject var calendarSync: CalendarSync
    @ObservedObject var calendarNotifications: CalendarNotifications
    @ObservedObject var aiPlanner: AIPlanner
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @State private var error: String?
    @State private var copiedInstallCommand = false
    @State private var accentHex = ""
    @AppStorage("settings.generalExpanded") private var generalExpanded = false
    @AppStorage("settings.knockExpanded") private var knockExpanded = false
    @AppStorage("settings.aiExpanded") private var aiExpanded = false
    @AppStorage("settings.calendarExpanded") private var calendarExpanded = false
    @AppStorage("settings.notificationsExpanded") private var notificationsExpanded = false
    @AppStorage("settings.widgetExpanded") private var widgetExpanded = false

    private var calendarSummary: String {
        if !calendarSync.authorized { return "캘린더 접근 허용 필요" }
        return calendarSync.selectedIDs.isEmpty ? "선택한 캘린더 없음" : "\(calendarSync.selectedIDs.count)개 캘린더 연결됨"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("설정").font(.system(size: 24, weight: .bold))
                    Text("필요한 항목만 펼쳐서 확인하세요.").font(.caption).foregroundStyle(.secondary)
                }.padding(.bottom, 12)
                section("일반", symbol: "slider.horizontal.3",
                        summary: launchAtLogin ? "로그인 시 자동 실행 켜짐" : "화면 모양 · 자동 실행", expanded: $generalExpanded) { generalOptions }
                section("몸체 두드리기", symbol: "hand.tap",
                        summary: preferences.knockEnabled ? "두 번 두드려 열고 숨기기 켜짐" : "꺼짐", expanded: $knockExpanded) { knockOptions }
                section("AI 연결", symbol: "sparkles",
                        summary: aiPlanner.loggingIn ? "브라우저에서 로그인 대기 중" : aiPlanner.connection.title,
                        expanded: $aiExpanded) { aiOptions }
                section("캘린더", symbol: "calendar", summary: calendarSummary, expanded: $calendarExpanded) { calendarOptions }
                section("알림", symbol: "bell",
                        summary: !calendarNotifications.enabled ? "꺼짐" : calendarNotifications.authorized ? "일정 이틀 전 알림 켜짐" : "알림 허용 필요",
                        expanded: $notificationsExpanded) { notificationOptions }
                section("위젯과 저장", symbol: "square.grid.2x2",
                        summary: "바탕화면 위젯 · 이 맥에 저장", expanded: $widgetExpanded) { widgetOptions }
            }.padding(22).frame(maxWidth: .infinity, alignment: .leading)
        }.frame(width: 430, height: 680)
            .tint(Color(red: store.accentColor.red, green: store.accentColor.green, blue: store.accentColor.blue))
            .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in aiPlanner.refreshConnection() }
            .alert("설정을 변경하지 못했어요", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
                Button("확인") { error = nil }
            } message: { Text(error ?? "") }
    }

    private func section<Content: View>(_ title: String, symbol: String, summary: String,
                                       expanded: Binding<Bool>, @ViewBuilder content: @escaping () -> Content) -> some View {
        DisclosureGroup(isExpanded: expanded, content: content) {
            HStack(spacing: 12) {
                Image(systemName: symbol).font(.system(size: 16)).foregroundStyle(.secondary).frame(width: 22)
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.system(size: 13, weight: .semibold))
                    Text(summary).font(.system(size: 11)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .disclosureGroupStyle(SettingsDisclosureStyle())
        .padding(14)
        .background(.primary.opacity(0.035), in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(.primary.opacity(0.06)))
    }

    private var generalOptions: some View {
        VStack(alignment: .leading, spacing: 12) {
            Picker("화면 모양", selection: $preferences.appearance) {
                Text("시스템 설정").tag("system")
                Text("밝게").tag("light")
                Text("어둡게").tag("dark")
            }
            ColorPicker("포인트 색상", selection: Binding<Color>(
                get: { Color(red: store.accentColor.red, green: store.accentColor.green, blue: store.accentColor.blue) },
                set: { value in
                    guard let color = NSColor(value).usingColorSpace(.sRGB) else { return }
                    let hex = String(format: "#%02X%02X%02X", Int((color.redComponent * 255).rounded()),
                                     Int((color.greenComponent * 255).rounded()), Int((color.blueComponent * 255).rounded()))
                    guard let accent = AccentColor(hex: hex) else { return }
                    do { try store.setAccentColor(accent) } catch { self.error = error.localizedDescription }
                }), supportsOpacity: false)
            HStack {
                TextField("#RRGGBB", text: $accentHex)
                    .textFieldStyle(.roundedBorder).font(.caption.monospaced()).frame(width: 105)
                    .accessibilityLabel("포인트 색상 코드")
                    .onChange(of: accentHex) { _, hex in
                        guard let color = AccentColor(hex: hex) else { return }
                        do { try store.setAccentColor(color) } catch { self.error = error.localizedDescription }
                    }
                    .onSubmit {
                        if AccentColor(hex: accentHex) == nil { error = "#2357CF처럼 여섯 자리 RGB 색상 코드를 입력해 주세요." }
                    }
                Spacer()
                Button("기본 코랄색") {
                    do { try store.setAccentColor(.coral) } catch { self.error = error.localizedDescription }
                }.disabled(store.accentColor == .coral)
            }
            Text("앱·달력·위젯의 포인트 색상에 적용돼요. 위젯 반영 시점은 macOS가 관리해요.")
                .font(.caption).foregroundStyle(.secondary)
            Toggle("배경에 떠다니는 점", isOn: $preferences.particlesEnabled)
            Text("포인트 색상의 작은 점들이 양옆 여백에서만 움직여요. macOS의 동작 줄이기가 켜져 있으면 멈춰요.")
                .font(.caption).foregroundStyle(.secondary)
            Toggle("로그인할 때 자동으로 실행", isOn: $launchAtLogin)
                .onChange(of: launchAtLogin) { _, value in
                    do {
                        if value { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
                        if SMAppService.mainApp.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
                    } catch {
                        self.error = error.localizedDescription
                        launchAtLogin = SMAppService.mainApp.status == .enabled
                    }
                }
        }.frame(maxWidth: .infinity, alignment: .leading)
            .onAppear { accentHex = store.accentColor.hex }
            .onChange(of: store.accentColor) { _, color in accentHex = color.hex }
    }

    private var knockOptions: some View {
        VStack(alignment: .leading, spacing: 12) {
            Toggle("몸체를 두 번 두드려 계획 열고 숨기기", isOn: $preferences.knockEnabled)
            if preferences.knockEnabled {
                Text(motion.status).font(.caption).foregroundStyle(.secondary)
                HStack {
                    Text("가볍게").font(.caption)
                    Slider(value: $preferences.knockThreshold, in: 0.015...0.20, step: 0.005).accessibilityLabel("두드리는 세기")
                    Text("세게").font(.caption)
                }
                Text("오른쪽 아래 몸체를 톡톡 두드리면 열리고, 다시 톡톡 두드리면 숨겨져요. 입력 직후에는 오작동을 막기 위해 잠시 무시해요.")
                    .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                HStack {
                    Text("두 번 두드림 \(motion.doubleKnockCount)회 인식").font(.caption).foregroundStyle(.secondary)
                    Spacer()
                    Button("다시 연결") { motion.stop(); motion.configure(enabled: true, threshold: preferences.knockThreshold) }
                }
                Text("몸체 전체의 진동을 읽으므로 다른 위치의 두드림도 인식할 수 있어요.")
                    .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }.frame(maxWidth: .infinity, alignment: .leading)
    }

    private var aiOptions: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 7) {
                Circle().fill(aiPlanner.connection == .connected ? Color.green : Color.secondary).frame(width: 7, height: 7)
                Text(aiPlanner.loggingIn ? "브라우저에서 로그인해 주세요" : aiPlanner.connection.title).font(.subheadline)
                if aiPlanner.connectionBusy { ProgressView().controlSize(.small) }
            }
            if aiPlanner.connection == .missing {
                Text("AI 일정 정리는 이 맥의 Codex CLI를 사용해요. 설치 후 아래에서 연결을 다시 확인해 주세요.")
                    .font(.caption).foregroundStyle(.secondary)
                HStack {
                    Link("설치 안내", destination: URL(string: "https://developers.openai.com/codex/cli")!)
                    Button(copiedInstallCommand ? "명령 복사됨" : "설치 명령 복사") {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString("brew install --cask codex", forType: .string)
                        copiedInstallCommand = true
                    }
                }
                Text("Homebrew가 설치된 터미널에서 실행: brew install --cask codex")
                    .font(.caption2).foregroundStyle(.secondary).textSelection(.enabled)
            }
            HStack {
                if aiPlanner.loggingIn {
                    Button("로그인 취소") { aiPlanner.cancelConnection(); aiPlanner.refreshConnection() }
                } else if aiPlanner.connection != .missing && aiPlanner.connection != .connected {
                    Button("ChatGPT로 로그인") { aiPlanner.login() }.disabled(aiPlanner.connectionBusy)
                }
                Button("연결 다시 확인") { aiPlanner.refreshConnection() }.disabled(aiPlanner.connectionBusy)
            }
            if let message = aiPlanner.connectionMessage { Text(message).font(.caption).foregroundStyle(.secondary) }
            Text("연결 표시는 이 맥의 CLI 로그인 상태예요. AI 사용 가능 여부와 한도는 계정에 따라 달라요. AI를 끄면 연결 없이 계획을 입력할 수 있어요.")
                .font(.caption).foregroundStyle(.secondary)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }

    private var calendarOptions: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("구글·iCloud 등 가져올 캘린더를 선택하세요. 일주일 일정을 가져오고 이틀 전부터 계획에 표시해요.")
                .font(.caption).foregroundStyle(.secondary)
            if calendarSync.authorized {
                ForEach(calendarSync.calendars) { calendar in
                    Toggle(isOn: Binding(get: { calendarSync.selectedIDs.contains(calendar.id) },
                                         set: { calendarSync.select(calendar.id, enabled: $0) })) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(calendar.title)
                            Text(calendar.account).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
                Button("지금 새로고침") { calendarSync.refreshFromServer() }
                if let date = calendarSync.lastSynced {
                    Text("최근 확인 \(date.formatted(date: .omitted, time: .shortened)) · 변경 감지 및 5분마다 갱신")
                        .font(.caption).foregroundStyle(.secondary)
                }
            } else {
                Button(calendarSync.requesting ? "권한 확인 중…" : "캘린더 연결") { calendarSync.connect() }
                    .disabled(calendarSync.requesting)
            }
            Text(calendarSync.status).font(.caption).foregroundStyle(.secondary)
            if !calendarSync.selectedIDs.isEmpty {
                Button("캘린더 선택 해제") { calendarSync.deselectAll() }
            }
            Text("완료 체크는 Took에만 반영돼요. 연동 일정을 삭제하면 원본 캘린더에서도 삭제됩니다.")
                .font(.caption).foregroundStyle(.secondary)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }

    private var notificationOptions: some View {
        VStack(alignment: .leading, spacing: 12) {
            Toggle("일정 이틀 전 알림", isOn: $calendarNotifications.enabled)
            if calendarNotifications.enabled {
                Text(calendarNotifications.status).font(.caption).foregroundStyle(.secondary)
                if !calendarNotifications.authorized {
                    Button("알림 허용") { calendarNotifications.requestAccess() }
                        .disabled(calendarNotifications.requesting)
                } else {
                    Button("알림 테스트") { calendarNotifications.sendTest() }
                }
            }
        }.frame(maxWidth: .infinity, alignment: .leading)
    }

    private var widgetOptions: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("바탕화면 우클릭 → 위젯 편집 → Took Mac에서 계획 위젯을 추가할 수 있어요.")
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            Text("계획은 이 맥에 저장되며 원본 Took 앱과는 연결되지 않아요.")
                .font(.caption).foregroundStyle(.secondary)
            Button("저장 폴더 열기") { store.openDataFolder() }
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct SettingsDisclosureStyle: DisclosureGroupStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func makeBody(configuration: Configuration) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.18)) { configuration.isExpanded.toggle() }
            } label: {
                HStack(spacing: 10) {
                    configuration.label
                    Spacer(minLength: 8)
                    Image(systemName: "chevron.right").font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.secondary).rotationEffect(.degrees(configuration.isExpanded ? 90 : 0))
                }.frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
            }.buttonStyle(.plain).accessibilityValue(configuration.isExpanded ? "펼쳐짐" : "접힘")
            if configuration.isExpanded {
                Divider().padding(.vertical, 12)
                configuration.content
            }
        }
    }
}
