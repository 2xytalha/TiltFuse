import SwiftUI
import UIKit

struct TutorialView: View {
    let tiltEnabled: Bool
    let startingRound: Bool
    let theme: BlockTheme
    let finish: () -> Void
    @Environment(\.gameLanguage) private var language
    @State private var lesson = Lesson.steer
    @State private var solved = false

    private var steps: [Lesson] { Lesson.steps(startingRound: startingRound) }
    private var canAdvance: Bool { !lesson.isInteractive || solved }

    var body: some View {
        RushPage(backTitle: language(startingRound ? .skip : .close), backSymbol: "xmark", onBack: finish) {
            VStack(spacing: 14) {
                Text(language(.tutorial))
                    .font(.system(.title2, design: .rounded, weight: .black))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityAddTraits(.isHeader)

                HStack(spacing: 5) {
                    ForEach(steps, id: \.self) { step in
                        Capsule()
                            .fill(step.rawValue <= lesson.rawValue ? TiltFuseColors.rushBlue : Color.white)
                            .frame(height: 7)
                    }
                    Text("\(lesson.rawValue + 1)/\(steps.count)")
                        .font(.caption.bold()).monospacedDigit()
                }

                Text(language(lesson.message(solved: lesson.isInteractive ? solved : false, tilt: tiltEnabled)))
                    .font(.system(.headline, design: .rounded, weight: .heavy))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(12)
                    .frame(maxWidth: .infinity, minHeight: 84)
                    .arcadeCard(22, fill: lesson.isInteractive && solved ? TiltFuseColors.mintWash : .white)

                if lesson.isInteractive {
                    PracticeBoard(lesson: lesson, tiltEnabled: tiltEnabled, theme: theme, solved: $solved)
                        .id(lesson)
                        .aspectRatio(7.0 / 6.0, contentMode: .fit)
                        .frame(maxWidth: 400)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(language(lesson.message(solved: solved, tilt: tiltEnabled)))
                        .accessibilityAction {
                            if !solved { solved = true }
                        }
                } else {
                    TutorialGuideCard(lesson: lesson, theme: theme)
                        .id(lesson)
                        .frame(maxWidth: 400)
                }

                let last = lesson == steps.last
                HStack(spacing: 8) {
                    if let previous = Lesson(rawValue: lesson.rawValue - 1) {
                        MenuAction(language(.back), symbol: "arrow.left", primary: false) {
                            lesson = previous
                            solved = !previous.isInteractive
                        }
                    }
                    MenuAction(language(last ? (startingRound ? .play : .done) : .continueStep),
                               symbol: last ? "checkmark" : "arrow.right") {
                        guard canAdvance else { return }
                        if !last, let next = Lesson(rawValue: lesson.rawValue + 1) {
                            lesson = next
                            solved = !next.isInteractive
                        } else {
                            LocalStatsStore.shared.tutorialCompleted()
                            finish()
                        }
                    }
                    .disabled(!canAdvance)
                }
            }
        }
        .foregroundStyle(TiltFuseColors.ink)
        .background(TiltFuseColors.sky.ignoresSafeArea())
    }
}

private struct TutorialGuideCard: View {
    @Environment(\.gameLanguage) private var language
    let lesson: Lesson
    let theme: BlockTheme

    var body: some View {
        VStack(spacing: 14) {
            switch lesson {
            case .stars:
                starsVisual
            case .missions:
                missionsVisual
            case .collection:
                collectionVisual
            default:
                EmptyView()
            }
            Text(language(lesson.message(solved: true, tilt: false)))
                .font(.system(.subheadline, design: .rounded, weight: .bold))
                .foregroundStyle(TiltFuseColors.mutedInk)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .frame(maxWidth: .infinity)
        .arcadeCard(22, fill: .white, accent: accent)
        .accessibilityElement(children: .combine)
    }

    private var accent: Color {
        switch lesson {
        case .stars: TiltFuseColors.gold
        case .missions: TiltFuseColors.mint
        default: TiltFuseColors.pink
        }
    }

    private var starsVisual: some View {
        VStack(spacing: 12) {
            GlossyArtImage(.star, size: 56, fallbackSymbol: "star.circle.fill")
                .accessibilityHidden(true)
            HStack(spacing: 8) {
                guidePill(language(.loginBonus), asset: GlossyIcon.daily.assetName,
                          fill: TiltFuseColors.sky, ink: TiltFuseColors.rushBlue)
                guidePill(CollectionCopy.missionsTab.text(language), asset: GlossyIcon.collection.assetName,
                          fill: TiltFuseColors.mintWash, ink: TiltFuseColors.mint)
            }
            guidePill(language(.blockThemes), asset: GlossyIcon.sparkles.assetName,
                      fill: TiltFuseColors.cream, ink: TiltFuseColors.rushOrange)
        }
    }

    private var missionsVisual: some View {
        VStack(spacing: 9) {
            missionPreviewRow(CollectionCopy.easy.text(language), reward: "+1", progress: 1.0, done: true)
            missionPreviewRow(CollectionCopy.medium.text(language), reward: "+2", progress: 0.7, done: false)
            missionPreviewRow(CollectionCopy.hard.text(language), reward: "+3", progress: 0.4, done: false)
            HStack(spacing: 6) {
                GlossyArtImage(.gift, size: 18, fallbackSymbol: "gift.fill")
                    .accessibilityHidden(true)
                Text(CollectionCopy.setBonus.text(language))
                Spacer(minLength: 4)
                GlossyLabel("+1", icon: .star, iconSize: 15, spacing: 3)
            }
            .font(.system(.caption, design: .rounded, weight: .heavy))
            .foregroundStyle(TiltFuseColors.rushOrange)
            .padding(.horizontal, 12).padding(.vertical, 8)
            .background(TiltFuseColors.cream, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }

    private func missionPreviewRow(_ tier: String, reward: String, progress: Double, done: Bool) -> some View {
        let tint = done ? TiltFuseColors.mint : TiltFuseColors.rushBlue
        return VStack(spacing: 4) {
            HStack {
                Text(tier).foregroundStyle(tint)
                Spacer()
                GlossyLabel(reward, icon: .star, iconSize: 14, spacing: 3).foregroundStyle(TiltFuseColors.rushOrange)
                if done { GlossyArtImage(.check, size: 16).accessibilityHidden(true) }
            }
            .font(.system(.caption, design: .rounded, weight: .heavy))
            ProgressView(value: progress).tint(tint).accessibilityHidden(true)
        }
        .padding(.horizontal, 12).padding(.vertical, 7)
        .background(done ? TiltFuseColors.mintWash : TiltFuseColors.sky, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private var collectionVisual: some View {
        VStack(spacing: 12) {
            HStack(spacing: 10) {
                ThemedBlockFace(color: .mint, theme: theme).frame(width: 44, height: 44)
                ThemedBlockFace(color: .coral, theme: theme).frame(width: 44, height: 44)
                ThemedBlockFace(color: .violet, theme: theme).frame(width: 44, height: 44)
                ThemedBlockFace(color: .honey, theme: theme).frame(width: 44, height: 44)
            }
            .accessibilityHidden(true)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                ForEach(CosmeticCategory.allCases, id: \.self) { category in
                    guidePill(category.name(language), asset: category.glossyAsset,
                              fill: TiltFuseColors.iris, ink: TiltFuseColors.dailyInk)
                }
            }
        }
    }

    private func guidePill(_ title: String, asset: String, fill: Color, ink: Color) -> some View {
        GlossyLabel(title, asset: asset, iconSize: 18, spacing: 5)
            .font(.system(.caption, design: .rounded, weight: .heavy))
            .foregroundStyle(ink)
            .lineLimit(1).minimumScaleFactor(0.75)
            .padding(.horizontal, 10).padding(.vertical, 8)
            .frame(maxWidth: .infinity)
            .background(fill, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

/// Practice uses its own coordinates and motion lifetime. Never spawn a scored round here.
private struct PracticeBoard: View {
    let lesson: Lesson
    let tiltEnabled: Bool
    @Binding var solved: Bool
    let theme: BlockTheme
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var position: CGPoint
    @State private var dragging = false
    @State private var windowAnchor = UIView()
    @State private var guide = false
    @State private var burst = false

    init(lesson: Lesson, tiltEnabled: Bool, theme: BlockTheme, solved: Binding<Bool>) {
        self.lesson = lesson
        self.tiltEnabled = tiltEnabled
        self.theme = theme
        _solved = solved
        _position = State(initialValue: lesson.start)
    }

    private var tint: Color {
        switch lesson {
        case .steer: TiltFuseColors.electric
        case .three: TiltFuseColors.pink
        case .four: TiltFuseColors.mint
        case .five: TiltFuseColors.dailyInk
        case .ceiling, .stars, .missions, .collection: TiltFuseColors.gold
        }
    }

    private var falling: Bool {
        lesson == .steer && phase == .active && !solved
    }

    var body: some View {
        GeometryReader { proxy in
            let unit = max(1, proxy.size.width / 7)
            ZStack {
                RoundedRectangle(cornerRadius: 22).fill(.white)
                if lesson == .ceiling { danger(unit) }
                if !solved {
                    target(unit)
                    neighbors(unit)
                    tile(position, lessonColor, unit)
                    if !dragging && (lesson != .steer || abs(position.x - 5) > 0.65) { hint(unit) }
                } else if lesson == .steer {
                    tile(lesson.target, lessonColor, unit)
                } else if lesson != .ceiling {
                    celebration(unit)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 22))
            .arcadeCard(22)
            .contentShape(Rectangle())
            .highPriorityGesture(drag(unit))
        }
        .background { TutorialWindowAnchor(anchor: windowAnchor).allowsHitTesting(false) }
        .onAppear { guide = true }
        .onChange(of: solved) { _, value in
            guard value else { return }
            ArcadeFeedback.click()
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.58)) { burst = true }
        }
        .task(id: falling) {
            guard falling else { return }
            let sensor = TiltController()
            if tiltEnabled { sensor.resume() }
            defer { sensor.suspend() }
            var physics = TiltPhysics()
            while !Task.isCancelled {
                do { try await Task.sleep(for: .milliseconds(20)) } catch { return }
                guard falling else { return }
                sensor.update(in: windowAnchor.window)
                physics.update(gravityX: sensor.gravityX, delta: 0.02)
                if !dragging {
                    position.x = min(6, max(0, position.x + CGFloat(physics.tilt) * 0.16))
                }
                position.y = min(5, position.y + 0.032)
                checkTarget()
            }
        }
    }

    private func checkTarget() {
        if lesson.accepts(position) { solved = true }
    }

    private func drag(_ unit: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                guard !solved else { return }
                let start = value.startLocation
                guard dragging || (abs(start.x / unit - 0.5 - position.x) < 0.9 &&
                                   abs(start.y / unit - 0.5 - position.y) < 0.9) else { return }
                dragging = true
                if lesson != .ceiling {
                    position.x = max(0, min(6, value.location.x / unit - 0.5))
                }
                if lesson != .steer {
                    position.y = max(0, min(5, value.location.y / unit - 0.5))
                }
                if lesson == .ceiling { checkTarget() }
            }
            .onEnded { _ in
                guard dragging else { return }
                dragging = false
                guard !solved else { return }
                checkTarget()
                if !solved && lesson != .steer {
                    withAnimation(reduceMotion ? nil : .snappy) { position = lesson.start }
                }
            }
    }

    private func point(_ cell: CGPoint, _ unit: CGFloat) -> CGPoint {
        CGPoint(x: (cell.x + 0.5) * unit, y: (cell.y + 0.5) * unit)
    }

    private var lessonColor: BlockColor {
        switch lesson {
        case .steer: .blue
        case .three: .rose
        case .four: .mint
        case .five: .violet
        case .ceiling, .stars, .missions, .collection: .honey
        }
    }

    private func tile(_ cell: CGPoint, _ color: BlockColor, _ unit: CGFloat) -> some View {
        ThemedBlockFace(color: color, theme: theme)
            .frame(width: unit * 0.94, height: unit * 0.94)
            .position(point(cell, unit))
    }

    private func target(_ unit: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: unit * 0.22)
            .strokeBorder(tint, style: StrokeStyle(lineWidth: 3, dash: [5, 3]))
            .frame(width: unit * 0.95, height: unit * 0.95)
            .position(point(lesson.target, unit))
    }

    @ViewBuilder
    private func neighbors(_ unit: CGFloat) -> some View {
        ForEach(lesson.neighbors, id: \.self) { column in
            tile(CGPoint(x: CGFloat(column), y: 5), lessonColor, unit)
        }
        if lesson == .four || lesson == .five {
            tile(CGPoint(x: 0, y: 5), .honey, unit)
            tile(CGPoint(x: 6, y: 5), .blue, unit)
            tile(CGPoint(x: 4, y: 4), .honey, unit)
        }
        if lesson == .five {
            tile(CGPoint(x: 0, y: 4), .rose, unit)
            tile(CGPoint(x: 6, y: 4), .mint, unit)
        }
    }

    private func hint(_ unit: CGFloat) -> some View {
        let up = lesson == .ceiling
        let right = lesson == .steer
        let distance: CGFloat = guide && !reduceMotion ? 1.55 : 1
        return Image(systemName: right ? (position.x > 5 ? "arrow.left" : "arrow.right") : (up ? "arrow.up" : "arrow.down"))
            .font(.system(size: unit * 0.48, weight: .black))
            .foregroundStyle(TiltFuseColors.ink)
            .position(point(CGPoint(x: right ? min(6, position.x + (position.x > 5 ? -distance : distance)) : 3,
                                    y: right ? position.y : (up ? 5 - distance : 1 + distance)), unit))
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.72).repeatForever(), value: guide)
    }

    @ViewBuilder
    private func danger(_ unit: CGFloat) -> some View {
        Rectangle().fill(TiltFuseColors.pink).frame(height: 4)
            .position(x: unit * 3.5, y: unit * 0.7)
        HStack(spacing: 5) {
            ForEach(0..<5, id: \.self) { index in
                GlossyArtImage(.heart, size: 22, fallbackSymbol: solved && index == 4 ? "heart" : "heart.fill")
                    .opacity(solved && index == 4 ? 0.28 : 1)
            }
        }
        .position(x: unit * 3.5, y: unit * 2)
    }

    @ViewBuilder
    private func celebration(_ unit: CGFloat) -> some View {
        if !reduceMotion {
            if lesson == .four {
                Group {
                    Capsule().frame(height: 9).position(x: unit * 3.5, y: unit * 5.5)
                    Capsule().frame(width: 9).position(x: unit * 4.5, y: unit * 3)
                }
                .foregroundStyle(tint).opacity(burst ? 0 : 1)
            }
            ForEach(0..<12, id: \.self) { i in
                let angle = Double(i) * Double.pi / 6
                GlossyArtImage(.sparkles, size: 18, fallbackSymbol: "sparkle")
                    .offset(x: burst ? CGFloat(cos(angle)) * unit * 2.6 : 0,
                            y: burst ? CGFloat(sin(angle)) * unit * 2.6 : 0)
                    .opacity(burst ? 0 : 1)
            }
        }
        GlossyArtImage(.check, size: unit * 1.4, fallbackSymbol: "checkmark.circle.fill")
            .scaleEffect(burst || reduceMotion ? 1 : 0.5)
    }
}

/// Resolve the tutorial's own scene instead of assuming a full-screen window.
private struct TutorialWindowAnchor: UIViewRepresentable {
    let anchor: UIView
    func makeUIView(context: Context) -> UIView { anchor }
    func updateUIView(_ uiView: UIView, context: Context) {}
}

// Contextual guidance is local, dismissible and never interrupts a round.
struct FirstVisitGuide: View {
    @AppStorage("droprush.contextualGuides") private var seen = -1
    @Environment(\.gameLanguage) private var language
    let lesson: Lesson

    var body: some View {
        let mask = 1 << lesson.rawValue
        if seen >= 0 && seen & mask == 0 {
            VStack(alignment: .leading, spacing: 7) {
                Text(language(lesson.message(solved: false, tilt: false)))
                    .font(.system(.subheadline, design: .rounded, weight: .heavy))
                Text(language(lesson.message(solved: true, tilt: false)))
                    .font(.system(.footnote, design: .rounded, weight: .semibold))
                Button(language(.done)) { seen |= mask }
                    .font(.system(.caption, design: .rounded, weight: .heavy))
                    .foregroundStyle(TiltFuseColors.rushBlue)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .trailing)
            }
            .foregroundStyle(TiltFuseColors.ink)
            .padding(12)
            .arcadeCard(18, fill: TiltFuseColors.cream, accent: TiltFuseColors.gold)
        }
    }
}
