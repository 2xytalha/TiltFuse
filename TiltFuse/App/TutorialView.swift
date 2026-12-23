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

    var body: some View {
        RushPage {
            VStack(spacing: 14) {
                HStack {
                    Text(language(.tutorial))
                        .font(.system(.title2, design: .rounded, weight: .black))
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    Button {
                        ArcadeFeedback.click()
                        finish()
                    } label: {
                        Text(language(startingRound ? .skip : .close))
                            .font(.system(.subheadline, design: .rounded, weight: .bold))
                            .foregroundStyle(TiltFuseColors.rushBlue)
                            .padding(.horizontal, 12)
                            .frame(minHeight: 44)
                            .arcadeCard(18)
                    }
                    .buttonStyle(ArcadePressStyle(cornerRadius: 18))
                }

                HStack(spacing: 6) {
                    ForEach(Lesson.allCases, id: \.self) { step in
                        Capsule()
                            .fill(step.rawValue <= lesson.rawValue ? TiltFuseColors.rushBlue : Color.white)
                            .frame(height: 7)
                    }
                    Text("\(lesson.rawValue + 1)/\(Lesson.allCases.count)")
                        .font(.caption.bold()).monospacedDigit()
                }

                Text(language(lesson.message(solved: solved, tilt: tiltEnabled)))
                    .font(.system(.headline, design: .rounded, weight: .heavy))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(12)
                    .frame(maxWidth: .infinity, minHeight: 88)
                    .arcadeCard(22, fill: solved ? TiltFuseColors.mintWash : .white)

                PracticeBoard(lesson: lesson, tiltEnabled: tiltEnabled, theme: theme, solved: $solved)
                    .id(lesson)
                    .aspectRatio(7.0 / 6.0, contentMode: .fit)
                    .frame(maxWidth: 400)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(language(lesson.message(solved: solved, tilt: tiltEnabled)))
                    .accessibilityAction {
                        if !solved { solved = true }
                    }

                let last = lesson == .ceiling
                MenuAction(language(last ? (startingRound ? .play : .done) : .continueStep),
                           symbol: last ? "checkmark" : "arrow.right") {
                    guard solved else { return }
                    if let next = Lesson(rawValue: lesson.rawValue + 1) {
                        solved = false
                        lesson = next
                    } else {
                        LocalStatsStore.shared.tutorialCompleted()
                        finish()
                    }
                }
                .disabled(!solved)
            }
        }
        .foregroundStyle(TiltFuseColors.ink)
        .background(TiltFuseColors.sky.ignoresSafeArea())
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
        case .ceiling: TiltFuseColors.gold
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
        case .ceiling: .honey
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
                Image(systemName: solved && index == 4 ? "heart" : "heart.fill")
            }
        }
        .font(.title3).foregroundStyle(TiltFuseColors.pink)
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
                Image(systemName: "sparkle")
                    .foregroundStyle(tint)
                    .offset(x: burst ? CGFloat(cos(angle)) * unit * 2.6 : 0,
                            y: burst ? CGFloat(sin(angle)) * unit * 2.6 : 0)
                    .opacity(burst ? 0 : 1)
            }
        }
        Image(systemName: "checkmark.circle.fill")
            .font(.system(size: unit * 1.4, weight: .bold))
            .foregroundStyle(tint)
            .scaleEffect(burst || reduceMotion ? 1 : 0.5)
    }
}

/// Resolve the tutorial's own scene instead of assuming a full-screen window.
private struct TutorialWindowAnchor: UIViewRepresentable {
    let anchor: UIView
    func makeUIView(context: Context) -> UIView { anchor }
    func updateUIView(_ uiView: UIView, context: Context) {}
}
