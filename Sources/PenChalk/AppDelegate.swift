import AppKit
import Carbon.HIToolbox

final class AppDelegate: NSObject, NSApplicationDelegate {
    /// 다른 도구(Raycast 등)에서 그리기 모드를 켜고 끌 때 보내는 알림 이름.
    static let toggleNotification = Notification.Name("club.vibebuild.penchalk.toggle")
    /// 문의 메일 주소(2026-12-11 시몬이 정함).
    static let feedbackAddress = "info@projact.kr"

    private let state = AppSettings.shared
    private let history = History()
    private let updater = AppUpdater()
    private lazy var welcome = WelcomeWindowController { [weak self] in self?.turnDrawingModeOn() }
    private var overlays: [CGDirectDisplayID: OverlayWindow] = [:]
    private var hotKey: HotKey?
    private var hotKeyFailureMenuItem: NSMenuItem?
    private var keystrokeMonitor: KeystrokeMonitor?
    private let keystrokeWindow = KeystrokeWindow()
    private var keystrokeMenuItem: NSMenuItem?
    private var keystrokeAccessMenuItem: NSMenuItem?
    private var keystrokeAccessTimer: Timer?
    private var usageStatsMenuItem: NSMenuItem?
    private var statusItem: NSStatusItem?
    private var toggleMenuItem: NSMenuItem?
    private var keyMonitor: Any?
    private var previousApplication: NSRunningApplication?
    private(set) var isDrawingModeOn = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        makeStatusItem()

        // Option + Tab. Carbon 단축키는 keyCode 기준이라 입력 소스와 무관하다.
        let hotKey = HotKey(keyCode: kVK_Tab, carbonModifiers: optionKey) { [weak self] in self?.toggleDrawingMode() }
        self.hotKey = hotKey
        NSLog("PenChalk: Option+Tab hot key registration status = %d", hotKey.status)
        keystrokeMonitor = KeystrokeMonitor { [weak self] keyCode, flags in self?.showKeystroke(keyCode: keyCode, flags: flags) }
        applyKeystrokeSetting()

        NotificationCenter.default.addObserver(
            self, selector: #selector(screensDidChange),
            name: NSApplication.didChangeScreenParametersNotification, object: nil
        )
        DistributedNotificationCenter.default().addObserver(
            self, selector: #selector(toggleDrawingMode), name: Self.toggleNotification, object: nil
        )
        // 소개 영상을 찍을 때만 쓰는 통로. 실제 키를 다른 앱에 보내지 않고 키 입력 표시를 띄운다.
        if ProcessInfo.processInfo.environment["PENCHALK_DEMO"] == "1" {
            DistributedNotificationCenter.default().addObserver(
                self, selector: #selector(showDemoKeystroke(_:)), name: Notification.Name("club.vibebuild.penchalk.demo-key"), object: nil
            )
        }

        if WelcomeWindowController.isFirstLaunch { welcome.present() }
        UsageStats.shared.appOpened()
    }

    // 앱을 다시 열면(Spotlight, Finder) 그리기 모드를 켠다.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        if !isDrawingModeOn { turnDrawingModeOn() }
        return false
    }

    // 다른 앱으로 넘어가면 그리기 모드를 끈다.
    func applicationDidResignActive(_ notification: Notification) {
        if isDrawingModeOn { turnDrawingModeOff(restoresPreviousApplication: false) }
    }

    // MARK: 키 입력 표시

    private func showKeystroke(keyCode: Int, flags: CGEventFlags) {
        guard isDrawingModeOn, let keycaps = KeystrokeFormatter.keycaps(keyCode: keyCode, flags: flags) else { return }
        // 키 입력을 받는 창이 있는 화면에 보여 준다.
        guard let screen = NSScreen.main ?? NSScreen.screens.first else { return }
        keystrokeWindow.show(keycaps, extendsSequence: !KeystrokeFormatter.isCombination(flags: flags), on: screen)
    }

    /// 키 입력 표시가 켜져 있고 그리기 모드일 때만 키를 듣는다(2026-12-11 시몬 요청).
    /// 그리기 모드가 아니면 듣지 않으므로 평소 타이핑은 화면에 뜨지 않는다.
    /// 권한은 키 입력 표시를 켤 때 미리 묻고, 허용될 때까지 2초마다 다시 확인한다.
    private func applyKeystrokeSetting() {
        keystrokeAccessTimer?.invalidate()
        keystrokeAccessTimer = nil
        if state.showsKeystrokes && !KeystrokeMonitor.hasAccess {
            KeystrokeMonitor.requestAccess()
            keystrokeAccessTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] timer in
                guard let self, KeystrokeMonitor.hasAccess else { return }
                timer.invalidate()
                self.keystrokeAccessTimer = nil
                self.applyKeystrokeSetting()
            }
        }
        if state.showsKeystrokes && isDrawingModeOn {
            keystrokeMonitor?.start()
        } else {
            keystrokeMonitor?.stop()
            keystrokeWindow.hide()
        }
        NSLog("PenChalk: keystroke display enabled = %d, drawing = %d, listening = %d",
              state.showsKeystrokes ? 1 : 0, isDrawingModeOn ? 1 : 0, keystrokeMonitor?.isRunning == true ? 1 : 0)
        refreshStatusItem()
    }

    /// 알림의 object가 "keyCode:flags" 꼴이면 그 키를 화면에 띄운다(PENCHALK_DEMO=1일 때만 연결된다).
    @objc private func showDemoKeystroke(_ notification: Notification) {
        guard let parts = (notification.object as? String)?.split(separator: ":"), parts.count == 2,
              let keyCode = Int(parts[0]), let flags = UInt64(parts[1]) else { return }
        showKeystroke(keyCode: keyCode, flags: CGEventFlags(rawValue: flags))
    }

    @objc private func toggleUsageStats() {
        UsageStats.shared.isEnabled.toggle()
        refreshStatusItem()
    }

    /// 메일 앱으로 문의 메일을 연다. 앱 버전과 macOS 버전을 본문에 미리 넣는다.
    @objc private func sendFeedback() {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev"
        let body = "\n\n---\nPenChalk \(version)\nmacOS \(ProcessInfo.processInfo.operatingSystemVersionString)"
        var components = URLComponents()
        components.scheme = "mailto"
        components.path = Self.feedbackAddress
        components.queryItems = [URLQueryItem(name: "subject", value: "PenChalk feedback"), URLQueryItem(name: "body", value: body)]
        if let url = components.url { NSWorkspace.shared.open(url) }
    }

    @objc private func showWelcome() {
        welcome.present()
    }

    @objc private func toggleKeystrokeDisplay() {
        state.showsKeystrokes.toggle()
        if state.showsKeystrokes { UsageStats.shared.keystrokeDisplayTurnedOn() }
        applyKeystrokeSetting()
    }

    @objc private func openInputMonitoringSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent") {
            NSWorkspace.shared.open(url)
        }
    }

    // MARK: 그리기 모드

    @objc func toggleDrawingMode() {
        if isDrawingModeOn {
            turnDrawingModeOff(restoresPreviousApplication: true)
        } else {
            turnDrawingModeOn()
        }
    }

    private func turnDrawingModeOn() {
        let frontmost = NSWorkspace.shared.frontmostApplication
        if frontmost?.processIdentifier != ProcessInfo.processInfo.processIdentifier {
            previousApplication = frontmost
        }
        syncOverlaysWithScreens()
        overlays.values.forEach { $0.orderFrontRegardless() }
        NSApp.activate(ignoringOtherApps: true)

        let mouse = NSEvent.mouseLocation
        let keyOverlay = overlays.values.first { $0.frame.contains(mouse) } ?? overlays.values.first
        keyOverlay?.makeKey()

        if keyMonitor == nil {
            keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
                self?.handleKeyDown(event) == true ? nil : event
            }
        }
        isDrawingModeOn = true
        UsageStats.shared.drawingStarted()
        applyKeystrokeSetting()
        refreshStatusItem()
    }

    /// 그리기 모드를 끄면 그림도 모두 지운다. 다시 켠 뒤 ⌘Z를 누르면 되살릴 수 있다.
    private func turnDrawingModeOff(restoresPreviousApplication: Bool) {
        overlays.values.forEach { $0.orderOut(nil) }
        clearAll()
        if let keyMonitor {
            NSEvent.removeMonitor(keyMonitor)
            self.keyMonitor = nil
        }
        isDrawingModeOn = false
        UsageStats.shared.drawingEnded()
        applyKeystrokeSetting()
        refreshStatusItem()
        if restoresPreviousApplication { previousApplication?.activate() }
    }

    private func syncOverlaysWithScreens() {
        var current: Set<CGDirectDisplayID> = []
        for screen in NSScreen.screens {
            guard let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else { continue }
            let displayID = CGDirectDisplayID(number.uint32Value)
            current.insert(displayID)
            if let overlay = overlays[displayID] {
                overlay.place(on: screen)
            } else {
                overlays[displayID] = OverlayWindow(screen: screen, history: history, toolbarActions: ToolbarActions(
                    undo: { [weak self] in self?.history.undo() },
                    redo: { [weak self] in self?.history.redo() },
                    clearAll: { [weak self] in self?.clearAll() },
                    toggleKeystrokeDisplay: { [weak self] in self?.toggleKeystrokeDisplay() }
                ))
            }
        }
        for displayID in overlays.keys where !current.contains(displayID) {
            overlays[displayID]?.orderOut(nil)
            overlays[displayID] = nil
        }
    }

    @objc private func screensDidChange() {
        syncOverlaysWithScreens()
        if isDrawingModeOn { overlays.values.forEach { $0.orderFrontRegardless() } }
    }

    // MARK: 키 입력

    /// 그리기 모드에서 누른 키를 처리한다. 처리했으면 true.
    private func handleKeyDown(_ event: NSEvent) -> Bool {
        let modifiers = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        let keyCode = Int(event.keyCode)

        if modifiers.contains(.command) {
            guard keyCode == kVK_ANSI_Z else { return false }
            if modifiers.contains(.shift) { history.redo() } else { history.undo() }
            return true
        }

        switch keyCode {
        case kVK_Escape: turnDrawingModeOff(restoresPreviousApplication: true)
        case kVK_ANSI_B: state.tool = .brush
        case kVK_ANSI_A: state.tool = .arrow
        case kVK_ANSI_L: state.tool = .line
        case kVK_ANSI_R: state.tool = .rectangle
        case kVK_ANSI_E: state.tool = .ellipse
        case kVK_ANSI_1: state.colorIndex = 0
        case kVK_ANSI_2: state.colorIndex = 1
        case kVK_ANSI_3: state.colorIndex = 2
        case kVK_ANSI_4: state.colorIndex = 3
        case kVK_ANSI_5: state.colorIndex = 4
        case kVK_ANSI_6: state.colorIndex = 5
        case kVK_ANSI_LeftBracket: state.changeLineWidth(by: -1)
        case kVK_ANSI_RightBracket: state.changeLineWidth(by: 1)
        case kVK_Delete, kVK_ForwardDelete: clearAll()
        default: break
        }
        // 그리기 모드에서는 나머지 키도 삼켜서 경고음이 나지 않게 한다.
        return true
    }

    @objc private func clearAll() {
        history.clear(overlays.values.map(\.canvas))
    }

    // MARK: 메뉴 막대

    private func makeStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        let menu = NSMenu()
        let toggle = NSMenuItem(title: "", action: #selector(toggleDrawingMode), keyEquivalent: "")
        toggle.target = self
        menu.addItem(toggle)
        let clear = NSMenuItem(title: L10n.text("Clear All", "모두 지우기"), action: #selector(clearAll), keyEquivalent: "")
        clear.target = self
        menu.addItem(clear)
        let failure = NSMenuItem(title: L10n.text("Could not register the ⌥Tab shortcut", "⌥Tab 단축키를 등록하지 못했습니다"), action: nil, keyEquivalent: "")
        failure.isEnabled = false
        menu.addItem(failure)
        hotKeyFailureMenuItem = failure
        menu.addItem(.separator())
        let keystroke = NSMenuItem(title: L10n.text("Show Pressed Keys", "키 입력 표시"), action: #selector(toggleKeystrokeDisplay), keyEquivalent: "")
        keystroke.target = self
        menu.addItem(keystroke)
        keystrokeMenuItem = keystroke
        let keystrokeAccess = NSMenuItem(title: L10n.text("Allow Input Monitoring to show pressed keys…", "키 입력 표시를 쓰려면 입력 모니터링을 허용하세요"), action: #selector(openInputMonitoringSettings), keyEquivalent: "")
        keystrokeAccess.target = self
        menu.addItem(keystrokeAccess)
        keystrokeAccessMenuItem = keystrokeAccess
        if UsageStats.shared.isAvailable {
            let stats = NSMenuItem(title: L10n.text("Share Anonymous Usage Stats", "익명 사용 통계 보내기"), action: #selector(toggleUsageStats), keyEquivalent: "")
            stats.target = self
            menu.addItem(stats)
            usageStatsMenuItem = stats
        }
        let help = NSMenuItem(title: L10n.text("How to Use PenChalk", "PenChalk 사용법"), action: #selector(showWelcome), keyEquivalent: "")
        help.target = self
        menu.addItem(help)
        let feedback = NSMenuItem(title: L10n.text("Send Feedback…", "문의하기…"), action: #selector(sendFeedback), keyEquivalent: "")
        feedback.target = self
        menu.addItem(feedback)
        if updater.isAvailable {
            let update = NSMenuItem(title: L10n.text("Check for Updates…", "업데이트 확인…"), action: #selector(AppUpdater.checkForUpdates), keyEquivalent: "")
            update.target = updater
            menu.addItem(update)
        }
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: L10n.text("Quit PenChalk", "PenChalk 종료"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        item.menu = menu
        statusItem = item
        toggleMenuItem = toggle
        refreshStatusItem()
    }

    private func refreshStatusItem() {
        statusItem?.button?.image = StatusIcon.image(isDrawing: isDrawingModeOn)
        toggleMenuItem?.title = isDrawingModeOn
            ? L10n.text("Stop Drawing (⌥Tab)", "그리기 끄기 (⌥Tab)")
            : L10n.text("Start Drawing (⌥Tab)", "그리기 켜기 (⌥Tab)")
        hotKeyFailureMenuItem?.isHidden = hotKey?.isRegistered != false
        keystrokeMenuItem?.state = state.showsKeystrokes ? .on : .off
        usageStatsMenuItem?.state = UsageStats.shared.isEnabled ? .on : .off
        keystrokeAccessMenuItem?.isHidden = !state.showsKeystrokes || KeystrokeMonitor.hasAccess
    }
}
