import AppKit

/// 도구 모음의 버튼이 부르는 앱 동작.
struct ToolbarActions {
    let undo: () -> Void
    let redo: () -> Void
    let clearAll: () -> Void
    let toggleKeystrokeDisplay: () -> Void
}

/// 도구 모음만 담는 창. 화면 녹화와 캡처에서 빠지도록 공유를 끈다. 그림은 녹화에 남아야 해서 창을 따로 둔다.
final class ToolbarWindow: NSWindow {
    private let toolbarView: ToolbarView

    init(actions: ToolbarActions) {
        toolbarView = ToolbarView(actions: actions)
        super.init(contentRect: .zero, styleMask: .borderless, backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        isReleasedWhenClosed = false
        hidesOnDeactivate = false
        // 점검할 때만 PENCHALK_CAPTURE_TOOLBAR=1로 캡처에 찍히게 한다.
        sharingType = ProcessInfo.processInfo.environment["PENCHALK_CAPTURE_TOOLBAR"] == "1" ? .readOnly : .none
        level = OverlayWindow.overlayLevel
        collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary]
        contentView = toolbarView
    }

    /// 화면 아래쪽 가운데에 도구 모음 크기로 놓는다.
    func place(on screen: NSScreen) {
        toolbarView.layoutSubtreeIfNeeded()
        let size = toolbarView.fittingSize
        setFrame(NSRect(
            x: screen.frame.midX - size.width / 2, y: screen.frame.minY + 84, width: size.width, height: size.height
        ), display: true)
    }
}

/// 도구, 색, 굵기를 마우스로 고르는 도구 모음. 버튼 아래에 단축키를 적는다.
final class ToolbarView: NSView {
    private let settings = AppSettings.shared
    private let actions: ToolbarActions
    private var toolButtons: [Tool: ToolbarButton] = [:]
    private var colorButtons: [ToolbarButton] = []
    private let lineWidthLabel = NSTextField(labelWithString: "")
    private var keystrokeButton: ToolbarButton?
    private var observer: NSObjectProtocol?

    init(actions: ToolbarActions) {
        self.actions = actions
        super.init(frame: .zero)
        wantsLayer = true
        layer?.backgroundColor = NSColor(white: 0.08, alpha: 0.86).cgColor
        layer?.cornerRadius = 14
        layer?.borderColor = NSColor(white: 1, alpha: 0.18).cgColor
        layer?.borderWidth = 1

        let stack = NSStackView()
        stack.orientation = .horizontal
        stack.spacing = 6
        stack.alignment = .top
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -12),
            stack.topAnchor.constraint(equalTo: topAnchor, constant: 8),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -8),
        ])

        let tools: [(Tool, String, String)] = [
            (.brush, "scribble.variable", "B"), (.arrow, "arrow.up.right", "A"), (.line, "line.diagonal", "L"),
            (.rectangle, "rectangle", "R"), (.ellipse, "circle", "E"),
        ]
        for (tool, symbol, key) in tools {
            let button = ToolbarButton(symbol: symbol, toolTip: "\(tool.label) (\(key))") { [weak self] in self?.settings.tool = tool }
            toolButtons[tool] = button
            stack.addArrangedSubview(Self.labeled(button, key: key))
        }
        stack.addArrangedSubview(Self.makeSeparator())

        for (index, penColor) in AppSettings.palette.enumerated() {
            let button = ToolbarButton(swatch: penColor.color, toolTip: "\(penColor.name) (\(index + 1))") { [weak self] in
                self?.settings.colorIndex = index
            }
            colorButtons.append(button)
            stack.addArrangedSubview(Self.labeled(button, key: "\(index + 1)"))
        }
        stack.addArrangedSubview(Self.makeSeparator())

        stack.addArrangedSubview(Self.labeled(ToolbarButton(symbol: "minus", toolTip: L10n.text("Thinner ([)", "굵기 줄이기 ([)")) { [weak self] in
            self?.settings.changeLineWidth(by: -1)
        }, key: "["))
        lineWidthLabel.font = .monospacedDigitSystemFont(ofSize: 13, weight: .semibold)
        lineWidthLabel.textColor = .white
        lineWidthLabel.alignment = .center
        lineWidthLabel.toolTip = L10n.text("Line width", "굵기")
        lineWidthLabel.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            lineWidthLabel.widthAnchor.constraint(equalToConstant: 26),
            lineWidthLabel.heightAnchor.constraint(equalToConstant: ToolbarButton.side),
        ])
        stack.addArrangedSubview(Self.labeled(lineWidthLabel, key: L10n.text("size", "굵기")))
        stack.addArrangedSubview(Self.labeled(ToolbarButton(symbol: "plus", toolTip: L10n.text("Thicker (])", "굵기 늘리기 (])")) { [weak self] in
            self?.settings.changeLineWidth(by: 1)
        }, key: "]"))
        stack.addArrangedSubview(Self.makeSeparator())

        stack.addArrangedSubview(Self.labeled(ToolbarButton(symbol: "arrow.uturn.backward", toolTip: L10n.text("Undo (⌘Z)", "실행 취소 (⌘Z)"), action: actions.undo), key: "⌘Z"))
        stack.addArrangedSubview(Self.labeled(ToolbarButton(symbol: "arrow.uturn.forward", toolTip: L10n.text("Redo (⇧⌘Z)", "다시 실행 (⇧⌘Z)"), action: actions.redo), key: "⇧⌘Z"))
        stack.addArrangedSubview(Self.labeled(ToolbarButton(symbol: "trash", toolTip: L10n.text("Clear all (⌫)", "모두 지우기 (⌫)"), action: actions.clearAll), key: "⌫"))
        let keystroke = ToolbarButton(symbol: "keyboard", toolTip: L10n.text("Show pressed keys on screen", "키 입력 표시 켜기, 끄기"), action: actions.toggleKeystrokeDisplay)
        keystrokeButton = keystroke
        stack.addArrangedSubview(Self.labeled(keystroke, key: L10n.text("keys", "키 표시")))

        observer = NotificationCenter.default.addObserver(
            forName: AppSettings.didChange, object: nil, queue: .main
        ) { [weak self] _ in self?.refresh() }
        refresh()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    deinit {
        if let observer { NotificationCenter.default.removeObserver(observer) }
    }

    private func refresh() {
        for (tool, button) in toolButtons { button.isSelected = tool == settings.tool }
        for (index, button) in colorButtons.enumerated() { button.isSelected = index == settings.colorIndex }
        lineWidthLabel.stringValue = "\(Int(settings.lineWidth))"
        keystrokeButton?.isSelected = settings.showsKeystrokes
    }

    /// 버튼 아래에 단축키(또는 짧은 이름)를 적은 묶음.
    private static func labeled(_ control: NSView, key: String) -> NSView {
        let label = NSTextField(labelWithString: key)
        label.font = .systemFont(ofSize: 10, weight: .medium)
        label.textColor = NSColor(white: 1, alpha: 0.62)
        label.alignment = .center
        let column = NSStackView(views: [control, label])
        column.orientation = .vertical
        column.alignment = .centerX
        column.spacing = 0
        return column
    }

    private static func makeSeparator() -> NSView {
        let line = NSView()
        line.wantsLayer = true
        line.layer?.backgroundColor = NSColor(white: 1, alpha: 0.22).cgColor
        line.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([line.widthAnchor.constraint(equalToConstant: 1), line.heightAnchor.constraint(equalToConstant: ToolbarButton.side + 12)])
        return line
    }
}

/// 도구 모음의 버튼 하나. 기호 버튼이거나 색 견본 버튼이다.
final class ToolbarButton: NSButton {
    static let side: CGFloat = 34
    private let onClick: () -> Void
    private let swatch: CALayer?

    var isSelected = false { didSet { refreshAppearance() } }

    init(symbol: String, toolTip: String, action: @escaping () -> Void) {
        onClick = action
        swatch = nil
        super.init(frame: .zero)
        let configuration = NSImage.SymbolConfiguration(pointSize: 16, weight: .medium)
        image = NSImage(systemSymbolName: symbol, accessibilityDescription: toolTip)?.withSymbolConfiguration(configuration)
        contentTintColor = .white
        finishSetup(toolTip: toolTip)
    }

    init(swatch color: NSColor, toolTip: String, action: @escaping () -> Void) {
        onClick = action
        let circle = CALayer()
        circle.backgroundColor = color.cgColor
        swatch = circle
        super.init(frame: .zero)
        image = nil
        finishSetup(toolTip: toolTip)
        layer?.addSublayer(circle)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    private func finishSetup(toolTip: String) {
        title = ""
        isBordered = false
        imagePosition = .imageOnly
        wantsLayer = true
        layer?.cornerRadius = 8
        self.toolTip = toolTip
        target = self
        action = #selector(clicked)
        translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            widthAnchor.constraint(equalToConstant: swatch == nil ? Self.side : 28),
            heightAnchor.constraint(equalToConstant: Self.side),
        ])
        refreshAppearance()
    }

    // 다른 앱에서 넘어온 첫 클릭도 바로 버튼으로 받는다.
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func layout() {
        super.layout()
        guard let swatch else { return }
        let diameter: CGFloat = 20
        swatch.frame = NSRect(x: bounds.midX - diameter / 2, y: bounds.midY - diameter / 2, width: diameter, height: diameter)
        swatch.cornerRadius = diameter / 2
    }

    private func refreshAppearance() {
        if let swatch {
            swatch.borderColor = NSColor.white.cgColor
            swatch.borderWidth = isSelected ? 3 : 1
            layer?.backgroundColor = isSelected ? NSColor(white: 1, alpha: 0.18).cgColor : NSColor.clear.cgColor
        } else {
            layer?.backgroundColor = isSelected ? NSColor(white: 1, alpha: 0.3).cgColor : NSColor.clear.cgColor
        }
    }

    @objc private func clicked() { onClick() }
}
