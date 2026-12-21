import Foundation

/// A window can change shape during a round. Only presentation coordinates
/// change. The board, gravity calibration and hit tests all use 360 × 640.
struct RoundLayout {
    static let sceneSize = CGSize(width: 360, height: 640)
    let board: CGRect
    let header: CGRect
    let footer: CGRect
    let scale: CGFloat
    let sidePanels: Bool

    init(size: CGSize) {
        let width = max(0, size.width)
        let height = max(0, size.height)
        let ratio = Self.sceneSize.width / Self.sceneSize.height
        sidePanels = width >= 540 && width > height
        if sidePanels {
            let gap = min(32, width * 0.024)
            let factor = max(0.1, min(1.48, max(1, width / 870), (height - 16) / 300))
            let rail = 126 * factor
            let boardWidth = max(0, min((height - 16) * ratio, width - 2 * rail - 4 * gap))
            let left = (width - boardWidth) / 2
            scale = factor
            board = CGRect(x: left, y: (height - boardWidth / ratio) / 2,
                           width: boardWidth, height: boardWidth / ratio)
            header = CGRect(x: left - gap - rail, y: (height - 300 * factor) / 2,
                            width: rail, height: 300 * factor)
            footer = CGRect(x: width - left + gap, y: (height - 300 * factor) / 2,
                            width: rail, height: 300 * factor)
        } else {
            let space = max(0, width - (width < 350 ? 8 : 20))
            let factor = max(0.1, min(1.42, max(1, width / 555), space / 310, height / 410))
            let gap = (height < 680 ? CGFloat(6) : 8) * factor
            let top = 48 * factor
            let bottom = (height < 680 ? CGFloat(84) : 90) * factor
            let room = max(0, height - top - bottom - 2 * gap - 8)
            let boardWidth = min(space, room * ratio)
            let panel = min(space, max(340 * factor, boardWidth))
            scale = factor
            header = CGRect(x: (width - panel) / 2, y: 4, width: panel, height: top)
            board = CGRect(x: (width - boardWidth) / 2, y: 4 + top + gap,
                           width: boardWidth, height: boardWidth / ratio)
            footer = CGRect(x: (width - panel) / 2, y: height - 4 - bottom, width: panel, height: bottom)
        }
    }
}
