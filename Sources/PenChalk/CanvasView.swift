import AppKit

/// 화면 하나를 덮는 그리기 영역. 완성된 그림은 도형마다 CAShapeLayer 하나로 남는다.
final class CanvasView: NSView {
    private let state = AppSettings.shared
    private let history: History
    private let shapesLayer = CALayer()

    private var liveLayer: CAShapeLayer?
    private var liveTool: Tool = .brush
    private var smoother = StrokeSmoother()
    private var startPoint = CGPoint.zero

    var shapeCount: Int { shapesLayer.sublayers?.count ?? 0 }

    init(frame: NSRect, history: History) {
        self.history = history
        super.init(frame: frame)
        let root = CALayer()
        // 완전히 투명한 창은 클릭이 아래 앱으로 빠진다. 눈에 안 보이는 정도의 알파를 둔다.
        root.backgroundColor = NSColor(white: 0, alpha: 0.01).cgColor
        layer = root
        wantsLayer = true
        shapesLayer.actions = ["sublayers": NSNull()]
        root.addSublayer(shapesLayer)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    override func layout() {
        super.layout()
        shapesLayer.frame = bounds
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .crosshair)
    }

    // MARK: 마우스 입력

    override func mouseDown(with event: NSEvent) {
        beginShape(at: convert(event.locationInWindow, from: nil))
    }

    override func mouseDragged(with event: NSEvent) {
        continueShape(to: convert(event.locationInWindow, from: nil), constrained: event.modifierFlags.contains(.shift))
    }

    override func mouseUp(with event: NSEvent) {
        endShape(at: convert(event.locationInWindow, from: nil), constrained: event.modifierFlags.contains(.shift))
    }

    // MARK: 도형 그리기 (자체 점검에서도 같은 경로를 쓴다)

    func beginShape(at point: CGPoint) {
        liveTool = state.tool
        startPoint = point
        smoother = StrokeSmoother()
        smoother.add(point)

        let shape = CAShapeLayer()
        shape.frame = bounds
        shape.contentsScale = window?.backingScaleFactor ?? 2
        shape.fillColor = nil
        shape.strokeColor = state.penColor.color.cgColor
        shape.lineWidth = state.lineWidth
        shape.lineCap = .round
        shape.lineJoin = liveTool == .rectangle ? .miter : .round
        shape.actions = ["path": NSNull(), "position": NSNull(), "bounds": NSNull()]
        shape.path = currentPath(to: point, constrained: false)
        shapesLayer.addSublayer(shape)
        liveLayer = shape
    }

    func continueShape(to point: CGPoint, constrained: Bool) {
        guard let liveLayer else { return }
        if liveTool == .brush { smoother.add(point) }
        liveLayer.path = currentPath(to: point, constrained: constrained)
    }

    func endShape(at point: CGPoint, constrained: Bool) {
        guard let finished = liveLayer else { return }
        continueShape(to: point, constrained: constrained)
        liveLayer = nil

        // 브러시는 클릭만 해도 점이 남는다. 다른 도구는 거의 움직이지 않았으면 버린다.
        let distance = hypot(point.x - startPoint.x, point.y - startPoint.y)
        if liveTool != .brush && distance < 3 {
            finished.removeFromSuperlayer()
            return
        }
        history.recordAdded(finished, on: self)
        UsageStats.shared.shapeAdded(tool: liveTool)
    }

    private func currentPath(to point: CGPoint, constrained: Bool) -> CGPath {
        switch liveTool {
        case .brush:
            return smoother.path()
        case .line:
            return ShapePath.line(from: startPoint, to: point, snapsAngle: constrained)
        case .arrow:
            return ShapePath.arrow(from: startPoint, to: point, snapsAngle: constrained, lineWidth: state.lineWidth)
        case .rectangle:
            return CGPath(rect: ShapePath.box(from: startPoint, to: point, equalSides: constrained), transform: nil)
        case .ellipse:
            return CGPath(ellipseIn: ShapePath.box(from: startPoint, to: point, equalSides: constrained), transform: nil)
        }
    }

    // MARK: 실행 취소가 쓰는 조작

    func attach(_ shape: CALayer) { shapesLayer.addSublayer(shape) }

    func detach(_ shape: CALayer) { shape.removeFromSuperlayer() }

    func detachAll() -> [CALayer] {
        let shapes = shapesLayer.sublayers ?? []
        shapes.forEach { $0.removeFromSuperlayer() }
        liveLayer = nil
        return shapes
    }

    /// 현재 그림을 PNG로 만든다. 자체 점검용.
    func pngData(scale: CGFloat = 2, background: NSColor) -> Data? {
        let width = Int(bounds.width * scale), height = Int(bounds.height * scale)
        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height, bitsPerSample: 8, samplesPerPixel: 4,
            hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
        ), let context = NSGraphicsContext(bitmapImageRep: rep)?.cgContext else { return nil }
        context.setFillColor(background.cgColor)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        context.scaleBy(x: scale, y: scale)
        shapesLayer.render(in: context)
        return rep.representation(using: .png, properties: [:])
    }
}

/// 도형 도구의 경로 계산.
enum ShapePath {
    /// 두 점으로 만든 사각 영역. equalSides면 짧은 변에 맞춘 정사각 영역이다.
    static func box(from start: CGPoint, to end: CGPoint, equalSides: Bool) -> CGRect {
        var width = end.x - start.x, height = end.y - start.y
        if equalSides {
            let side = min(abs(width), abs(height))
            width = width < 0 ? -side : side
            height = height < 0 ? -side : side
        }
        return CGRect(x: start.x, y: start.y, width: width, height: height).standardized
    }

    /// snapsAngle이면 끝점을 45도 단위 방향으로 맞춘다.
    static func snappedEnd(from start: CGPoint, to end: CGPoint, snapsAngle: Bool) -> CGPoint {
        guard snapsAngle else { return end }
        let length = hypot(end.x - start.x, end.y - start.y)
        let step = CGFloat.pi / 4
        let angle = (atan2(end.y - start.y, end.x - start.x) / step).rounded() * step
        return CGPoint(x: start.x + cos(angle) * length, y: start.y + sin(angle) * length)
    }

    static func line(from start: CGPoint, to end: CGPoint, snapsAngle: Bool) -> CGPath {
        let path = CGMutablePath()
        path.move(to: start)
        path.addLine(to: snappedEnd(from: start, to: end, snapsAngle: snapsAngle))
        return path
    }

    static func arrow(from start: CGPoint, to end: CGPoint, snapsAngle: Bool, lineWidth: CGFloat) -> CGPath {
        let tip = snappedEnd(from: start, to: end, snapsAngle: snapsAngle)
        let path = CGMutablePath()
        path.move(to: start)
        path.addLine(to: tip)

        let length = hypot(tip.x - start.x, tip.y - start.y)
        guard length > 0 else { return path }
        let headLength = min(max(14, lineWidth * 4), length)
        let direction = atan2(tip.y - start.y, tip.x - start.x)
        let spread = CGFloat.pi / 7
        for side in [direction + .pi - spread, direction + .pi + spread] {
            path.move(to: tip)
            path.addLine(to: CGPoint(x: tip.x + cos(side) * headLength, y: tip.y + sin(side) * headLength))
        }
        return path
    }
}
