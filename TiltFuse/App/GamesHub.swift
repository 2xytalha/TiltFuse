import SwiftUI

enum SideGame: Hashable { case puzzle, fit }

extension GameLanguage {
    var moreGames: String { localizedArcade("More Games", "Diğer Oyunlar", "Más juegos", "Mehr Spiele", "Autres jeux", "ほかのゲーム", "Mais jogos") }
    var rewardsTitle: String { localizedArcade("Rewards", "Ödüller", "Premios", "Belohnungen", "Récompenses", "報酬", "Recompensas") }
    var fitTitle: String { localizedArcade("Block Fit", "Blok Diz", "Encaja", "Blockspiel", "Bloc à bloc", "ブロックフィット", "Encaixe") }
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

    var body: some View {
        RushPage(backTitle: language(.home), onBack: home) {
            VStack(spacing: 16) {
                RushHeader(title: language.moreGames, symbol: "gamecontroller.fill", accent: TiltFuseColors.mint, asset: "DockGames")
                card(.puzzle, "PuzzlePieces", language.puzzleTitle,
                     language(.level, String(min(Puzzle.levels.count, store.progress.solvedPuzzles.count + 1))),
                     [Color(red: 0.68, green: 0.23, blue: 1), TiltFuseColors.dailyInk])
                card(.fit, "FitTiles", language.fitTitle, language(.highScore) + " " + language.number(Int64(best)),
                     [TiltFuseColors.electric, Color(red: 0.04, green: 0.23, blue: 0.79)])
                card(nil, "FutureLock", language.upcoming, nil, [TiltFuseColors.sky, TiltFuseColors.iris])
            }
        }
    }

    private func card(_ game: SideGame?, _ asset: String, _ title: String, _ detail: String?, _ colors: [Color]) -> some View {
        Button {
            if let game { ArcadeFeedback.click(); open(game) }
        } label: {
            HStack(spacing: 8) {
                Image(asset).resizable().scaledToFit().frame(width: 94, height: 94)
                VStack(spacing: 8) {
                    Text(title).font(.system(.title, design: .rounded, weight: .black))
                        .foregroundStyle(game == nil ? TiltFuseColors.ink : Color.white)
                        .shadow(color: .black.opacity(0.2), radius: 1, y: 2)
                        .minimumScaleFactor(0.7)
                    if let detail {
                        GlossyLabel(detail, icon: game == .fit ? .trophy : .star, iconSize: 20, spacing: 5)
                            .font(.system(.subheadline, design: .rounded, weight: .black))
                            .foregroundStyle(TiltFuseColors.ink).lineLimit(1).minimumScaleFactor(0.65)
                            .shadow(color: .clear, radius: 0)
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
            .padding(14).frame(maxWidth: .infinity, minHeight: 134)
            .background(LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom), in: RoundedRectangle(cornerRadius: 30))
            .arcadeGloss(cornerRadius: 30)
            .overlay(RoundedRectangle(cornerRadius: 30).strokeBorder(.white.opacity(0.8), lineWidth: 3))
            .shadow(color: TiltFuseColors.ink.opacity(0.24), radius: 1, y: 5)
        }.buttonStyle(ArcadePressStyle(cornerRadius: 30)).disabled(game == nil)
    }
}

struct SideHeader: View {
    let title: String
    let asset: String
    let back: () -> Void
    @Environment(\.gameLanguage) private var language

    var body: some View {
        HStack {
            Button(action: back) {
                GlossyArtImage(.back, size: 32).frame(width: 46, height: 46).arcadeCard()
            }.accessibilityLabel(language(.back))
            Spacer()
            Text(title).font(.system(.title, design: .rounded, weight: .black))
                .minimumScaleFactor(0.68).lineLimit(1)
            Spacer()
            Image(asset).resizable().scaledToFit().frame(width: 56, height: 54)
        }.foregroundStyle(TiltFuseColors.ink)
    }
}
