import SwiftUI

struct FitView: View {
    @ObservedObject var store: CollectionStore
    let audio: AudioManager
    @Binding var paused: Bool
    @State private var changedScore = false
    let preferences: SidePreferences
    let close: () -> Void
    @Environment(\.gameLanguage) private var language
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.scenePhase) private var phase
    @AppStorage(BlockFit.bestKey) private var best = 0
    @State private var game = BlockFit.restore(UserDefaults.standard.data(forKey: BlockFit.saveKey))
        ?? BlockFit(seed: UInt64.random(in: 1...UInt64.max))
    @State private var slot = 0
    @State private var boardFrame: CGRect = .zero
    @GestureState private var drag: Drag?
    @State private var lastGain = 0
    @State private var effects: Effects?
    @State private var record = false
    @State private var closing = false
    @State private var returning: Drag?
    @State private var refill = 0

    private struct Drag: Equatable {
        let index: Int
        let point: CGPoint
    }

    private struct Effects: Identifiable {
        let id = UUID()
        let move: BlockFit.Placement
        let sparks: [SideBurst.Spark]
        let trophy: Bool
        let perfect: Bool
    }

    private var scoreBar: some View {
        SideBar(back: close, canPause: !closing, onPause: { self.pause() }) {
            HStack(spacing: 6) {
                stat(.star, language(.score), game.score)
                stat(.trophy, language(.highScore), best)
            }
        }
    }

    @ViewBuilder private func liftedPiece(_ side: CGFloat) -> some View {
        if let drag, let piece = game.rack[drag.index] {
            shape(piece, unit: side/8)
                .shadow(color: TiltFuseColors.ink.opacity(0.35), radius: 6, y: 7)
                .position(center(drag)).opacity(0.91)
                .allowsHitTesting(false)
        }
    }

    private func playArea(_ size: CGSize) -> some View {
        let gap: CGFloat = min(18, max(6, size.height * 0.016))
        let available: CGFloat = (size.height - 112 - gap*3) * 0.75
        let side: CGFloat = max(80, min(536, size.width - 38, available))
        return VStack(spacing: gap) {
            scoreBar
            Spacer(minLength: 0)
            grid(side)
            if closing {
                VStack(spacing: 6) {
                    Text(language(.gameOver)).font(.headline.bold())
                    MenuAction(language(.retry), symbol: "arrow.clockwise") { restart() }
                }.frame(width: side).transition(.opacity)
            } else {
                tray(side)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: min(560, size.width - 20), maxHeight: .infinity)
        .frame(maxWidth: .infinity)
        .overlay(alignment: .topLeading) { liftedPiece(side) }
        .coordinateSpace(name: "fit")
        .disabled(paused).accessibilityHidden(paused)
    }

    var body: some View {
        GeometryReader { geo in playArea(geo.size) }
        .overlay {
            if paused {
                SidePause(round: .beat(score: game.score, best: best), preferences: preferences,
                          resume: resume, restart: restart)
            }
        }
        .foregroundStyle(TiltFuseColors.ink).fontDesign(.rounded)
        .onAppear { slot = game.rack.firstIndex(where: { $0 != nil }) ?? 0 }
        .onAppear {
            closing = game.over
            audio.prepareBeat()
        }
        .onChange(of: drag?.index) { _, index in
            if index != nil && !paused { audio.interfaceCue(.beatLift) }
        }
        .onDisappear { flushScore() }
        .onChange(of: paused) { _, stopped in if stopped { flushScore() } }
        .onChange(of: phase) { _, next in
            if next != .active { flushScore() }
            if next != .active && !closing { paused = true }
        }
        .onChange(of: returning) { _, value in
            if value != nil {
                withAnimation(.spring(response: 0.28, dampingFraction: 0.73)) { returning = nil }
            }
        }
        .task(id: effects?.id) {
            guard effects != nil else { return }
            do { try await Task.sleep(for: .milliseconds(900)) } catch { return }
            withAnimation(reduced ? nil : .easeOut(duration: 0.12)) { effects = nil }
        }
        .accessibilityAction(.escape) { if paused { resume() } else { close() } }
    }

    private func pause() {
        paused = true
        audio.interfaceCue(.pause)
    }

    private func resume() {
        paused = false
        audio.interfaceCue(.resume)
    }

    private func flushScore() {
        guard changedScore else { return }
        preferences.checkpoint(.beat, game.score, 0, true)
        changedScore = false
    }

    private func restart() {
        flushScore()
        game = BlockFit(seed: UInt64.random(in: 1...UInt64.max))
        effects = nil
        slot = 0
        paused = false
        record = false
        closing = false
        refill += 1
        audio.interfaceCue(.beatDeal)
        save()
    }

    private func stat(_ icon: GlossyIcon, _ title: String, _ value: Int) -> some View {
        GlossyLabel(language.number(Int64(value)), icon: icon, iconSize: 22, spacing: 4)
            .font(.system(.title3, design: .rounded, weight: .black)).monospacedDigit()
            .lineLimit(1).minimumScaleFactor(0.48)
            .contentTransition(reduced ? .identity : .numericText())
            .padding(.horizontal, 4).frame(maxWidth: .infinity, minHeight: 46).arcadeCard(18)
            .accessibilityLabel(title).accessibilityValue(String(value))
    }

    // The rendered piece and the target use exactly the same elevated center.
    private func center(_ input: Drag) -> CGPoint {
        let unit = boardFrame.width / 8
        let height = CGFloat(game.rack[input.index]?.height ?? 1)
        let extra = min(34, max(27, unit * 0.65))
        let lift = max(36, unit * (height * 0.5 + 0.38)) + extra
        return CGPoint(x: input.point.x + (input.point.x - boardFrame.midX) * 0.09,
                       y: input.point.y - lift)
    }

    private func origin(_ input: Drag) -> Int? {
        guard let piece = game.rack[input.index], boardFrame.width > 0 else { return nil }
        let unit = boardFrame.width / 8
        let c = center(input)
        return game.snap(input.index,
                         x: Double((c.x - boardFrame.minX)/unit - CGFloat(piece.width)/2),
                         y: Double((c.y - boardFrame.minY)/unit - CGFloat(piece.height)/2))
    }

    private func grid(_ side: CGFloat) -> some View {
        let unit = side / 8
        let target = drag.flatMap { origin($0) }
        let move = target.flatMap { game.preview(drag?.index ?? slot, at: $0) }
        return VStack(spacing: 0) {
            ForEach(0..<8, id: \.self) { y in
                HStack(spacing: 0) {
                    ForEach(0..<8, id: \.self) { x in
                        cell(y*8+x, unit, move)
                    }
                }
            }
        }
        .background(GeometryReader { proxy in
            Color.clear.onChange(of: proxy.frame(in: .named("fit")), initial: true) { _, frame in boardFrame = frame }
        })
        .overlay {
            if let effects {
                celebration(effects, unit).id(effects.id).allowsHitTesting(false)
            }
        }
        .padding(6).arcadeCard(22, fill: Color(red: 0.04, green: 0.13, blue: 0.36), accent: TiltFuseColors.electric)
        .onChange(of: move?.lines ?? 0) { old, new in
            if new > old { SideImpact.hit(0.32) }
        }
    }

    private func celebration(_ effect: Effects, _ unit: CGFloat) -> some View {
        ZStack {
            SideBurst(sparks: effect.sparks, unit: unit, rows: effect.move.rows, columns: effect.move.columns)
            VStack(spacing: 8) {
                if effect.perfect {
                    RecordCelebration(title: language(.clear))
                } else if effect.trophy {
                    RecordCelebration(title: language(.newRecord))
                }
                if effect.move.lines > 0 {
                    let combo = game.combo > 1 ? language(.combo) + " ×\(game.combo)   " : ""
                    let lines = effect.move.lines
                    let prefix = lines > 1 ? "×\(lines)  " : ""
                    Text(prefix + combo + "+\(lastGain)")
                        .font(.system(.title2, design: .rounded, weight: .black))
                        .padding(.horizontal, 14).padding(.vertical, 7)
                        .arcadeCard(20, fill: TiltFuseColors.cream, accent: TiltFuseColors.gold)
                        .transition(reduced ? .identity : .scale(scale: 0.42).combined(with: .opacity))
                }
            }.offset(y: -unit*1.9)
        }
    }

    private func cell(_ index: Int, _ unit: CGFloat, _ move: BlockFit.Placement?) -> some View {
        let ghost = move?.cells.contains(index) == true
        let clearing = move?.clears(index) == true
        let radius = unit * 0.18
        return Button { commit(slot, index) } label: {
            ZStack {
                RoundedRectangle(cornerRadius: radius)
                    .fill(Color.white.opacity(0.11)).padding(1)
                if let color = game.board[index] {
                    ThemedBlockFace(color: color, theme: store.theme)
                        .transition(reduced ? .identity : .scale(scale: 0.45).combined(with: .opacity))
                } else if ghost, let drag, let piece = game.rack[drag.index] {
                    ThemedBlockFace(color: piece.color, theme: store.theme).opacity(0.65)
                }
                if ghost || clearing {
                    RoundedRectangle(cornerRadius: radius)
                        .fill(.white.opacity(clearing ? 0.38 : 0.10))
                        .overlay(RoundedRectangle(cornerRadius: radius).strokeBorder(clearing ? Color.yellow : Color.white, lineWidth: 2))
                        .shadow(color: clearing ? .yellow : .mint, radius: 4)
                }
            }
            .frame(width: unit, height: unit)
            .opacity(closing ? 0.35 : 1)
            .scaleEffect(closing ? 0.84 : 1)
            .animation(reduced ? nil : .easeOut(duration: 0.17).delay(Double(index / 8)*0.04), value: closing)
        }.buttonStyle(.plain)
            .accessibilityLabel("\(index / 8 + 1), \(index % 8 + 1)")
            .accessibilityValue(game.board[index].map { language($0.title) } ?? "—")
    }

    private func shape(_ piece: BlockFit.Piece, unit: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(piece.cells, id: \.self) { cell in
                ThemedBlockFace(color: piece.color, theme: store.theme)
                    .frame(width: unit, height: unit)
                    .offset(x: CGFloat(cell % 8)*unit, y: CGFloat(cell / 8)*unit)
            }
        }.frame(width: CGFloat(piece.width)*unit, height: CGFloat(piece.height)*unit, alignment: .topLeading)
    }

    private func tray(_ side: CGFloat) -> some View {
        HStack(spacing: 4) {
            ForEach(0..<3, id: \.self) { index in
                traySlot(index, side)
            }
        }.padding(7).arcadeCard(22, fill: TiltFuseColors.cream, accent: TiltFuseColors.gold)
    }

    private func traySlot(_ index: Int, _ side: CGFloat) -> some View {
        let width = (side-24)/3
        let returned = returning?.index == index ? returning?.point : nil
        return ZStack {
            RoundedRectangle(cornerRadius: 16).fill(.white.opacity(0.6))
            if let piece = game.rack[index] {
                shape(piece, unit: min(32, (width-8)/CGFloat(max(piece.width, piece.height))))
                    .id(refill)
                    .opacity(drag?.index == index ? 0.18 : 1)
                    .offset(x: returned?.x ?? 0, y: returned?.y ?? 0)
                    .transition(reduced ? .identity : .scale(scale: 0.4).combined(with: .opacity))
                    .animation(reduced ? nil : .spring(response: 0.28, dampingFraction: 0.66)
                        .delay(Double(index)*0.055), value: refill)
            }
        }
        .frame(width: width, height: width)
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(slot == index ? TiltFuseColors.electric : .clear, lineWidth: 2))
        .contentShape(Rectangle())
        .highPriorityGesture(DragGesture(minimumDistance: 0, coordinateSpace: .named("fit"))
            .updating($drag) { value, state, _ in
                if game.rack[index] != nil { state = Drag(index: index, point: value.location) }
            }.onEnded { value in
                guard game.rack[index] != nil, !paused, phase == .active else { return }
                let input = Drag(index: index, point: value.location)
                if hypot(value.translation.width, value.translation.height) < 4 {
                    slot = index
                } else if let at = origin(input) {
                    commit(index, at)
                } else {
                    audio.interfaceCue(.beatReturn)
                    guard !reduced else { return }
                    let c = center(input)
                    returning = Drag(index: index, point: CGPoint(x: c.x - value.startLocation.x, y: c.y - value.startLocation.y))
                }
            })
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(language.fitTitle + " \(index+1)")
        .accessibilityValue(game.rack[index].map { "\($0.width) × \($0.height), " + language($0.color.title) } ?? "")
        .accessibilityHidden(game.rack[index] == nil)
        .accessibilityAddTraits(slot == index ? [.isButton, .isSelected] : .isButton)
        .accessibilityAction { slot = index }
    }

    private func commit(_ index: Int, _ at: Int) {
        guard !paused, !closing, game.rack.indices.contains(index), let piece = game.rack[index] else { return }
        guard let move = game.preview(index, at: at) else {
            audio.interfaceCue(.beatReturn)
            return
        }
        let old = game.score
        let unit = boardFrame.width / 8
        var sparks: [SideBurst.Spark] = []
        for i in game.board.indices where move.clears(i) || move.cells.contains(i) {
            let p = CGPoint(x: (CGFloat(i%8)+0.5)*unit, y: (CGFloat(i/8)+0.5)*unit)
            sparks.append(.init(point: p, tint: (game.board[i] ?? piece.color).sparkTint))
        }
        let newTray = game.rack.compactMap { $0 }.count == 1
        var next = game
        guard let lines = next.place(index, at: at) else { return }
        let perfect = lines > 0 && next.board.allSatisfy { $0 == nil }
        let trophy = !record && best > 0 && next.score > best
        withAnimation(reduced ? nil : .spring(response: 0.27, dampingFraction: 0.65)) {
            game = next
            lastGain = game.score - old
            best = max(best, game.score)
            record = record || trophy
            slot = game.rack.firstIndex(where: { $0 != nil }) ?? 0
            if newTray { refill += 1 }
            effects = Effects(move: move, sparks: sparks, trophy: trophy, perfect: perfect)
        }
        closing = next.over
        save()
        store.recordArcade(.beat, amount: lines)
        changedScore = true
        let milestone = (old < 1000 && next.score >= 1000) || (old < 5000 && next.score >= 5000)
        preferences.checkpoint(.beat, next.score, 0, closing || milestone)
        SideImpact.hit(perfect || trophy || lines > 1 ? 1 : (lines == 1 ? 0.72 : 0.36))
        for cue in ArcadeCue.beatFeedback(lines: lines, combo: next.combo, empty: perfect,
                                         record: trophy, ended: closing, refill: newTray) {
            audio.interfaceCue(cue)
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(game) {
            UserDefaults.standard.set(data, forKey: BlockFit.saveKey)
        }
    }
}
