import AppKit

/// 처음 실행했을 때 한 번 보여 주는 안내 창. 메뉴 막대 앱이라 실행해도 창이 없어서, 어디에 있고 어떻게 시작하는지 알려 준다.
final class WelcomeWindowController: NSWindowController {
    private static let hasShownKey = "hasShownWelcome"
    private let onStartDrawing: () -> Void

    /// 아직 한 번도 보여 주지 않았는지.
    static var isFirstLaunch: Bool { !UserDefaults.standard.bool(forKey: hasShownKey) }

    init(onStartDrawing: @escaping () -> Void) {
        self.onStartDrawing = onStartDrawing
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 460, height: 380), styleMask: [.titled, .closable], backing: .buffered, defer: false
        )
        window.title = "PenChalk"
        window.isReleasedWhenClosed = false
        super.init(window: window)
        window.contentView = makeContent()
        window.center()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    /// 창을 앞으로 가져와 보여 주고, 보여 줬다고 기록한다.
    func present() {
        UserDefaults.standard.set(true, forKey: Self.hasShownKey)
        NSApp.activate(ignoringOtherApps: true)
        window?.center()
        window?.makeKeyAndOrderFront(nil)
    }

    private func makeContent() -> NSView {
        let icon = NSImageView(image: NSApp.applicationIconImage)
        icon.imageScaling = .scaleProportionallyUpOrDown
        icon.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([icon.widthAnchor.constraint(equalToConstant: 88), icon.heightAnchor.constraint(equalToConstant: 88)])

        let title = NSTextField(labelWithString: L10n.text("PenChalk lives in your menu bar", "PenChalk은 메뉴 막대에 있습니다"))
        title.font = .systemFont(ofSize: 20, weight: .bold)

        let rows = NSStackView(views: [
            Self.makeRow(key: "⌥ Tab", text: L10n.text("Start or stop drawing on the screen", "화면에 그리기 시작, 끝")),
            Self.makeRow(key: "B A L R E", text: L10n.text("Brush, arrow, line, rectangle, ellipse", "브러시, 화살표, 선, 사각형, 원")),
            Self.makeRow(key: nil, text: L10n.text("Toolbar button that shows keys you press while drawing", "그리는 동안 누른 키를 보여 주는 도구 모음 버튼")),
        ])
        rows.orientation = .vertical
        rows.alignment = .leading
        rows.spacing = 10

        let note = NSTextField(wrappingLabelWithString: UsageStats.shared.isAvailable
            ? L10n.text(
                "Open this window again from the PenChalk icon in the menu bar. PenChalk sends anonymous counts of how often it is used, never what you type or draw. Turn this off in the same menu.",
                "이 창은 메뉴 막대의 PenChalk 아이콘에서 다시 열 수 있습니다. PenChalk은 얼마나 쓰였는지 횟수만 익명으로 보내고, 입력하거나 그린 내용은 보내지 않습니다. 같은 메뉴에서 끌 수 있습니다."
            )
            : L10n.text(
                "Open this window again from the PenChalk icon in the menu bar.",
                "이 창은 메뉴 막대의 PenChalk 아이콘에서 다시 열 수 있습니다."
            ))
        note.preferredMaxLayoutWidth = 388
        note.font = .systemFont(ofSize: 12)
        note.textColor = .secondaryLabelColor
        note.alignment = .center

        let start = NSButton(title: L10n.text("Try Drawing Now", "지금 그려 보기"), target: self, action: #selector(startDrawing))
        start.keyEquivalent = "\\r"
        start.controlSize = .large
        let close = NSButton(title: L10n.text("Close", "닫기"), target: self, action: #selector(closeWindow))
        close.controlSize = .large
        let buttons = NSStackView(views: [close, start])
        buttons.spacing = 12

        let stack = NSStackView(views: [icon, title, rows, note, buttons])
        stack.orientation = .vertical
        stack.alignment = .centerX
        stack.spacing = 18
        stack.setCustomSpacing(12, after: icon)
        stack.edgeInsets = NSEdgeInsets(top: 28, left: 36, bottom: 24, right: 36)
        stack.translatesAutoresizingMaskIntoConstraints = false

        let content = NSView()
        content.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            stack.topAnchor.constraint(equalTo: content.topAnchor),
            stack.bottomAnchor.constraint(equalTo: content.bottomAnchor),
            content.widthAnchor.constraint(equalToConstant: 460),
        ])
        return content
    }

    /// 키 표시와 설명 한 줄. key가 nil이면 도구 모음의 키보드 버튼 그림을 넣는다.
    private static func makeRow(key: String?, text: String) -> NSView {
        let keyLabel: NSView
        if let key {
            let label = NSTextField(labelWithString: key)
            label.font = .monospacedSystemFont(ofSize: 13, weight: .semibold)
            label.alignment = .center
            keyLabel = label
        } else {
            let symbol = NSImage(systemSymbolName: "keyboard", accessibilityDescription: nil) ?? NSImage()
            let image = NSImageView(image: symbol)
            image.symbolConfiguration = NSImage.SymbolConfiguration(pointSize: 15, weight: .medium)
            image.contentTintColor = .labelColor
            keyLabel = image
        }
        let keyBox = NSView()
        keyBox.wantsLayer = true
        keyBox.layer?.backgroundColor = NSColor.quaternaryLabelColor.cgColor
        keyBox.layer?.cornerRadius = 6
        keyLabel.translatesAutoresizingMaskIntoConstraints = false
        keyBox.translatesAutoresizingMaskIntoConstraints = false
        keyBox.addSubview(keyLabel)
        NSLayoutConstraint.activate([
            keyLabel.centerXAnchor.constraint(equalTo: keyBox.centerXAnchor),
            keyLabel.centerYAnchor.constraint(equalTo: keyBox.centerYAnchor),
            keyBox.widthAnchor.constraint(equalToConstant: 96),
            keyBox.heightAnchor.constraint(equalToConstant: 26),
        ])
        let textLabel = NSTextField(labelWithString: text)
        textLabel.font = .systemFont(ofSize: 14)
        let row = NSStackView(views: [keyBox, textLabel])
        row.spacing = 12
        return row
    }

    @objc private func startDrawing() {
        window?.close()
        onStartDrawing()
    }

    @objc private func closeWindow() {
        window?.close()
    }
}
