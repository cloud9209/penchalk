import AppKit

/// 그리기 도구. 키는 keyCode(자판 위치) 기준이라 한글 입력 상태에서도 동작한다.
enum Tool: String, CaseIterable {
    case brush, arrow, line, rectangle, ellipse

    var label: String {
        switch self {
        case .brush: return L10n.text("Brush", "브러시")
        case .arrow: return L10n.text("Arrow", "화살표")
        case .line: return L10n.text("Line", "선")
        case .rectangle: return L10n.text("Rectangle", "사각형")
        case .ellipse: return L10n.text("Ellipse", "원")
        }
    }
}

struct PenColor {
    let name: String
    let color: NSColor
}

/// 앱 전체가 함께 쓰는 설정. 현재 도구, 색, 굵기와 키 입력 표시를 켰는지.
final class AppSettings {
    static let shared = AppSettings()
    static let didChange = Notification.Name("PenChalkAppSettingsDidChange")

    static let palette: [PenColor] = [
        PenColor(name: L10n.text("Red", "빨강"), color: NSColor(srgbRed: 1.00, green: 0.23, blue: 0.19, alpha: 1)),
        PenColor(name: L10n.text("Yellow", "노랑"), color: NSColor(srgbRed: 1.00, green: 0.80, blue: 0.00, alpha: 1)),
        PenColor(name: L10n.text("Green", "초록"), color: NSColor(srgbRed: 0.20, green: 0.78, blue: 0.35, alpha: 1)),
        PenColor(name: L10n.text("Blue", "파랑"), color: NSColor(srgbRed: 0.04, green: 0.52, blue: 1.00, alpha: 1)),
        PenColor(name: L10n.text("White", "흰색"), color: NSColor(srgbRed: 1.00, green: 1.00, blue: 1.00, alpha: 1)),
        PenColor(name: L10n.text("Black", "검정"), color: NSColor(srgbRed: 0.00, green: 0.00, blue: 0.00, alpha: 1)),
    ]
    static let lineWidthRange: ClosedRange<CGFloat> = 1...40

    private let defaults = UserDefaults.standard

    var tool: Tool { didSet { defaults.set(tool.rawValue, forKey: "tool"); notify() } }
    var colorIndex: Int { didSet { defaults.set(colorIndex, forKey: "colorIndex"); notify() } }
    var lineWidth: CGFloat { didSet { defaults.set(Double(lineWidth), forKey: "lineWidth"); notify() } }
    /// 키 입력 표시를 켰는지. 켜면 누르는 모든 키가 화면에 뜬다.
    var showsKeystrokes: Bool { didSet { defaults.set(showsKeystrokes, forKey: "showsKeystrokes"); notify() } }

    var penColor: PenColor { Self.palette[colorIndex] }

    private init() {
        defaults.register(defaults: ["tool": Tool.brush.rawValue, "colorIndex": 0, "lineWidth": 4.0, "showsKeystrokes": true])
        tool = Tool(rawValue: defaults.string(forKey: "tool") ?? "") ?? .brush
        colorIndex = min(max(defaults.integer(forKey: "colorIndex"), 0), Self.palette.count - 1)
        let width = CGFloat(defaults.double(forKey: "lineWidth"))
        lineWidth = min(max(width, Self.lineWidthRange.lowerBound), Self.lineWidthRange.upperBound)
        showsKeystrokes = defaults.bool(forKey: "showsKeystrokes")
    }

    func changeLineWidth(by delta: CGFloat) {
        let next = lineWidth + delta
        lineWidth = min(max(next, Self.lineWidthRange.lowerBound), Self.lineWidthRange.upperBound)
    }

    private func notify() {
        NotificationCenter.default.post(name: Self.didChange, object: self)
    }
}
