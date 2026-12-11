// 앱 아이콘(Resources/AppIcon.icns)을 그려서 만든다. 실행: swift scripts/make-icon.swift
// 모양은 "분필 자루 끝이 펜촉"이다. 흰 몸통이 분필, 붉은 끝이 펜촉.
// 좌표는 256 기준 시안(Consi의 PenChalk 로고 파일, G안)에서 가져왔다.
import AppKit

let background = NSColor(srgbRed: 0x15 / 255, green: 0x18 / 255, blue: 0x1C / 255, alpha: 1)
let chalk = NSColor(srgbRed: 0xF4 / 255, green: 0xF1 / 255, blue: 0xEA / 255, alpha: 1)
let nib = NSColor(srgbRed: 0xFF / 255, green: 0x45 / 255, blue: 0x3A / 255, alpha: 1)

/// 한 변이 size 픽셀인 아이콘 한 장을 그린다. macOS 규격대로 둥근 사각형은 캔버스의 824/1024만 차지한다.
func drawIcon(size: Int) -> NSBitmapImageRep {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size, bitsPerSample: 8, samplesPerPixel: 4,
        hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
    )!
    let context = NSGraphicsContext(bitmapImageRep: rep)!.cgContext
    let unit = CGFloat(size) / 1024

    // 위가 0인 좌표계로 뒤집는다(시안과 같은 방향).
    context.translateBy(x: 0, y: CGFloat(size))
    context.scaleBy(x: unit, y: -unit)

    let plate = CGPath(roundedRect: CGRect(x: 100, y: 100, width: 824, height: 824), cornerWidth: 185, cornerHeight: 185, transform: nil)
    context.saveGState()
    context.setShadow(offset: CGSize(width: 0, height: -10 * unit), blur: 20 * unit, color: NSColor(white: 0, alpha: 0.3).cgColor)
    context.addPath(plate)
    context.setFillColor(background.cgColor)
    context.fillPath()
    context.restoreGState()

    // 256 기준 그림을 둥근 사각형 안으로 옮긴다. 대각선으로 놓인 그림이 가운데 오도록 조금 민다.
    context.translateBy(x: 100, y: 100)
    context.scaleBy(x: 824.0 / 256, y: 824.0 / 256)
    context.translateBy(x: -8, y: 8)
    context.translateBy(x: 128, y: 128)
    context.rotate(by: .pi / 4)
    context.translateBy(x: -128, y: -128)

    context.addPath(CGPath(roundedRect: CGRect(x: 103, y: 38, width: 50, height: 112), cornerWidth: 9, cornerHeight: 9, transform: nil))
    context.setFillColor(chalk.cgColor)
    context.fillPath()

    let tip = CGMutablePath()
    tip.move(to: CGPoint(x: 103, y: 144))
    tip.addLine(to: CGPoint(x: 153, y: 144))
    tip.addLine(to: CGPoint(x: 153, y: 158))
    tip.addCurve(to: CGPoint(x: 128, y: 220), control1: CGPoint(x: 153, y: 182), control2: CGPoint(x: 137, y: 198))
    tip.addCurve(to: CGPoint(x: 103, y: 158), control1: CGPoint(x: 119, y: 198), control2: CGPoint(x: 103, y: 182))
    tip.closeSubpath()
    context.addPath(tip)
    context.setFillColor(nib.cgColor)
    context.fillPath()

    context.setStrokeColor(background.cgColor)
    context.setLineWidth(5)
    context.setLineCap(.round)
    context.move(to: CGPoint(x: 128, y: 216))
    context.addLine(to: CGPoint(x: 128, y: 182))
    context.strokePath()
    context.setFillColor(background.cgColor)
    context.fillEllipse(in: CGRect(x: 121, y: 167, width: 14, height: 14))
    return rep
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let iconset = root.appendingPathComponent("build/AppIcon.iconset")
try? FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)
for (points, scale) in [(16, 1), (16, 2), (32, 1), (32, 2), (128, 1), (128, 2), (256, 1), (256, 2), (512, 1), (512, 2)] {
    let name = scale == 1 ? "icon_\(points)x\(points).png" : "icon_\(points)x\(points)@2x.png"
    let data = drawIcon(size: points * scale).representation(using: .png, properties: [:])!
    try data.write(to: iconset.appendingPathComponent(name))
}
let iconutil = Process()
iconutil.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
iconutil.arguments = ["-c", "icns", iconset.path, "-o", root.appendingPathComponent("Resources/AppIcon.icns").path]
try iconutil.run()
iconutil.waitUntilExit()
print(iconutil.terminationStatus == 0 ? "wrote Resources/AppIcon.icns" : "iconutil failed")
