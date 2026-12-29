import SwiftUI

extension GameLanguage {
    var puzzleTitle: String {
        localizedArcade("Puzzles", "Bulmaca", "Puzles", "Rätsel", "Puzzles", "パズル", "Quebra-cabeças")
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
    @Environment(\.dismiss) private var dismiss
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

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                HStack {
                    Button {
                        if level == nil { dismiss() } else { resetAnimation(); level = nil }
                    } label: {
                        Image(systemName: level == nil ? "xmark" : "chevron.left")
                            .frame(width: 44, height: 44).arcadeCard()
                    }.accessibilityLabel(language(.back))
                    Spacer()
                    Text(level.map { language(.level, String($0 + 1)) } ?? language.puzzleTitle)
                        .font(.title2.bold())
                    Spacer()
                    Label(String(collection.progress.balance), systemImage: "star.fill")
                }
                Text(language.puzzleGoal).multilineTextAlignment(.center).font(.headline)
                if let level { play(level) } else { levels }
            }
            .fontDesign(.rounded).foregroundStyle(TiltFuseColors.ink)
            .frame(maxWidth: 470).padding().frame(maxWidth: .infinity)
        }
        .background(LinearGradient(colors: [.white, TiltFuseColors.sky], startPoint: .top, endPoint: .bottom))
        .preferredColorScheme(.light)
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

    private var levels: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 74), spacing: 12)], spacing: 14) {
            ForEach(Puzzle.levels.indices, id: \.self) { i in
                let solved = collection.progress.solvedPuzzles
                let locked = !accessible(i)
                Button { start(i) } label: {
                    VStack {
                        Text(String(i + 1)).font(.title2.weight(.black))
                        Image(systemName: locked ? "lock.fill" : solved.contains(i) ? "star.fill" : "play.fill")
                            .foregroundStyle(solved.contains(i) ? Color.orange : TiltFuseColors.dailyInk)
                    }
                    .frame(maxWidth: .infinity, minHeight: 76)
                    .arcadeCard(18, fill: .white, accent: locked ? .gray : TiltFuseColors.iris)
                }
                .disabled(locked).opacity(locked ? 0.6 : 1)
                .accessibilityLabel(language(.level, String(i + 1)))
                .accessibilityValue(solved.contains(i) ? language(.complete) : "")
            }
        }
    }

    private func tile(_ color: BlockColor, side: CGFloat) -> some View {
        Image(uiImage: ArcadeTextures.tileImage(color, theme: collection.theme, symbols: symbols))
            .resizable().scaledToFit().frame(width: side, height: side)
            .accessibilityLabel(language(color.title))
    }

    private func play(_ i: Int) -> some View {
        VStack(spacing: 12) {
            if game.finished {
                Label(game.won ? language(.complete) + (earned ? "  +1 ★" : "") : language(.retry),
                      systemImage: game.won ? "checkmark.seal.fill" : "arrow.counterclockwise")
                    .font(.title3.bold()).frame(minHeight: 46)
            } else {
                HStack(spacing: 1) {
                    Text(String(game.queue.count)).bold()
                    Image(systemName: "arrow.down.circle.fill")
                    ForEach(game.queue.indices, id: \.self) { n in
                        tile(game.queue[n], side: n == 0 ? 44 : 29)
                    }
                }.accessibilityElement(children: .combine)
            }
            HStack(alignment: .bottom, spacing: 6) {
                ForEach(game.columns.indices, id: \.self) { lane in
                    column(lane, level: i)
                }
            }.padding(10).arcadeCard(24, fill: TiltFuseColors.dailyInk, accent: TiltFuseColors.iris)
            if game.won && Puzzle.levels.indices.contains(i+1) && accessible(i+1) {
                MenuAction(language(.level, String(i+2)), symbol: "arrow.right", primary: true) { start(i+1) }
            }
            MenuAction(language(.retry), symbol: "arrow.counterclockwise", primary: !game.won) { start(i) }
        }
    }

    private func column(_ lane: Int, level i: Int) -> some View {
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
                    tile(blocks[row], side: 48)
                        .transition(reduced ? .identity : .asymmetric(insertion: .move(edge: .top), removal: .scale.combined(with: .opacity)))
                }
            }
            .frame(maxWidth: 84, minHeight: 232, alignment: .bottom)
            .background(.white.opacity(0.15), in: RoundedRectangle(cornerRadius: 14))
            .animation(reduced ? nil : .easeOut(duration: 0.19), value: blocks)
        }
        .buttonStyle(.plain).disabled(game.finished || display != nil)
        .accessibilityLabel(String(lane+1) + " " + blocks.reversed().map { language($0.title) }.joined(separator: ", "))
    }
}
