import SwiftUI

enum SideGame: Hashable { case puzzle, fit, merge }

extension GameLanguage {
    var moreGames: String { localizedArcade("More Games", "Diğer Oyunlar", "Más juegos", "Mehr Spiele", "Autres jeux", "ほかのゲーム", "Mais jogos") }
    var rewardsTitle: String { localizedArcade("Rewards", "Ödüller", "Premios", "Belohnungen", "Récompenses", "報酬", "Recompensas") }
    var fitTitle: String { localizedArcade("Block Beat", "Blok Ritmi", "Ritmo de bloques", "Blocktakt", "Rythme de blocs", "ブロックビート", "Ritmo de blocos") }
    var upcoming: String { localizedArcade("Coming soon", "Yakında", "Próximamente", "Demnächst", "À venir", "近日公開", "Em breve") }
    var fitHint: String {
        localizedArcade("Drag a piece to fill rows or columns.", "Parçaları sürükle, satır veya sütunları doldur.",
          "Arrastra piezas para llenar filas o columnas.", "Ziehe Teile in volle Reihen oder Spalten.",
          "Glisse les pièces pour remplir les lignes ou colonnes.", "ピースを置いて縦か横をそろえよう。", "Arraste peças para preencher linhas ou colunas.")
    }
}

struct GamesHub: View {
    @ObservedObject var store: CollectionStore
    let home: () -> Void
    let open: (SideGame) -> Void
    @Environment(\.gameLanguage) private var language
    @AppStorage(BlockFit.bestKey) private var best = 0
    @AppStorage(NumberMerge.bestKey) private var mergeBest = 0

    var body: some View {
        RushPage(backTitle: language(.home), onBack: home) {
            VStack(spacing: 12) {
                RushHeader(title: language.moreGames, symbol: "gamecontroller.fill", accent: TiltFuseColors.mint, asset: "DockGames")
                card(.puzzle, "PuzzlePieces", language.puzzleTitle,
                     language(.level, String(min(Puzzle.levels.count, store.progress.solvedPuzzles.count + 1))),
                     [Color(red: 0.68, green: 0.23, blue: 1), TiltFuseColors.dailyInk])
                card(.fit, "FitTiles", language.fitTitle, language(.highScore) + " " + language.number(Int64(best)),
                     [TiltFuseColors.electric, Color(red: 0.04, green: 0.23, blue: 0.79)])
                card(.merge, "", "2048", language(.highScore) + " " + language.number(Int64(mergeBest)),
                     [TiltFuseColors.rushOrange, Color(red: 0.70, green: 0.26, blue: 0.12)])
                card(nil, "FutureLock", language.upcoming, nil, [TiltFuseColors.sky, TiltFuseColors.iris])
            }
        }
    }

    private func card(_ game: SideGame?, _ asset: String, _ title: String, _ detail: String?, _ colors: [Color]) -> some View {
        Button {
            if let game { ArcadeFeedback.click(); open(game) }
        } label: {
            HStack(spacing: 8) {
                Group {
                    if game == .merge { MergeIcon() }
                    else { Image(asset).resizable().scaledToFit() }
                }.frame(width: 84, height: 84).accessibilityHidden(true)
                VStack(spacing: 8) {
                    Text(title).font(.system(.title, design: .rounded, weight: .black))
                        .foregroundStyle(game == nil ? TiltFuseColors.ink : Color.white)
                        .minimumScaleFactor(0.7)
                    if let detail {
                        GlossyLabel(detail, icon: game == .puzzle ? .star : .trophy, iconSize: 20, spacing: 5)
                            .font(.system(.subheadline, design: .rounded, weight: .black))
                            .foregroundStyle(TiltFuseColors.ink).lineLimit(1).minimumScaleFactor(0.65)
                            .padding(.vertical, 6).padding(.horizontal, 11)
                            .background {
                                Capsule().fill(TiltFuseColors.sky).offset(y: 3)
                                Capsule().fill(LinearGradient(colors: [.white, TiltFuseColors.cream],
                                                              startPoint: .top, endPoint: .bottom))
                                    .overlay(Capsule().strokeBorder(.white, lineWidth: 2))
                            }
                    }
                }.frame(maxWidth: .infinity)
            }
            .padding(10).frame(maxWidth: .infinity, minHeight: 112)
            .background {
                RoundedRectangle(cornerRadius: 30)
                    .fill(LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom))
                    .shadow(color: TiltFuseColors.ink.opacity(0.24), radius: 1, y: 5)
            }
            .arcadeGloss(cornerRadius: 30)
            .overlay(RoundedRectangle(cornerRadius: 30).strokeBorder(.white.opacity(0.8), lineWidth: 3))
        }.buttonStyle(ArcadePressStyle(cornerRadius: 30)).disabled(game == nil)
    }
}
