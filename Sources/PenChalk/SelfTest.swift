import AppKit

/// 창을 띄우지 않고 그리기 경로를 점검한다. `PenChalk --selftest <폴더>`로 실행한다.
enum SelfTest {
    static func run(outputDirectory: String) -> Int32 {
        let state = AppSettings.shared
        let saved = (state.tool, state.colorIndex, state.lineWidth)
        defer { (state.tool, state.colorIndex, state.lineWidth) = saved }

        var failures = 0
        func check(_ name: String, _ condition: Bool) {
            print(condition ? "PASS" : "FAIL", name)
            if !condition { failures += 1 }
        }

        let history = History()
        let canvas = CanvasView(frame: NSRect(x: 0, y: 0, width: 900, height: 520), history: history)
        canvas.layout()

        func drag(_ points: [CGPoint], constrained: Bool = false) {
            canvas.beginShape(at: points[0])
            points.dropFirst().forEach { canvas.continueShape(to: $0, constrained: constrained) }
            canvas.endShape(at: points[points.count - 1], constrained: constrained)
        }

        // 브러시. 일부러 성긴 점으로 물결을 그려 곡선 보정을 눈으로 확인한다.
        state.tool = .brush; state.colorIndex = 0; state.lineWidth = 5
        drag(stride(from: 0, through: 24, by: 1).map { CGPoint(x: 60 + CGFloat($0) * 30, y: 420 + sin(CGFloat($0) * 1.1) * 50) })
        check("brush stroke is kept", canvas.shapeCount == 1)
        drag([CGPoint(x: 830, y: 430)])
        check("single click leaves a dot", canvas.shapeCount == 2)

        state.tool = .rectangle; state.colorIndex = 3
        drag([CGPoint(x: 60, y: 300), CGPoint(x: 260, y: 180)])
        state.tool = .ellipse; state.colorIndex = 2
        drag([CGPoint(x: 300, y: 300), CGPoint(x: 520, y: 180)])
        state.tool = .arrow; state.colorIndex = 1
        drag([CGPoint(x: 560, y: 190), CGPoint(x: 700, y: 300)])
        state.tool = .line; state.colorIndex = 4
        drag([CGPoint(x: 740, y: 300), CGPoint(x: 860, y: 190)])
        check("rectangle, ellipse, arrow, line are kept", canvas.shapeCount == 6)

        state.tool = .rectangle; state.colorIndex = 0; state.lineWidth = 3
        drag([CGPoint(x: 60, y: 140), CGPoint(x: 220, y: 40)], constrained: true)
        state.tool = .ellipse
        drag([CGPoint(x: 300, y: 140), CGPoint(x: 520, y: 40)], constrained: true)
        state.tool = .line
        drag([CGPoint(x: 560, y: 60), CGPoint(x: 760, y: 80)], constrained: true)
        check("shift-constrained shapes are kept", canvas.shapeCount == 9)

        let square = ShapePath.box(from: CGPoint(x: 60, y: 140), to: CGPoint(x: 220, y: 40), equalSides: true)
        check("shift makes a square", square.width == square.height && square.width == 100)
        let snapped = ShapePath.snappedEnd(from: CGPoint(x: 560, y: 60), to: CGPoint(x: 760, y: 80), snapsAngle: true)
        check("shift snaps a line to 45 degree steps", abs(snapped.y - 60) < 0.001)

        state.tool = .rectangle
        drag([CGPoint(x: 400, y: 400), CGPoint(x: 401, y: 401)])
        check("a shape that barely moved is discarded", canvas.shapeCount == 9)

        let url = URL(fileURLWithPath: outputDirectory).appendingPathComponent("penchalk-selftest.png")
        if let data = canvas.pngData(background: NSColor(white: 0.16, alpha: 1)) {
            try? data.write(to: url)
            print("image:", url.path)
        }
        check("image is written", FileManager.default.fileExists(atPath: url.path))

        history.undo()
        check("undo removes the last shape", canvas.shapeCount == 8)
        history.redo()
        check("redo restores it", canvas.shapeCount == 9)
        history.clear([canvas])
        check("clear removes everything", canvas.shapeCount == 0)
        history.undo()
        check("undo after clear restores everything", canvas.shapeCount == 9)

        // 곡선 보정이 원래 점을 크게 벗어나지 않는지 확인한다.
        var smoother = StrokeSmoother()
        let raw = stride(from: 0, through: 40, by: 1).map { CGPoint(x: CGFloat($0) * 10, y: sin(CGFloat($0) * 0.5) * 40) }
        raw.forEach { smoother.add($0) }
        let box = smoother.path().boundingBoxOfPath
        check("smoothed stroke starts and ends at the raw end points", abs(box.minX - 0) < 0.5 && abs(box.maxX - 400) < 0.5)
        check("smoothed stroke stays within the raw range", box.minY >= -41 && box.maxY <= 41)

        // 키 입력 표시 규칙.
        func symbols(_ keyCode: Int, _ flags: CGEventFlags) -> String? {
            KeystrokeFormatter.keycaps(keyCode: keyCode, flags: flags)?.map(\.symbol).joined(separator: " ")
        }
        check("command shift P is shown in standard order", symbols(35, [.maskCommand, .maskShift]) == "⇧ ⌘ P")
        check("all four modifiers keep control, option, shift, command order",
              symbols(1, [.maskCommand, .maskShift, .maskAlternate, .maskControl]) == "⌃ ⌥ ⇧ ⌘ S")
        check("plain letters are shown", symbols(35, []) == "P" && symbols(35, [.maskShift]) == "⇧ P")
        check("space and delete alone are shown", symbols(49, []) == "␣" && symbols(51, []) == "⌫")
        check("escape, return, tab, arrows are shown", symbols(53, []) == "⎋" && symbols(36, []) == "↩" && symbols(48, [.maskShift]) == "⇧ ⇥" && symbols(123, [.maskSecondaryFn]) == "←")
        check("keys without modifiers extend the sequence, combinations replace it",
              !KeystrokeFormatter.isCombination(flags: [.maskSecondaryFn]) && KeystrokeFormatter.isCombination(flags: [.maskShift]))
        check("command space is shown", symbols(49, [.maskCommand]) == "⌘ ␣")

        // 메뉴 막대 아이콘을 크게 그려 저장한다.
        for (name, isDrawing) in [("off", false), ("on", true)] {
            let icon = StatusIcon.image(isDrawing: isDrawing)
            let side = 144
            let rep = NSBitmapImageRep(
                bitmapDataPlanes: nil, pixelsWide: side, pixelsHigh: side, bitsPerSample: 8, samplesPerPixel: 4,
                hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
            )!
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
            NSColor.white.setFill()
            NSRect(x: 0, y: 0, width: side, height: side).fill()
            icon.draw(in: NSRect(x: 0, y: 0, width: side, height: side))
            NSGraphicsContext.restoreGraphicsState()
            let iconURL = URL(fileURLWithPath: outputDirectory).appendingPathComponent("penchalk-status-\(name).png")
            try? rep.representation(using: .png, properties: [:])?.write(to: iconURL)
            var darkPixels = 0
            for x in stride(from: 0, to: side, by: 4) { for y in stride(from: 0, to: side, by: 4) {
                if let color = rep.colorAt(x: x, y: y), color.redComponent < 0.5 { darkPixels += 1 }
            } }
            check("status icon (\(name)) draws a shape", darkPixels > 40 && darkPixels < 900)
        }

        // 사용 통계 본문에 정해 둔 항목만 들어가는지 확인한다.
        let stats = UsageStats.shared
        let ended = stats.payload(for: .drawingEnded, properties: ["shapes": 3, "shapes_brush": 2, "shapes_rectangle": 1])
        let allowedTop: Set<String> = ["api_key", "event", "distinct_id", "properties"]
        let baseProperties: Set<String> = ["app_version", "os_version", "$process_person_profile", "$geoip_disable", "$ip", "shapes"]
        let allowedProperties = baseProperties.union(Tool.allCases.map { "shapes_\($0.rawValue)" })
        let properties = ended["properties"] as? [String: Any] ?? [:]
        check("usage stats payload has only the listed fields",
              Set(ended.keys) == allowedTop && Set(properties.keys).isSubset(of: allowedProperties))
        check("usage stats event names are the four listed ones", UsageStats.Event.allCases.count == 4)
        check("usage stats ID is random and stays the same",
              (ended["distinct_id"] as? String)?.count == 36 && ended["distinct_id"] as? String == stats.payload(for: .appOpened)["distinct_id"] as? String)

        print(failures == 0 ? "ALL PASS" : "\(failures) FAILED")
        return failures == 0 ? 0 : 1
    }
}
