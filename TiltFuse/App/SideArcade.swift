import SwiftUI
import UIKit

struct SideBar<Content: View>: View {
    let back: () -> Void
    let canPause: Bool
    let onPause: () -> Void
    let content: Content

    init(back: @escaping () -> Void, canPause: Bool, onPause: @escaping () -> Void,
         @ViewBuilder content: () -> Content) {
        self.back = back
        self.canPause = canPause
        self.onPause = onPause
        self.content = content()
    }
    @Environment(\.gameLanguage) private var language

    var body: some View {
        HStack(spacing: 8) {
            control(.back, language(.back), back)
            content.frame(maxWidth: .infinity)
            if canPause { control(.pause, language(.pause), onPause) }
            else { Color.clear.frame(width: 46, height: 46) }
        }
    }

    private func control(_ icon: GlossyIcon, _ label: String, _ action: @escaping () -> Void) -> some View {
        Button {
            ArcadeFeedback.click()
            action()
        } label: {
            GlossyArtImage(icon, size: 29).frame(width: 46, height: 46).arcadeCard(18)
        }
        .buttonStyle(ArcadePressStyle(cornerRadius: 18)).accessibilityLabel(label)
    }
}

struct SidePause: View {
    let resume: () -> Void
    let restart: () -> Void
    @Environment(\.gameLanguage) private var language

    var body: some View {
        ZStack {
            TiltFuseColors.ink.opacity(0.53).ignoresSafeArea()
            VStack(spacing: 14) {
                GlossyLabel(language(.paused), icon: .pause, iconSize: 26)
                    .font(.system(.title2, design: .rounded, weight: .black))
                MenuAction(language(.resume), symbol: "play.fill", action: resume)
                MenuAction(language(.restart), symbol: "arrow.clockwise", primary: false, action: restart)
            }.padding(20).frame(maxWidth: 320).arcadeCard(26).padding()
        }.accessibilityAddTraits(.isModal)
    }
}

@MainActor enum SideImpact {
    private static let impact = UIImpactFeedbackGenerator(style: .medium)
    static func hit(_ intensity: CGFloat) {
        guard UserDefaults.standard.object(forKey: "tiltfuse.hapticsEnabled") as? Bool ?? true else { return }
        impact.impactOccurred(intensity: min(1, intensity))
    }
}

extension BlockColor {
    var sparkTint: Color {
        switch self {
        case .mint, .ice: .cyan
        case .coral, .rose: .pink
        case .violet: .purple
        case .honey: .yellow
        case .blue, .indigo: .blue
        case .orange: .orange
        case .green, .lime: .green
        }
    }
}

// One transient canvas per burst, without a particle view or timer per fragment.
// Coordinates use the board's own points. Nothing here owns gameplay state.
struct SideBurst: View {
    struct Spark {
        let point: CGPoint
        let tint: Color
    }
    let sparks: [Spark]
    let unit: CGFloat
    var rows: [Int] = []
    var columns: [Int] = []
    @State private var start: Date?
    @Environment(\.accessibilityReduceMotion) private var reduced

    var body: some View {
        ZStack {
            Color.clear
            if let start, !reduced {
                TimelineView(.animation(minimumInterval: 1.0 / 60)) { tick in
                    let t = CGFloat(max(0, min(1, tick.date.timeIntervalSince(start) / 0.52)))
                    Canvas { context, size in
                        for row in rows { streak(&context, row, false, t, size) }
                        for column in columns { streak(&context, column, true, t, size) }
                        let count = ProcessInfo.processInfo.isLowPowerModeEnabled ? 2 : 6
                        for (i, spark) in sparks.prefix(24).enumerated() {
                            fragments(&context, spark, i, t, count)
                        }
                    }
                }
            }
        }.allowsHitTesting(false).accessibilityHidden(true)
        .task {
            guard !reduced else { return }
            start = Date()
            try? await Task.sleep(for: .milliseconds(540))
            start = nil
        }
    }

    private func streak(_ ctx: inout GraphicsContext, _ line: Int, _ vertical: Bool, _ t: CGFloat, _ size: CGSize) {
        let mid = (CGFloat(line) + 0.5) * unit
        let p = min(1, t * 1.85)
        let range = size.width * p
        for pass in 0...1 {
            let w = unit * (1 - p) * (pass == 0 ? 0.95 : 0.32)
            let rect = vertical
                ? CGRect(x: mid - w/2, y: (size.height-range)/2, width: w, height: range)
                : CGRect(x: (size.width-range)/2, y: mid - w/2, width: range, height: w)
            let color: Color = pass == 0 ? .cyan : .white
            ctx.fill(Path(roundedRect: rect, cornerRadius: w/2), with: .color(color.opacity(Double(1-p))))
        }
    }

    private func fragments(_ ctx: inout GraphicsContext, _ spark: Spark, _ i: Int, _ t: CGFloat, _ count: Int) {
        let distance = unit * (1 - (1-t)*(1-t))
        for n in 0..<count {
            let angle = CGFloat(n) * 2 * .pi / CGFloat(count) + CGFloat(i) * 2.4
            let r = distance * (0.55 + CGFloat((i+n)%4)*0.28)
            let x = spark.point.x + cos(angle) * r
            let y = spark.point.y + sin(angle) * r + unit * (t*t - 0.36*t)
            let width = unit * (1-t) * (n == 0 ? 0.25 : 0.16)
            let rect = CGRect(x: x-width/2, y: y-width/2, width: width, height: width)
            let color: Color = n.isMultiple(of: 3) ? .white : spark.tint
            ctx.fill(Path(roundedRect: rect, cornerRadius: width/3), with: .color(color.opacity(Double(1-t*t))))
        }
    }
}
