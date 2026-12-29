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

struct SidePreferences {
    let music: Binding<Double>
    let effects: Binding<Double>
    let haptics: Binding<Bool>
    let symbols: Binding<Bool>
    let checkpoint: (ArcadeBoard, Int, Int, Bool) -> Void
    let home: () -> Void
}

struct SidePause: View {
    enum Round {
        case beat(score: Int, best: Int)
        case merge(score: Int, best: Int)
        case chain(index: Int, moves: Int)
    }

    let round: Round
    let preferences: SidePreferences
    let resume: () -> Void
    let restart: () -> Void
    var map: (() -> Void)? = nil
    @Environment(\.gameLanguage) private var language
    @Environment(\.scenePhase) private var phase

    private var title: String {
        switch round {
        case .beat: language.fitTitle
        case .chain: language.puzzleTitle
        case .merge: "2048"
        }
    }

    private var hint: String {
        switch round {
        case .beat: language.fitHint
        case .chain: language.puzzleGoal
        case .merge: language.mergeHint
        }
    }

    @ViewBuilder private var roundIcon: some View {
        switch round {
        case .beat: Image("FitTiles").resizable().scaledToFit()
        case .chain: Image("PuzzlePieces").resizable().scaledToFit()
        case .merge: MergeIcon()
        }
    }

    var body: some View {
        RushPage {
            VStack(spacing: 13) {
                RushHeader(title: language(.paused), symbol: "pause.fill", accent: TiltFuseColors.rushBlue,
                           subtitle: title)
                HStack(spacing: 10) {
                    roundIcon.frame(width: 38, height: 38).accessibilityHidden(true)
                    Text(hint)
                        .font(.system(.subheadline, design: .rounded, weight: .bold))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(13).frame(maxWidth: .infinity, alignment: .leading)
                .arcadeCard(18, fill: TiltFuseColors.cream, accent: TiltFuseColors.gold)
                MenuAction(language(.resume), symbol: "play.fill", action: resume)
                HStack(spacing: 8) {
                    switch round {
                    case let .beat(score, best), let .merge(score, best):
                        metric(.star, language(.score), score)
                        metric(.trophy, language(.highScore), best)
                    case let .chain(index, moves):
                        metric(Puzzle.isHard(index) ? .flame : .star,
                               Puzzle.isHard(index) ? language(.hard) : language.stageLabel, index + 1)
                        metric(.next, language.moveLabel, moves)
                    }
                }
                if case .merge = round { MergeControlSetting() }
                AudioLevels(music: preferences.music, effects: preferences.effects)
                PlayOptions(haptics: preferences.haptics, symbols: preferences.symbols)
                if let map {
                    MenuAction(language.stageMap, symbol: "map.fill", primary: false, action: map)
                }
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) { actions }
                    VStack(spacing: 8) { actions }
                }
            }
        }
        .environment(\.lobbyBackdropVisible, false)
        .environment(\.lobbyPrimaryPage, false)
        .disabled(phase != .active)
        .accessibilityAddTraits(.isModal)
    }

    @ViewBuilder private var actions: some View {
        MenuAction(language(.restart), symbol: "arrow.clockwise", primary: false, action: restart)
        MenuAction(language(.home), symbol: "house.fill", primary: false, action: preferences.home)
    }

    private func metric(_ icon: GlossyIcon, _ title: String, _ value: Int) -> some View {
        VStack(spacing: 6) {
            GlossyLabel(title, icon: icon, iconSize: 18, spacing: 4)
                .font(.system(.caption, design: .rounded, weight: .heavy))
                .foregroundStyle(TiltFuseColors.rushBlue)
                .lineLimit(1).minimumScaleFactor(0.65)
            Text(language.number(Int64(value)))
                .font(.system(.title2, design: .rounded, weight: .black))
                .monospacedDigit().lineLimit(1).minimumScaleFactor(0.55)
        }
        .padding(12).frame(maxWidth: .infinity)
        .arcadeCard(20, fill: .white, accent: TiltFuseColors.rushBlue)
        .accessibilityElement(children: .combine)
    }
}

private extension GameLanguage {
    var stageLabel: String {
        localizedArcade("Level","Bölüm","Nivel","Level","Niveau","レベル","Nível")
    }
    var moveLabel: String {
        localizedArcade("Moves left","Kalan hamle","Movimientos","Restzüge","Coups restants","残り手数","Jogadas")
    }
    var stageMap: String {
        localizedArcade("Level map","Bölüm seçimi","Mapa de niveles","Levelauswahl",
                        "Carte des niveaux","ステージ選択","Mapa de níveis")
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
