import CoreGraphics

/// 마우스 좌표를 부드러운 곡선으로 잇는다.
///
/// 점이 5개 모이면 넷째 점을 셋째와 다섯째의 중점으로 옮기고,
/// 첫째 점에서 그 중점까지 3차 베지어 한 조각을 만든다.
/// 다음 조각은 그 중점에서 시작하므로 이음매에서 방향이 꺾이지 않는다.
struct StrokeSmoother {
    private var committedPath = CGMutablePath()
    private var pendingPoints: [CGPoint] = []
    private var hasCommittedSegment = false
    private(set) var pointCount = 0

    mutating func add(_ point: CGPoint) {
        if let last = pendingPoints.last, last == point { return }
        pointCount += 1
        pendingPoints.append(point)
        guard pendingPoints.count == 5 else { return }

        let joint = CGPoint(
            x: (pendingPoints[2].x + pendingPoints[4].x) / 2,
            y: (pendingPoints[2].y + pendingPoints[4].y) / 2
        )
        if !hasCommittedSegment {
            committedPath.move(to: pendingPoints[0])
            hasCommittedSegment = true
        }
        committedPath.addCurve(to: joint, control1: pendingPoints[1], control2: pendingPoints[2])
        pendingPoints = [joint, pendingPoints[4]]
    }

    /// 지금까지의 획. 아직 조각이 되지 못한 꼬리 점들도 이어서 돌려준다.
    func path() -> CGPath {
        let path = committedPath.mutableCopy() ?? CGMutablePath()
        guard let first = pendingPoints.first else { return path }
        if !hasCommittedSegment { path.move(to: first) }

        switch pendingPoints.count {
        case 1:
            // 클릭만 한 경우 점 하나를 찍는다. 둥근 끝 모양이 점으로 그려진다.
            if !hasCommittedSegment { path.addLine(to: CGPoint(x: first.x + 0.01, y: first.y)) }
        case 2:
            path.addLine(to: pendingPoints[1])
        case 3:
            path.addQuadCurve(to: pendingPoints[2], control: pendingPoints[1])
        default:
            path.addCurve(to: pendingPoints[3], control1: pendingPoints[1], control2: pendingPoints[2])
        }
        return path
    }
}
