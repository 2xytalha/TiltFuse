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
    let close: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var level: Int?
    @State private var game = Puzzle.levels[0]
    @State private var earned = false
    @State private var display: [[BlockColor]]?
    @State private var animation: Task<Void, Never>?

    private func resetAnimation() {
        animation?.cancel()
        animation = nil
        display = nil
    }

    private var current: Int {
        Puzzle.levels.indices.first { !collection.progress.solvedPuzzles.contains($0) } ?? Puzzle.levels.count - 1
    }

    var body: some View {
        VStack(spacing: 6) {
            SideHeader(title: level.map { language(.level, String($0 + 1)) } ?? language.puzzleTitle,
                       asset: "PuzzlePieces") {
                resetAnimation()
                if level != nil { level = nil } else { close() }
            }.padding(.horizontal, 16)
            if let level {
                GeometryReader { geo in
                    let h = max(250, geo.size.height - 240)
                    ScrollView {
                        VStack(spacing: 10) {
                            Text(language.puzzleGoal).font(.subheadline.bold()).multilineTextAlignment(.center)
                            play(level, height: h)
                        }
                        .padding(.horizontal, 16).padding(.vertical, 8)
                    }
                }
            } else {
                levels
            }
        }
        .frame(maxWidth: 540).frame(maxWidth: .infinity)
        .fontDesign(.rounded).foregroundStyle(TiltFuseColors.ink)
        .accessibilityAction(.escape) { if level == nil { close() } else { resetAnimation(); level = nil } }
        .onDisappear { resetAnimation() }
    }

    private func start(_ index: Int) {
        resetAnimation()
        game = Puzzle.levels[index]
        earned = false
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
        return CGPoint(x: width * (0.5 + 0.28 * CGFloat(sin(t))),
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
            .task {
                guard current > 0 else { return }
                await Task.yield()
                reader.scrollTo(current, anchor: .center)
            }
        }
    }

    private func node(_ i: Int) -> some View {
        let solved = collection.progress.solvedPuzzles.contains(i)
        let available = accessible(i)
        let active = !solved && i == current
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
                    .foregroundStyle(.white).shadow(color: TiltFuseColors.ink, radius: 1, y: 2)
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
        .buttonStyle(ArcadePressStyle(cornerRadius: 38)).disabled(!available)
        .accessibilityLabel(language(.level, String(i+1)))
        .accessibilityValue(solved ? language(.complete) : "")
    }

    private func tile(_ color: BlockColor, side: CGFloat) -> some View {
        Image(uiImage: ArcadeTextures.tileImage(color, theme: collection.theme, symbols: symbols))
            .resizable().scaledToFit().frame(width: side, height: side)
            .accessibilityLabel(language(color.title))
    }

    private func play(_ i: Int, height: CGFloat) -> some View {
        VStack(spacing: 12) {
            if game.finished && display == nil {
                Label(game.won ? language(.complete) + (earned ? "  +1 ★" : "") : language(.retry),
                      systemImage: game.won ? "checkmark.seal.fill" : "arrow.counterclockwise")
                    .font(.title3.bold()).frame(minHeight: 46)
            } else {
                HStack(spacing: 1) {
                    Text(String(game.queue.count)).font(.title2.bold())
                    Image(systemName: "arrow.down.circle.fill")
                    ForEach(game.queue.indices, id: \.self) { n in
                        tile(game.queue[n], side: n == 0 ? 44 : 29)
                    }
                }.padding(5).frame(maxWidth: .infinity).arcadeCard().accessibilityElement(children: .combine)
            }
            HStack(alignment: .bottom, spacing: 6) {
                ForEach(game.columns.indices, id: \.self) { lane in
                    column(lane, level: i, height: height)
                }
            }.padding(10).arcadeCard(24, fill: TiltFuseColors.dailyInk, accent: TiltFuseColors.iris)
            if game.won && Puzzle.levels.indices.contains(i+1) && collection.progress.solvedPuzzles.contains(i) {
                MenuAction(language(.level, String(i+2)), symbol: "arrow.right", primary: true) { start(i+1) }
            }
            MenuAction(language(.retry), symbol: "arrow.counterclockwise", primary: !game.won) { start(i) }
        }
    }

    private func column(_ lane: Int, level i: Int, height: CGFloat) -> some View {
        let side = min(76, (height-36)/CGFloat(max(5, (display ?? game.columns).map(\.count).max() ?? 5)))
        let blocks = (display ?? game.columns)[lane]
        return Button {
            guard display == nil, !game.finished else { return }
            ArcadeFeedback.click()
            var frames: [[[BlockColor]]] = []
            let waves = game.drop(lane) { frames.append($0) }
            if !reduced && waves > 0 {
                display = frames.first
                animation = Task { @MainActor [snapshots = frames] in
                    for snapshot in snapshots.dropFirst() {
                        do { try await Task.sleep(for: .milliseconds(170)) } catch { return }
                        guard !Task.isCancelled else { return }
                        display = snapshot
                    }
                    display = nil
                }
            }
            if game.won {

                let first = !collection.progress.solvedPuzzles.contains(i)
                collection.solvePuzzle(i)
                earned = first && collection.progress.solvedPuzzles.contains(i)
                audio.interfaceCue(.star)
            } else if waves > 0 { audio.interfaceCue(.assemble) }
        } label: {
            VStack(spacing: 0) {
                Image(systemName: "arrow.down").foregroundStyle(.white).frame(height: 32)
                ForEach(blocks.indices.reversed(), id: \.self) { row in
                    tile(blocks[row], side: side)
                        .transition(reduced ? .identity : .asymmetric(insertion: .move(edge: .top), removal: .scale.combined(with: .opacity)))
                }
            }
            .frame(maxWidth: .infinity, minHeight: height, alignment: .bottom)
            .background(.white.opacity(0.15), in: RoundedRectangle(cornerRadius: 14))
            .animation(reduced ? nil : .easeOut(duration: 0.19), value: blocks)
        }
        .buttonStyle(.plain).disabled(game.finished || display != nil)
        .accessibilityLabel(String(lane+1) + " " + blocks.reversed().map { language($0.title) }.joined(separator: ", "))
    }
}
