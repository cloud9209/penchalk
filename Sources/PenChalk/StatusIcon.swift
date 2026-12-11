import AppKit

/// 메뉴 막대 아이콘. 앱 아이콘과 같은 "분필 자루 끝이 펜촉" 모양을 한 색으로 그린다.
enum StatusIcon {
    /// isDrawing이면 그리기 모드가 켜져 있다는 뜻으로 오른쪽 아래에 점을 찍는다.
    static func image(isDrawing: Bool) -> NSImage {
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: true) { _ in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            // 256 기준 그림이 차지하는 범위(가로 63~209, 세로 47~193)를 18pt 안의 16pt로 옮긴다.
            let scale: CGFloat = 16.0 / 146
            context.translateBy(x: 1, y: 1)
            context.scaleBy(x: scale, y: scale)
            context.translateBy(x: -63, y: -47)

            if isDrawing {
                context.setFillColor(NSColor.black.cgColor)
                context.fillEllipse(in: CGRect(x: 172, y: 158, width: 36, height: 36))
            }

            context.translateBy(x: 128, y: 128)
            context.rotate(by: .pi / 4)
            context.translateBy(x: -128, y: -128)

            let silhouette = CGMutablePath()
            silhouette.addRoundedRect(in: CGRect(x: 103, y: 38, width: 50, height: 112), cornerWidth: 9, cornerHeight: 9)
            silhouette.move(to: CGPoint(x: 103, y: 144))
            silhouette.addLine(to: CGPoint(x: 153, y: 144))
            silhouette.addLine(to: CGPoint(x: 153, y: 158))
            silhouette.addCurve(to: CGPoint(x: 128, y: 220), control1: CGPoint(x: 153, y: 182), control2: CGPoint(x: 137, y: 198))
            silhouette.addCurve(to: CGPoint(x: 103, y: 158), control1: CGPoint(x: 119, y: 198), control2: CGPoint(x: 103, y: 182))
            silhouette.closeSubpath()
            context.addPath(silhouette)
            context.setFillColor(NSColor.black.cgColor)
            context.fillPath()

            // 분필과 펜촉의 경계, 펜촉의 구멍을 뚫는다. 작은 크기라 시안보다 굵게 뚫는다.
            context.setBlendMode(.clear)
            context.fill(CGRect(x: 103, y: 143, width: 50, height: 9))
            context.fillEllipse(in: CGRect(x: 118, y: 164, width: 20, height: 20))
            return true
        }
        image.isTemplate = true
        return image
    }
}
