import AppKit

/// 모든 화면이 함께 쓰는 실행 취소 기록.
final class History {
    private enum Entry {
        case added(CALayer, CanvasView)
        case cleared([(canvas: CanvasView, shapes: [CALayer])])
    }

    private var undoStack: [Entry] = []
    private var redoStack: [Entry] = []

    var canUndo: Bool { !undoStack.isEmpty }
    var canRedo: Bool { !redoStack.isEmpty }

    func recordAdded(_ shape: CALayer, on canvas: CanvasView) {
        undoStack.append(.added(shape, canvas))
        redoStack.removeAll()
    }

    /// 모든 캔버스를 비운다. 그림이 하나도 없으면 기록하지 않는다.
    func clear(_ canvases: [CanvasView]) {
        let removed = canvases.map { (canvas: $0, shapes: $0.detachAll()) }.filter { !$0.shapes.isEmpty }
        guard !removed.isEmpty else { return }
        undoStack.append(.cleared(removed))
        redoStack.removeAll()
    }

    func undo() {
        guard let entry = undoStack.popLast() else { return }
        switch entry {
        case .added(let shape, let canvas):
            canvas.detach(shape)
        case .cleared(let removed):
            for item in removed { item.shapes.forEach(item.canvas.attach) }
        }
        redoStack.append(entry)
    }

    func redo() {
        guard let entry = redoStack.popLast() else { return }
        switch entry {
        case .added(let shape, let canvas):
            canvas.attach(shape)
        case .cleared(let removed):
            for item in removed { item.shapes.forEach(item.canvas.detach) }
        }
        undoStack.append(entry)
    }
}
