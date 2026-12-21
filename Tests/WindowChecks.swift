import Foundation

enum WindowChecks {
    static func run() {
        for width in [320, 375, 393, 440, 539, 540, 600, 744, 768, 820, 1024, 1032, 1180, 1376] {
            for height in [320, 490, 640, 679, 680, 768, 820, 852, 1024, 1133, 1180, 1376] {
                let size = CGSize(width: width, height: height)
                let window = CGRect(origin: .zero, size: size).insetBy(dx: -0.01, dy: -0.01)
                let layout = RoundLayout(size: size)
                for rect in [layout.board, layout.header, layout.footer] {
                    precondition(!rect.isEmpty && window.contains(rect))
                }
                precondition(abs(layout.board.width * 16 - layout.board.height * 9) < 0.001)
                precondition(abs(layout.board.midX - size.width / 2) < 0.001)
                precondition(!layout.board.intersects(layout.header))
                precondition(!layout.board.intersects(layout.footer))
                precondition(!layout.header.intersects(layout.footer))
                precondition(layout.sidePanels == (width >= 540 && width > height))
            }
        }
        precondition(TiltAxis.upright.horizontal(x: 1, y: 2) == 1)
        precondition(TiltAxis.inverted.horizontal(x: 1, y: 2) == -1)
        precondition(TiltAxis.homeLeft.horizontal(x: 1, y: 2) == 2)
        precondition(TiltAxis.homeRight.horizontal(x: 1, y: 2) == -2)
        for degree in 0..<360 {
            let angle = Double(degree) * .pi / 180
            let top = ContactGeometry.corners(center: .zero, angle: angle).map(\.y).max()!
            precondition(abs(top - ContactGeometry.verticalExtent(angle: angle)) < 0.00001)
        }
        var timing = FrameTiming()
        precondition(timing.observe(delta: -.infinity) == nil)
        for _ in 0..<639 { precondition(timing.observe(delta: 1.0 / 64) == nil) }
        let sample = timing.observe(delta: 1.0 / 32)
        precondition(sample?.fps == 64 && sample?.slow == 1 && sample?.worstMS == 31)
        precondition(timing.observe(delta: 1) == nil)
        print("PASS window layout, tilt axes, ceiling geometry and frame timing")
    }
}
