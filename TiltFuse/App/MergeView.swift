import SwiftUI

extension GameLanguage {
    var mergeHint: String {
        localizedArcade("Merge equal numbers to reach 2048.", "Aynı sayıları birleştirerek 2048’e ulaş.",
                        "Une números iguales para llegar a 2048.", "Vereine gleiche Zahlen bis 2048.",
                        "Fusionne les nombres identiques pour atteindre 2048.", "同じ数字を合わせて2048を目指そう。",
                        "Junte números iguais para chegar a 2048.")
    }
    var mergeGoalReached: String {
        localizedArcade("2048 reached!", "2048'e ulaştın!", "¡Llegaste a 2048!", "2048 erreicht!",
                        "2048 atteint !", "2048達成！", "2048 alcançado!")
    }
    func mergeDirection(_ direction: NumberMerge.Direction) -> String {
        switch direction {
        case .left: localizedArcade("Left", "Sol", "Izquierda", "Links", "Gauche", "左", "Esquerda")
        case .right: localizedArcade("Right", "Sağ", "Derecha", "Rechts", "Droite", "右", "Direita")
        case .up: localizedArcade("Up", "Yukarı", "Arriba", "Oben", "Haut", "上", "Cima")
        case .down: localizedArcade("Down", "Aşağı", "Abajo", "Unten", "Bas", "下", "Baixo")
        }
    }
}

// Numbers are the primary distinction (even when colour differentiation is enabled).
// Use DropRush's cached, original textures and a high-contrast pearl numeral inset.
private struct MergeTile: View {
    let value: Int
    let theme: BlockTheme
    let unit: CGFloat

    static func color(_ value: Int) -> BlockColor {
        let colors: [BlockColor] = [.mint, .blue, .honey, .orange, .coral, .violet, .ice, .green, .rose, .indigo, .lime]
        return colors[max(0, value.trailingZeroBitCount - 1) % colors.count]
    }

    var body: some View {
        ZStack {
            Image(uiImage: ArcadeTextures.tileImage(Self.color(value), theme: theme))
                .resizable().scaledToFit()
            Text(String(value))
                .font(.system(size: unit * 0.37, weight: .black, design: .rounded))
                .monospacedDigit().foregroundStyle(TiltFuseColors.ink)
                .lineLimit(1).minimumScaleFactor(0.14)
                .padding(.horizontal, unit * 0.035)
                .frame(width: unit * 0.74, height: unit * 0.48)
                .background(RoundedRectangle(cornerRadius: unit * 0.12).fill(.white.opacity(0.94)))
        }
        .frame(width: unit, height: unit)
        .accessibilityLabel(String(value))
    }
}

// Reuses the same artwork as the actual board, rather than an unrelated SF symbol.
struct MergeIcon: View {
    var body: some View {
        GeometryReader { geometry in
            let unit = min(geometry.size.width, geometry.size.height) / 2
            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    MergeTile(value: 2, theme: .classic, unit: unit)
                    MergeTile(value: 4, theme: .classic, unit: unit)
                }
                HStack(spacing: 0) {
                    MergeTile(value: 8, theme: .classic, unit: unit)
                    MergeTile(value: 16, theme: .classic, unit: unit)
                }
            }.frame(maxWidth: .infinity, maxHeight: .infinity)
        }.accessibilityHidden(true)
    }
}

struct MergeView: View {
    @ObservedObject var store: CollectionStore
    let audio: AudioManager
    @Binding var paused: Bool
    @State private var changedScore = false
    let preferences: SidePreferences
    let close: () -> Void
    @Environment(\.gameLanguage) private var language
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.scenePhase) private var phase
    @AppStorage(MergeControl.key) private var controls: MergeControl = .both
    @AppStorage(NumberMerge.bestKey) private var best = 0
    @State private var game = NumberMerge.restore(UserDefaults.standard.data(forKey: NumberMerge.saveKey))
        ?? NumberMerge(seed: UInt64.random(in: 1...UInt64.max))
    @State private var moving: AnimationTurn?
    @State private var effect: AnimationTurn?
    @State private var arrived = false
    @State private var buffered: NumberMerge.Direction?

    private struct AnimationTurn: Identifiable {
        let id = UUID()
        let turn: NumberMerge.Turn
    }

    var body: some View {
        GeometryReader { geo in
            let side = max(64, min(700, geo.size.width - 24, geo.size.height - 194))
            VStack(spacing: 10) {
                SideBar(back: close, canPause: !game.over, onPause: pause) {
                    HStack(spacing: 6) {
                        stat(.star, language(.score), game.score)
                        stat(.trophy, language(.highScore), best)
                    }
                }
                Spacer(minLength: 0)
                status.frame(height: 42)
                board(side)
                footer.frame(width: side, height: 58)
                Spacer(minLength: 0)
            }
            .frame(maxWidth: min(712, geo.size.width - 12), maxHeight: .infinity)
            .frame(maxWidth: .infinity)
            .disabled(paused).accessibilityHidden(paused)
        }
        .overlay {
            if paused {
                SidePause(round: .merge(score: game.score, best: best), preferences: preferences,
                          resume: resume, restart: restart)
            }
        }
        .foregroundStyle(TiltFuseColors.ink).fontDesign(.rounded)
        .onAppear { best = max(best, game.score); audio.prepareChain(); save() }
        .onDisappear { flushScore() }
        .onChange(of: paused) { _, stopped in if stopped { flushScore() } }
        .onChange(of: phase) { _, next in
            if next != .active { flushScore() }
            if next != .active {
                clearMotion()
                if !game.over { paused = true }
            }
        }
        .task(id: moving?.id) {
            guard let moving else { return }
            await Task.yield()
            guard !Task.isCancelled, self.moving?.id == moving.id else { return }
            withAnimation(.easeOut(duration: 0.105)) { arrived = true }
            do { try await Task.sleep(for: .milliseconds(115)) } catch { return }
            guard self.moving?.id == moving.id else { return }
            effect = moving
            self.moving = nil
            if let buffered {
                self.buffered = nil
                move(buffered)
            }
        }
        .task(id: effect?.id) {
            guard effect != nil else { return }
            let duration = effect?.turn.reachedGoal == true ? 1700 : 630
            do { try await Task.sleep(for: .milliseconds(duration)) } catch { return }
            effect = nil
        }
        .accessibilityAction(.escape) { if paused { resume() } else { close() } }
    }

    private func stat(_ icon: GlossyIcon, _ title: String, _ value: Int) -> some View {
        GlossyLabel(language.number(Int64(value)), icon: icon, iconSize: 22, spacing: 4)
            .font(.system(.title3, design: .rounded, weight: .black)).monospacedDigit()
            .lineLimit(1).minimumScaleFactor(0.42)
            .contentTransition(reduced ? .identity : .numericText())
            .padding(.horizontal, 4).frame(maxWidth: .infinity, minHeight: 46).arcadeCard(18)
            .accessibilityLabel(title).accessibilityValue(String(value))
    }

    private var status: some View {
        ZStack {
            Color.clear
            if let effect, effect.turn.gain > 0 {
                GlossyLabel(effect.turn.reachedGoal ? language.mergeGoalReached : "+" + language.number(Int64(effect.turn.gain)),
                            icon: effect.turn.reachedGoal ? .trophy : .star, iconSize: 23)
                    .font(.system(.title3, design: .rounded, weight: .black))
                    .lineLimit(1).minimumScaleFactor(0.65)
                    .padding(.horizontal, 14).padding(.vertical, 6)
                    .arcadeCard(18, fill: TiltFuseColors.cream, accent: TiltFuseColors.gold)
                    .id(effect.id)
                    .transition(reduced ? .identity : .opacity.combined(with: .scale(scale: 0.84)))
            }
        }
        .animation(reduced ? nil : .easeOut(duration: 0.12), value: effect?.id)
        .allowsHitTesting(false)
    }

    @ViewBuilder private var footer: some View {
        if game.over && moving == nil {
            HStack(spacing: 8) {
                Text(language(.gameOver)).font(.headline.bold()).minimumScaleFactor(0.65)
                MenuAction(language(.retry), symbol: "arrow.clockwise", action: restart)
            }
        } else if controls != .swipe {
            HStack(spacing: 10) {
                arrow(.left, degrees: 180)
                arrow(.up, degrees: -90)
                arrow(.down, degrees: 90)
                arrow(.right, degrees: 0)
            }
            .frame(maxWidth: 410)
        } else {
            Color.clear
        }
    }

    private func arrow(_ direction: NumberMerge.Direction, degrees: Double) -> some View {
        Button { move(direction) } label: {
            GlossyArtImage(.next, size: 29)
                .rotationEffect(.degrees(degrees))
                .frame(maxWidth: .infinity, minHeight: 52)
                .arcadeCard(17, accent: TiltFuseColors.rushBlue)
        }
        .buttonStyle(ArcadePressStyle(cornerRadius: 17))
        .accessibilityLabel(language.mergeDirection(direction))
    }

    private func point(_ index: Int, _ unit: CGFloat) -> CGPoint {
        CGPoint(x: (CGFloat(index % 4) + 0.5) * unit, y: (CGFloat(index / 4) + 0.5) * unit)
    }

    private func board(_ side: CGFloat) -> some View {
        let unit = side / 4
        return ZStack(alignment: .topLeading) {
            ForEach(0..<16, id: \.self) { index in
                ZStack {
                    RoundedRectangle(cornerRadius: unit * 0.17).fill(.white.opacity(0.11)).padding(2)
                    if moving == nil && game.board[index] > 0 {
                        MergeTile(value: game.board[index], theme: store.theme, unit: unit)
                            .modifier(MergePop(active: effect?.turn.merged.contains(index) == true || effect?.turn.spawned == index,
                                               reduced: reduced, token: effect?.id))
                    }
                }
                .frame(width: unit, height: unit)
                .position(point(index, unit))
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(index / 4 + 1), \(index % 4 + 1)")
                .accessibilityValue(game.board[index] == 0 ? "—" : String(game.board[index]))
            }
            if let moving {
                ForEach(moving.turn.travel, id: \.from) { travel in
                    MergeTile(value: travel.value, theme: store.theme, unit: unit)
                        .position(point(arrived ? travel.to : travel.from, unit))
                        .accessibilityHidden(true)
                }
            } else if let effect, !effect.turn.merged.isEmpty {
                SideBurst(sparks: effect.turn.merged.map {
                    .init(point: point($0, unit), tint: MergeTile.color(game.board[$0]).sparkTint)
                }, unit: unit)
                .id(effect.id)
            }
        }
        .frame(width: side, height: side)
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 10).onEnded { value in
            guard controls != .buttons else { return }
            let x = value.translation.width, y = value.translation.height
            guard max(abs(x), abs(y)) >= 12 else { return }
            move(abs(x) >= abs(y) ? (x < 0 ? .left : .right) : (y < 0 ? .up : .down))
        })
        .accessibilityElement(children: .contain)
        .accessibilityLabel("2048")
        .accessibilityAction(named: Text(language.mergeDirection(.left))) { move(.left) }
        .accessibilityAction(named: Text(language.mergeDirection(.right))) { move(.right) }
        .accessibilityAction(named: Text(language.mergeDirection(.up))) { move(.up) }
        .accessibilityAction(named: Text(language.mergeDirection(.down))) { move(.down) }
        .padding(6).arcadeCard(24, fill: Color(red: 0.04, green: 0.13, blue: 0.36), accent: TiltFuseColors.rushOrange)
    }

    private func move(_ direction: NumberMerge.Direction) {
        guard !paused, phase == .active, !game.over else { return }
        // Preserve a quick second swipe without queuing a long sequence of stale inputs.
        if moving != nil {
            if buffered == nil { buffered = direction }
            return
        }
        var next = game
        guard let turn = next.move(direction) else { return }
        let animation = AnimationTurn(turn: turn)
        effect = nil
        arrived = false
        if !reduced { moving = animation }
        withAnimation(reduced ? nil : .easeOut(duration: 0.14)) {
            game = next
            best = max(best, next.score)
        }
        save()
        store.recordArcade(.merge, amount: turn.merged.count)
        if turn.gain > 0 {
            changedScore = true
            let threshold = next.score >= 2048 && next.score - turn.gain < 2048
            preferences.checkpoint(.merge, next.score, next.highest, next.over || turn.reachedGoal || threshold)
        } else if next.over { flushScore() }
        if reduced { effect = animation }
        SideImpact.hit(turn.reachedGoal ? 1 : (turn.gain > 0 ? 0.65 : 0.28))
        let cue: ArcadeCue
        if turn.reachedGoal { cue = .chainWin }
        else if next.over { cue = .chainMiss }
        else if turn.merged.count > 1 { cue = .chainBloom }
        else if turn.gain >= 128 { cue = .chainRipple }
        else { cue = turn.gain > 0 ? .chainPop : .chainTouch }
        audio.interfaceCue(cue)
    }

    private func clearMotion() {
        buffered = nil
        moving = nil
        effect = nil
        arrived = false
    }

    private func pause() { paused = true; clearMotion(); audio.interfaceCue(.pause) }
    private func resume() { paused = false; audio.interfaceCue(.resume) }
    private func flushScore() {
        guard changedScore else { return }
        preferences.checkpoint(.merge, game.score, game.highest, true)
        changedScore = false
    }

    private func restart() {
        flushScore()
        clearMotion()
        game = NumberMerge(seed: UInt64.random(in: 1...UInt64.max))
        paused = false
        save()
    }
    private func save() {
        if let data = try? JSONEncoder().encode(game) {
            UserDefaults.standard.set(data, forKey: NumberMerge.saveKey)
        }
    }
}

private struct MergePop: ViewModifier {
    let active: Bool
    let reduced: Bool
    let token: UUID?
    @State private var scale: CGFloat = 1

    func body(content: Content) -> some View {
        content.scaleEffect(scale)
            .task(id: token) {
                scale = 1
                guard active, !reduced else { return }
                withAnimation(.easeOut(duration: 0.08)) { scale = 1.11 }
                do { try await Task.sleep(for: .milliseconds(80)) } catch { return }
                withAnimation(.spring(response: 0.20, dampingFraction: 0.62)) { scale = 1 }
            }
    }
}
