import AppKit

/// 화면 하나를 덮는 투명 창. 캔버스를 담고, 도구 모음 창을 자식 창으로 데리고 다닌다.
final class OverlayWindow: NSWindow {
    static let overlayLevel = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.overlayWindow)))

    let canvas: CanvasView
    private let toolbarWindow: ToolbarWindow

    init(screen: NSScreen, history: History, toolbarActions: ToolbarActions) {
        toolbarWindow = ToolbarWindow(actions: toolbarActions)
        canvas = CanvasView(frame: NSRect(origin: .zero, size: screen.frame.size), history: history)
        super.init(contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        ignoresMouseEvents = false
        isReleasedWhenClosed = false
        hidesOnDeactivate = false
        // 메뉴 막대, Dock, 전체 화면 앱보다 위에 그린다.
        level = Self.overlayLevel
        collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary]

        let container = NSView(frame: NSRect(origin: .zero, size: screen.frame.size))
        canvas.autoresizingMask = [.width, .height]
        container.addSubview(canvas)
        contentView = container
        addChildWindow(toolbarWindow, ordered: .above)
        place(on: screen)
    }

    /// 창과 도구 모음 창을 화면에 맞춘다.
    func place(on screen: NSScreen) {
        setFrame(screen.frame, display: true)
        toolbarWindow.place(on: screen)
    }

    // 테두리 없는 창은 기본적으로 키 입력을 받지 못한다.
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}
