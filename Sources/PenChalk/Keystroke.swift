import AppKit
import Carbon.HIToolbox

/// 화면에 크게 보여 줄 키 하나. 보조키는 기호와 이름을 함께 쓴다.
struct Keycap: Equatable {
    let symbol: String
    let name: String?
}

/// 누른 키를 키 입력 표시용 키캡 목록으로 바꾼다.
enum KeystrokeFormatter {
    /// 누른 키의 키캡 목록. 보조키가 앞에 오고 키가 맨 뒤다. 표에 없는 키면 nil.
    ///
    /// 어떤 키가 단축키인지는 앱마다 달라서 가리지 않고 모든 키를 보여 준다. Space 하나도 단축키일 수 있다.
    static func keycaps(keyCode: Int, flags: CGEventFlags) -> [Keycap]? {
        guard let key = keyNames[keyCode] else { return nil }
        var keycaps: [Keycap] = []
        if flags.contains(.maskControl) { keycaps.append(Keycap(symbol: "⌃", name: "control")) }
        if flags.contains(.maskAlternate) { keycaps.append(Keycap(symbol: "⌥", name: "option")) }
        if flags.contains(.maskShift) { keycaps.append(Keycap(symbol: "⇧", name: "shift")) }
        if flags.contains(.maskCommand) { keycaps.append(Keycap(symbol: "⌘", name: "command")) }
        keycaps.append(key)
        return keycaps
    }

    /// 보조키와 함께 누른 조합인지. 조합은 화면의 키캡을 새로 바꾸고, 보조키 없는 키는 이어 붙인다.
    static func isCombination(flags: CGEventFlags) -> Bool {
        !flags.intersection([.maskCommand, .maskControl, .maskAlternate, .maskShift]).isEmpty
    }

    /// keyCode(자판 위치)별 표시. 입력 소스가 한글이어도 영문 자판 글자로 보여 준다.
    private static let keyNames: [Int: Keycap] = {
        var names: [Int: Keycap] = [
            kVK_Return: Keycap(symbol: "↩", name: "return"), kVK_ANSI_KeypadEnter: Keycap(symbol: "⌤", name: "enter"),
            kVK_Tab: Keycap(symbol: "⇥", name: "tab"), kVK_Space: Keycap(symbol: "␣", name: "space"),
            kVK_Delete: Keycap(symbol: "⌫", name: "delete"), kVK_ForwardDelete: Keycap(symbol: "⌦", name: "delete"),
            kVK_Escape: Keycap(symbol: "⎋", name: "esc"),
            kVK_LeftArrow: Keycap(symbol: "←", name: nil), kVK_RightArrow: Keycap(symbol: "→", name: nil),
            kVK_UpArrow: Keycap(symbol: "↑", name: nil), kVK_DownArrow: Keycap(symbol: "↓", name: nil),
            kVK_Home: Keycap(symbol: "↖", name: "home"), kVK_End: Keycap(symbol: "↘", name: "end"),
            kVK_PageUp: Keycap(symbol: "⇞", name: "page up"), kVK_PageDown: Keycap(symbol: "⇟", name: "page down"),
        ]
        let plain: [Int: String] = [
            kVK_ANSI_A: "A", kVK_ANSI_B: "B", kVK_ANSI_C: "C", kVK_ANSI_D: "D", kVK_ANSI_E: "E", kVK_ANSI_F: "F",
            kVK_ANSI_G: "G", kVK_ANSI_H: "H", kVK_ANSI_I: "I", kVK_ANSI_J: "J", kVK_ANSI_K: "K", kVK_ANSI_L: "L",
            kVK_ANSI_M: "M", kVK_ANSI_N: "N", kVK_ANSI_O: "O", kVK_ANSI_P: "P", kVK_ANSI_Q: "Q", kVK_ANSI_R: "R",
            kVK_ANSI_S: "S", kVK_ANSI_T: "T", kVK_ANSI_U: "U", kVK_ANSI_V: "V", kVK_ANSI_W: "W", kVK_ANSI_X: "X",
            kVK_ANSI_Y: "Y", kVK_ANSI_Z: "Z",
            kVK_ANSI_0: "0", kVK_ANSI_1: "1", kVK_ANSI_2: "2", kVK_ANSI_3: "3", kVK_ANSI_4: "4",
            kVK_ANSI_5: "5", kVK_ANSI_6: "6", kVK_ANSI_7: "7", kVK_ANSI_8: "8", kVK_ANSI_9: "9",
            kVK_ANSI_Minus: "-", kVK_ANSI_Equal: "=", kVK_ANSI_LeftBracket: "[", kVK_ANSI_RightBracket: "]",
            kVK_ANSI_Backslash: "\\", kVK_ANSI_Semicolon: ";", kVK_ANSI_Quote: "'", kVK_ANSI_Comma: ",",
            kVK_ANSI_Period: ".", kVK_ANSI_Slash: "/", kVK_ANSI_Grave: "`",
            kVK_F1: "F1", kVK_F2: "F2", kVK_F3: "F3", kVK_F4: "F4", kVK_F5: "F5", kVK_F6: "F6",
            kVK_F7: "F7", kVK_F8: "F8", kVK_F9: "F9", kVK_F10: "F10", kVK_F11: "F11", kVK_F12: "F12",
            kVK_ANSI_Keypad0: "0", kVK_ANSI_Keypad1: "1", kVK_ANSI_Keypad2: "2", kVK_ANSI_Keypad3: "3",
            kVK_ANSI_Keypad4: "4", kVK_ANSI_Keypad5: "5", kVK_ANSI_Keypad6: "6", kVK_ANSI_Keypad7: "7",
            kVK_ANSI_Keypad8: "8", kVK_ANSI_Keypad9: "9", kVK_ANSI_KeypadDecimal: ".", kVK_ANSI_KeypadPlus: "+",
            kVK_ANSI_KeypadMinus: "-", kVK_ANSI_KeypadMultiply: "*", kVK_ANSI_KeypadDivide: "/", kVK_ANSI_KeypadEquals: "=",
        ]
        for (keyCode, symbol) in plain { names[keyCode] = Keycap(symbol: symbol, name: nil) }
        return names
    }()
}

/// 모든 앱의 키 누름을 듣는다(읽기 전용). macOS의 입력 모니터링 권한이 필요하다. 받은 키는 저장하지 않는다.
final class KeystrokeMonitor {
    private let handler: (_ keyCode: Int, _ flags: CGEventFlags) -> Void
    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?

    var isRunning: Bool { eventTap != nil }
    static var hasAccess: Bool { CGPreflightListenEventAccess() }

    /// 권한을 아직 묻지 않았으면 시스템 허용 창을 띄운다.
    static func requestAccess() { CGRequestListenEventAccess() }

    init(handler: @escaping (_ keyCode: Int, _ flags: CGEventFlags) -> Void) {
        self.handler = handler
    }

    /// 듣기 시작한다. 권한이 없으면 false.
    @discardableResult
    func start() -> Bool {
        guard eventTap == nil else { return true }
        guard Self.hasAccess else { return false }
        let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap, place: .headInsertEventTap, options: .listenOnly,
            eventsOfInterest: CGEventMask(1 << CGEventType.keyDown.rawValue),
            callback: { _, type, event, context in
                guard let context else { return Unmanaged.passUnretained(event) }
                let monitor = Unmanaged<KeystrokeMonitor>.fromOpaque(context).takeUnretainedValue()
                if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
                    if let tap = monitor.eventTap { CGEvent.tapEnable(tap: tap, enable: true) }
                } else if type == .keyDown, event.getIntegerValueField(.keyboardEventAutorepeat) == 0 {
                    monitor.handler(Int(event.getIntegerValueField(.keyboardEventKeycode)), event.flags)
                }
                return Unmanaged.passUnretained(event)
            },
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        )
        guard let tap else { return false }
        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        eventTap = tap
        runLoopSource = source
        return true
    }

    func stop() {
        guard let eventTap else { return }
        CGEvent.tapEnable(tap: eventTap, enable: false)
        if let runLoopSource { CFRunLoopRemoveSource(CFRunLoopGetMain(), runLoopSource, .commonModes) }
        self.eventTap = nil
        runLoopSource = nil
    }
}

/// 누른 키를 화면 아래쪽에 크게 보여 줬다가 잠시 뒤 사라지는 창. 숨길 때는 hide()를 쓴다. 녹화와 캡처에 함께 찍힌다.
final class KeystrokeWindow: NSWindow {
    static let visibleDuration: TimeInterval = 1.6
    /// 보조키 없이 이어 누른 키를 한 줄에 최대 몇 개까지 보여 줄지.
    static let maximumSequenceLength = 8
    private let stack = NSStackView()
    private var showCount = 0
    private var shownKeycaps: [Keycap] = []
    private var canExtendSequence = false

    init() {
        super.init(contentRect: .zero, styleMask: .borderless, backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        ignoresMouseEvents = true
        isReleasedWhenClosed = false
        hidesOnDeactivate = false
        level = NSWindow.Level(rawValue: OverlayWindow.overlayLevel.rawValue + 1)
        collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary]

        let background = NSView()
        background.wantsLayer = true
        background.layer?.backgroundColor = NSColor(white: 0, alpha: 0.78).cgColor
        background.layer?.cornerRadius = 26
        stack.orientation = .horizontal
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        background.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: background.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: background.trailingAnchor, constant: -20),
            stack.topAnchor.constraint(equalTo: background.topAnchor, constant: 20),
            stack.bottomAnchor.constraint(equalTo: background.bottomAnchor, constant: -20),
        ])
        contentView = background
    }

    /// 키캡을 보여 주고 visibleDuration 뒤에 흐려지며 사라진다.
    ///
    /// extendsSequence가 true면(보조키 없는 키) 아직 보이는 키 뒤에 이어 붙인다. false면(조합) 새로 바꾼다.
    func show(_ keycaps: [Keycap], extendsSequence: Bool, on screen: NSScreen) {
        if extendsSequence && canExtendSequence {
            shownKeycaps = Array((shownKeycaps + keycaps).suffix(Self.maximumSequenceLength))
        } else {
            shownKeycaps = keycaps
        }
        canExtendSequence = extendsSequence
        stack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        shownKeycaps.forEach { stack.addArrangedSubview(Self.makeKeycapView($0)) }
        guard let content = contentView else { return }
        content.layoutSubtreeIfNeeded()
        let size = content.fittingSize
        let frame = screen.frame
        setFrame(NSRect(
            // 화면 아래쪽에 두되 도구 모음(아래에서 84~147pt)과 겹치지 않게 한다.
            x: frame.midX - size.width / 2, y: frame.minY + max(frame.height * 0.14, 170),
            width: size.width, height: size.height
        ), display: true)

        showCount += 1
        let currentShow = showCount
        alphaValue = 1
        orderFrontRegardless()
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.visibleDuration) { [weak self] in
            guard let self, self.showCount == currentShow else { return }
            self.canExtendSequence = false
            NSAnimationContext.runAnimationGroup({ context in
                context.duration = 0.3
                self.animator().alphaValue = 0
            }, completionHandler: { [weak self] in
                guard let self, self.showCount == currentShow else { return }
                self.orderOut(nil)
            })
        }
    }

    /// 바로 숨기고 이어 붙이던 키도 버린다.
    func hide() {
        showCount += 1
        canExtendSequence = false
        orderOut(nil)
    }

    private static func makeKeycapView(_ keycap: Keycap) -> NSView {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        let text = NSMutableAttributedString(string: keycap.symbol, attributes: [
            .font: NSFont.systemFont(ofSize: 44, weight: .semibold), .foregroundColor: NSColor.white, .paragraphStyle: paragraph,
        ])
        if let name = keycap.name {
            text.append(NSAttributedString(string: "\n\(name)", attributes: [
                .font: NSFont.systemFont(ofSize: 14, weight: .medium), .foregroundColor: NSColor(white: 1, alpha: 0.75),
                .paragraphStyle: paragraph,
            ]))
        }
        let label = NSTextField(labelWithAttributedString: text)
        label.alignment = .center
        label.maximumNumberOfLines = 2
        label.translatesAutoresizingMaskIntoConstraints = false

        let box = NSView()
        box.wantsLayer = true
        box.layer?.backgroundColor = NSColor(white: 1, alpha: 0.14).cgColor
        box.layer?.borderColor = NSColor(white: 1, alpha: 0.3).cgColor
        box.layer?.borderWidth = 1.5
        box.layer?.cornerRadius = 14
        box.translatesAutoresizingMaskIntoConstraints = false
        box.addSubview(label)
        NSLayoutConstraint.activate([
            label.centerXAnchor.constraint(equalTo: box.centerXAnchor),
            label.centerYAnchor.constraint(equalTo: box.centerYAnchor),
            box.widthAnchor.constraint(greaterThanOrEqualToConstant: 96),
            box.widthAnchor.constraint(greaterThanOrEqualTo: label.widthAnchor, constant: 36),
            box.heightAnchor.constraint(equalToConstant: 96),
        ])
        return box
    }
}
