import SwiftUI

extension GameLanguage {
    var puzzleTitle: String {
        localizedArcade("Chain Rush", "Zincir", "Cadena", "Kettenrausch", "Cascade", "チェインラッシュ", "Corrente")
    }
    var puzzleGoal: String {
        localizedArcade("Tap a column. Match 3 to clear the board.", "Sütuna dokun. Üçlü eşleştirip tahtayı temizle.",
                        "Toca una columna. Junta 3 y vacía el tablero.", "Spalte antippen. Mit Dreiern alles abräumen.",
                        "Touche une colonne. Aligne 3 pour tout vider.", "列をタップ。3個つないで全消ししよう。", "Toque na coluna. Junte 3 e limpe tudo.")
    }
}

struct PuzzleView: View {
    @ObservedObject var collection: CollectionStore
    let audio: AudioManager
    let language: GameLanguage
    let symbols: Bool
    @Binding var paused: Bool
    let preferences: SidePreferences
    let close: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var level: Int?
    @State private var game = Puzzle.levels[0]
    @State private var earned = false
    @Environment(\.scenePhase) private var phase
    @State private var animation: Task<Void, Never>?
    @State private var chips: [[Chip]] = []
    @State private var flashing = Set<Puzzle.Cell>()
    @State private var fragments: [Fragment] = []
    @State private var chain = 0
    @State private var unlocked: Int?
    @State private var roadEnd: CGFloat = 0
    @State private var landing: UUID?

    private struct Chip: Identifiable {
        let id = UUID()
        let color: BlockColor
    }

    private struct Fragment {
        let cell: Puzzle.Cell
        let color: BlockColor
    }

    private func resetAnimation() {
        animation?.cancel()
        animation = nil
        flashing = []
        fragments = []
        chain = 0
        landing = nil
    }

    private var current: Int {
        Puzzle.levels.indices.first { !collection.progress.solvedPuzzles.contains($0) } ?? Puzzle.levels.count - 1
    }

    private func back() {
        resetAnimation()
        paused = false
        if level == nil { close() } else { level = nil }
    }

    private func pause() {
        paused = true
        audio.interfaceCue(.pause)
    }

    private func resume() {
        paused = false
        audio.interfaceCue(.resume)
    }

    var body: some View {
        VStack(spacing: 6) {
            if let level {
                SideBar(back: back, canPause: !game.finished, onPause: { self.pause() }) {
                    GlossyLabel(language(.level, String(level+1)), icon: .star, iconSize: 23)
                        .font(.system(.title3, design: .rounded, weight: .black))
                        .lineLimit(1).minimumScaleFactor(0.68)
                        .padding(.horizontal, 13).frame(height: 44)
                        .arcadeCard(20, fill: TiltFuseColors.cream, accent: TiltFuseColors.gold)
                }.padding(.horizontal, 14)
                GeometryReader { geo in
                    play(level, size: geo.size)
                }
            } else {
                SideBar(back: back, canPause: false, onPause: {}) {
                    Text(language.puzzleTitle).font(.system(.title, design: .rounded, weight: .black))
                }.padding(.horizontal, 16)
                levels
            }
        }
        .frame(maxWidth: 540).frame(maxWidth: .infinity)
        .disabled(paused).accessibilityHidden(paused)
        .overlay {
            if paused, let level {
                SidePause(round: .chain(index: level, moves: game.queue.count), preferences: preferences,
                          resume: resume, restart: { start(level) }, map: back)
            }
        }
        .fontDesign(.rounded).foregroundStyle(TiltFuseColors.ink)
        .accessibilityAction(.escape) { if paused { resume() } else { back() } }
        .onChange(of: phase) { _, next in
            if next != .active && level != nil && !game.finished { paused = true }
        }
        .onAppear { audio.prepareChain() }
        .onDisappear { resetAnimation() }
    }

    private func start(_ index: Int) {
        guard accessible(index) else { return }
        resetAnimation()
        game = Puzzle.levels[index]
        chips = game.columns.map { $0.map { Chip(color: $0) } }
        earned = false
        paused = false
        level = index
    }

    private func accessible(_ index: Int) -> Bool {
        #if UNSIGNED_PREVIEW
        if collection.previewUnlocked { return true }
        #endif
        return index == 0 || collection.progress.solvedPuzzles.contains(index - 1)
    }

    private func point(_ i: Int, width: CGFloat) -> CGPoint {
        let t = Double(i) * .pi / 3 - 1.1
        return CGPoint(x: width/2 + min(width * 0.28, max(0, width/2 - 77)) * CGFloat(sin(t)),
                       y: CGFloat(Puzzle.levels.count - 1 - i) * 102 + 68)
    }

    private func road(_ width: CGFloat) -> Path {
        Path { path in
            path.move(to: point(0, width: width))
            for i in 1..<Puzzle.levels.count {
                let a = point(i-1, width: width)
                let b = point(i, width: width)
                path.addCurve(to: b, control1: CGPoint(x: a.x, y: a.y-48), control2: CGPoint(x: b.x, y: b.y+48))
            }
        }
    }

    private var levels: some View {
        ScrollViewReader { reader in
            ScrollView {
                GeometryReader { proxy in
                    let width = proxy.size.width
                    ZStack(alignment: .topLeading) {
                        road(width).stroke(TiltFuseColors.cream, style: StrokeStyle(lineWidth: 54, lineCap: .round))
                            .shadow(color: TiltFuseColors.ink.opacity(0.2), radius: 3, y: 6)
                        road(width).trim(from: 0, to: roadEnd)
                            .stroke(TiltFuseColors.gold, style: StrokeStyle(lineWidth: 24, lineCap: .round))
                        road(width).stroke(.white, style: StrokeStyle(lineWidth: 5, lineCap: .round, dash: [8,12]))
                        VStack(spacing: 0) {
                            ForEach(Puzzle.levels.indices.reversed(), id: \.self) { i in
                                node(i)
                                    .offset(x: point(i, width: width).x - width/2)
                                    .frame(width: width, height: 102)
                                    .id(i)
                            }
                        }.padding(.vertical, 17)
                    }.frame(width: width, height: proxy.size.height, alignment: .topLeading)
                }.frame(height: CGFloat(Puzzle.levels.count) * 102 + 34)
            }
            .defaultScrollAnchor(.bottom)
            .onDisappear { roadEnd = 0 }
            .task {
                let segments = CGFloat(Puzzle.levels.count - 1)
                let end = CGFloat(current) / segments
                let replay = current > 0 && !reduced && !collection.progress.solvedPuzzles.contains(current)
                if replay { unlocked = current }
                roadEnd = replay ? max(0, end - 1 / segments) : end
                guard current > 0 else { return }
                await Task.yield()
                reader.scrollTo(current, anchor: .center)
                if unlocked == current {
                    do { try await Task.sleep(for: .milliseconds(130)) } catch { return }
                    withAnimation(reduced ? nil : .easeOut(duration: 0.42)) { roadEnd = end }
                    do { try await Task.sleep(for: .milliseconds(360)) } catch { return }
                    withAnimation(reduced ? nil : .spring(response: 0.36, dampingFraction: 0.54)) { unlocked = nil }
                }
            }
        }
    }

    private func node(_ i: Int) -> some View {
        let solved = collection.progress.solvedPuzzles.contains(i)
        let available = accessible(i)
        let active = !solved && i == current
        let hard = Puzzle.isHard(i)
        let paint: [Color] = solved ? [.mint, TiltFuseColors.mint] :
            available ? [.yellow, .orange] : [Color(red: 0.66, green: 0.72, blue: 1), Color(red: 0.31, green: 0.36, blue: 0.68)]
        return Button {
            ArcadeFeedback.click()
            start(i)
        } label: {
            HStack(spacing: 5) {
                if !available {
                    Image("FutureLock").resizable().scaledToFit().frame(width: 26, height: 30)
                }
                Text(String(i+1)).font(.system(size: active ? 39 : 31, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                if active || solved {
                    Image(active ? "DockPlay" : "GlossyIconCheck").resizable().scaledToFit().frame(width: 28, height: 28)
                }
            }
            .frame(width: active ? 138 : 106, height: active ? 72 : 58)
            .background(LinearGradient(colors: paint, startPoint: .top, endPoint: .bottom), in: Capsule())
            .arcadeGloss(cornerRadius: 38)
            .overlay(Capsule().strokeBorder(.white, lineWidth: 3))
            .shadow(color: active ? .yellow : TiltFuseColors.ink.opacity(0.3), radius: active ? 10 : 1, y: 5)
        }
        .scaleEffect(unlocked == i && active && !reduced ? 0.72 : 1)
        .buttonStyle(ArcadePressStyle(cornerRadius: 38)).disabled(!available)
        .overlay(alignment: .top) {
            if hard {
                difficultyBadge(language(.hard))
                    .frame(maxWidth: 128)
                    .offset(y: -17).allowsHitTesting(false)
            }
        }
        .accessibilityLabel(language(.level, String(i+1)) + (hard ? ", " + language(.hard) : ""))
        .accessibilityValue(solved ? language(.complete) : "")
    }

    private func difficultyBadge(_ label: String) -> some View {
        GlossyLabel(label, icon: .flame, iconSize: 19, spacing: 4)
            .font(.system(.caption, design: .rounded, weight: .black))
            .lineLimit(1).minimumScaleFactor(0.65).foregroundStyle(.white)
            .padding(.horizontal, 10).padding(.vertical, 3)
            .background(LinearGradient(colors: [Color(red: 0.82, green: 0.21, blue: 0.06),
                                               Color(red: 0.63, green: 0.04, blue: 0.19)],
                                       startPoint: .top, endPoint: .bottom), in: Capsule())
            .overlay(Capsule().strokeBorder(.white, lineWidth: 1.6))
    }

    private func tile(_ color: BlockColor, side: CGFloat) -> some View {
        Image(uiImage: ArcadeTextures.tileImage(color, theme: collection.theme, symbols: symbols))
            .resizable().scaledToFit().frame(width: side, height: side)
            .accessibilityLabel(language(color.title))
    }

    private func play(_ i: Int, size: CGSize) -> some View {
        let initial = Puzzle.levels[i]
        let rows = max(5, (initial.columns.map(\.count).max() ?? 0) + initial.queue.count)
        let count = CGFloat(initial.columns.count)
        let width = min(size.width - 28, 458)
        let h = max(100, size.height - 130)
        let laneWidth = (width - 20 - (count-1)*6) / count
        let unit = max(8, min(laneWidth-4, (h-46)/CGFloat(rows), 96))
        let finished = game.finished && animation == nil
        return VStack(spacing: 10) {
            queue(width, finished: finished)
            HStack(alignment: .bottom, spacing: 6) {
                ForEach(chips.indices, id: \.self) { x in
                    column(x, width: laneWidth, height: h-20, unit: unit)
                }
            }
            .padding(10).arcadeCard(24, fill: TiltFuseColors.dailyInk, accent: TiltFuseColors.iris)
            .overlay {
                if finished {
                    result
                } else if chain > 1 {
                    GlossyLabel(language(.combo) + " ×\(chain)", icon: .flame, iconSize: 25)
                        .font(.system(.title3, design: .rounded, weight: .black))
                        .padding(10).arcadeCard(20, fill: TiltFuseColors.cream, accent: TiltFuseColors.gold)
                        .id(chain).transition(reduced ? .identity : .scale)
                }
            }
            .overlay(alignment: .top) {
                if !fragments.isEmpty {
                    SideBurst(sparks: sparks(width: laneWidth, height: h, unit: unit), unit: unit)
                        .id(chain).allowsHitTesting(false)
                }
            }
            .frame(width: width, height: h)
            if finished {
                if !game.won {
                    MenuAction(language(.retry), symbol: "arrow.counterclockwise") { start(i) }
                } else if Puzzle.levels.indices.contains(i+1) && accessible(i+1) {
                    MenuAction(language.nextStage, symbol: "arrow.right") { start(i+1) }
                } else {
                    MenuAction(language(.done), symbol: "checkmark", action: back)
                }
            } else {
                Text(language.puzzleGoal)
                    .font(.system(.subheadline, design: .rounded, weight: .heavy))
                    .lineLimit(2).minimumScaleFactor(0.7).multilineTextAlignment(.center)
                    .frame(height: 48)
            }
        }
        .frame(width: width).frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func queue(_ width: CGFloat, finished: Bool) -> some View {
        let urgent = game.queue.count <= 2 && !finished
        let tileSize = min(30, (width - 107)/CGFloat(max(6, game.queue.count)))
        return HStack(spacing: 3) {
            if game.queue.isEmpty {
                GlossyArtImage(finished && game.won ? .check : .star, size: 30)
            } else {
                Text(String(game.queue.count))
                    .font(.system(size: 22, weight: .black, design: .rounded))
                    .foregroundStyle(urgent ? TiltFuseColors.dailyInk : TiltFuseColors.ink)
                    .frame(width: 32, height: 32)
                    .background(urgent ? TiltFuseColors.gold : TiltFuseColors.sky, in: Circle())
                    .accessibilityLabel(language.movesLeft(game.queue.count))
                Image(systemName: "arrow.right").font(.headline.bold())
                ForEach(game.queue.indices, id: \.self) { n in
                    tile(game.queue[n], side: n == 0 ? tileSize + 10 : tileSize)
                }
            }
        }
        .frame(maxWidth: .infinity, minHeight: 48)
        .arcadeCard(18, fill: .white, accent: urgent ? TiltFuseColors.gold : TiltFuseColors.iris)
        .accessibilityElement(children: .combine)
    }

    private var result: some View {
        VStack(spacing: 8) {
            if earned {
                GlossyLabel("+1", icon: .star, iconSize: 52)
                    .font(.system(.largeTitle, design: .rounded, weight: .black))
                    .foregroundStyle(.white)
            }
            GlossyLabel(language(game.won ? .complete : .gameOver), icon: game.won ? .trophy : .refresh, iconSize: 30)
                .font(.system(.title2, design: .rounded, weight: .black))
                .padding(14).arcadeCard(22, fill: TiltFuseColors.cream, accent: TiltFuseColors.gold)
            if game.won, let level, Puzzle.isHard(level + 1) {
                difficultyBadge(language.nextStage + " · " + language(.hard))
                    .padding(.top, 6)
            }
        }
        .transition(reduced ? .identity : .scale(scale: 0.35).combined(with: .opacity))
    }

    private func sparks(width: CGFloat, height: CGFloat, unit: CGFloat) -> [SideBurst.Spark] {
        fragments.map { f in
            let x = 10 + width/2 + CGFloat(f.cell.lane) * (width+6)
            let y = height - 10 - (CGFloat(f.cell.row) + 0.5) * unit
            return SideBurst.Spark(point: CGPoint(x: x, y: y), tint: f.color.sparkTint)
        }
    }

    private func column(_ lane: Int, width: CGFloat, height: CGFloat, unit: CGFloat) -> some View {
        let blocks = chips[lane]
        let space = max(0, height - unit * CGFloat(blocks.count))
        return Button {
            drop(lane)
        } label: {
            ZStack(alignment: .bottom) {
                Image(systemName: "arrow.down").foregroundStyle(.white)
                    .font(.headline.bold()).frame(height: 24).offset(y: 24-height)
                ForEach(Array(blocks.enumerated()), id: \.element.id) { y, chip in
                    let lit = flashing.contains(Puzzle.Cell(lane: lane, row: y))
                    tile(chip.color, side: unit)
                        .brightness(lit ? 0.37 : 0)
                        .shadow(color: lit ? chip.color.sparkTint : .clear, radius: 8)
                        .scaleEffect(lit ? 1.08 : (landing == chip.id ? 0.91 : 1))
                        .offset(y: -CGFloat(y)*unit)
                        .transition(reduced ? .identity : .asymmetric(
                            insertion: .offset(y: -space), removal: .scale(scale: 0.1).combined(with: .opacity)))
                }
            }
            .frame(width: width, height: height, alignment: .bottom)
            .contentShape(Rectangle())
        }
        .buttonStyle(LaneStyle(preview: game.queue.first, theme: collection.theme,
                               symbols: symbols, size: unit, count: blocks.count))
        .disabled(game.finished || animation != nil)
        .accessibilityLabel(String(lane+1) + " " + blocks.reversed().map { language($0.color.title) }.joined(separator: ", "))
    }

    private func drop(_ lane: Int) {
        guard let level, !paused, animation == nil, !game.finished,
              game.columns.indices.contains(lane), let next = game.queue.first else { return }
        var waves: [Puzzle.Wave] = []
        game.drop(lane) { waves.append($0) }
        if game.won {
            let first = !collection.progress.solvedPuzzles.contains(level)
            collection.solvePuzzle(level)
            earned = first && collection.progress.solvedPuzzles.contains(level)
            if earned && level+1 < Puzzle.levels.count { unlocked = level+1 }
        }
        if reduced {
            chips = game.columns.map { $0.map { Chip(color: $0) } }
            audio.interfaceCue(game.won ? .chainWin : (game.finished ? .chainMiss : (waves.isEmpty ? .chainTouch : .chainPop)))
            return
        }
        audio.interfaceCue(.chainFall)
        let chip = Chip(color: next)
        withAnimation(.easeIn(duration: 0.18)) { chips[lane].append(chip) }
        animation = Task { @MainActor [waves] in
            do {
                try await delay(185)
                audio.interfaceCue(.chainTouch)
                landing = chip.id
                SideImpact.hit(0.34)
                try await delay(45)
                withAnimation(.spring(response: 0.18, dampingFraction: 0.52)) { landing = nil }
                for (n, wave) in waves.enumerated() {
                    withAnimation(.easeOut(duration: 0.095)) { flashing = wave.removed }
                    try await delay(110)
                    fragments = wave.removed.map { cell in
                        Fragment(cell: cell, color: chips[cell.lane][cell.row].color)
                    }
                    audio.interfaceCue(n == 0 ? .chainPop : (n == 1 ? .chainRipple : .chainBloom))
                    SideImpact.hit(0.58 + 0.19 * CGFloat(n))
                    withAnimation(.spring(response: 0.26, dampingFraction: 0.70)) {
                        chain = n+1
                        flashing = []
                        for x in chips.indices {
                            chips[x] = chips[x].enumerated().compactMap { y, item in
                                wave.removed.contains(.init(lane: x, row: y)) ? nil : item
                            }
                        }
                    }
                    try await delay(245)
                }
                if game.finished { audio.interfaceCue(game.won ? .chainWin : .chainMiss) }
                withAnimation(.spring(response: 0.36, dampingFraction: 0.61)) {
                    animation = nil
                    chain = 0
                    fragments = []
                }
            } catch { return }
        }
    }

    private func delay(_ ms: Int) async throws {
        try await Task.sleep(for: .milliseconds(ms))
        while paused || phase != .active { try await Task.sleep(for: .milliseconds(60)) }
        try Task.checkCancellation()
    }
}

private struct LaneStyle: ButtonStyle {
    let preview: BlockColor?
    let theme: BlockTheme
    let symbols: Bool
    let size: CGFloat
    let count: Int

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(.white.opacity(configuration.isPressed ? 0.31 : 0.14), in: RoundedRectangle(cornerRadius: 15))
            .overlay(alignment: .bottom) {
                if configuration.isPressed, let preview {
                    Image(uiImage: ArcadeTextures.tileImage(preview, theme: theme, symbols: symbols))
                        .resizable().scaledToFit().frame(width: size, height: size)
                        .opacity(0.56).offset(y: -CGFloat(count)*size)
                }
            }.clipped()
    }
}

extension GameLanguage {
    var nextStage: String {
        localizedArcade("Next level", "Sonraki Bölüm", "Siguiente nivel", "Nächstes Level",
                        "Niveau suivant", "次のレベル", "Próximo nível")
    }
    func movesLeft(_ n: Int) -> String {
        localizedArcade("Moves left: \(n)", "Kalan hamle: \(n)", "Movimientos: \(n)", "Züge: \(n)",
                        "Coups restants: \(n)", "残り手数 \(n)", "Jogadas: \(n)")
    }
}
