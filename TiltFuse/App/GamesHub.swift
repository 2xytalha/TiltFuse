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
    func toggleText(_ on: Bool) -> String {
        on ? localizedArcade("On","Açık","Sí","An","Oui","オン","Sim") : localizedArcade("Off","Kapalı","No","Aus","Non","オフ","Não")
    }
}

struct SymbolControl: View {
    @Binding var enabled: Bool
    let theme: BlockTheme
    @Environment(\.gameLanguage) private var language

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                Image("ColorMarks").resizable().scaledToFit().frame(width: 44, height: 44)
                Text(language(.colorSymbols)).font(.headline.weight(.heavy)).fixedSize(horizontal: false, vertical: true)
                Spacer()
            }
            HStack(spacing: 5) {
                ForEach([false, true], id: \.self) { on in
                    Button {
                        ArcadeFeedback.click()
                        enabled = on
                    } label: {
                        Text(language.toggleText(on)).font(.headline.bold())
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .foregroundStyle(on == enabled ? Color.white : TiltFuseColors.ink)
                            .background {
                                if on == enabled {
                                    RoundedRectangle(cornerRadius: 16).fill(TiltFuseColors.endlessMenu).arcadeGloss(cornerRadius: 16)
                                }
                            }
                    }.buttonStyle(.plain).accessibilityAddTraits(on == enabled ? .isSelected : [])
                }
            }.padding(4).arcadeCard(20, fill: TiltFuseColors.cream, accent: TiltFuseColors.electric)
            HStack {
                ForEach([BlockColor.coral, .mint, .violet, .honey, .blue], id: \.self) { color in
                    Image(uiImage: ArcadeTextures.tileImage(color, theme: theme, symbols: enabled))
                        .resizable().scaledToFit().frame(maxWidth: 44, maxHeight: 44)
                }
            }.accessibilityHidden(true)
        }.padding(14).arcadeCard(20, fill: .white, accent: TiltFuseColors.rushBlue)
    }
}

struct GamesHub: View {
    @ObservedObject var store: CollectionStore
    let open: (SideGame) -> Void
    @Environment(\.gameLanguage) private var language
    @AppStorage(BlockFit.bestKey) private var best = 0

    var body: some View {
        RushPage() {
            VStack(spacing: 16) {
                RushHeader(title: language.moreGames, symbol: "gamecontroller.fill", accent: TiltFuseColors.mint, asset: "DockGames")
                card(.puzzle, "PuzzlePieces", language.puzzleTitle,
                     language(.level, String(min(Puzzle.levels.count, store.progress.solvedPuzzles.count + 1))),
                     [Color(red: 0.68, green: 0.23, blue: 1), TiltFuseColors.dailyInk])
                card(.fit, "FitTiles", language.fitTitle, best > 0 ? language(.highScore) + "  " + String(best) : nil,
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
                Image(asset).resizable().scaledToFit().frame(maxWidth: 108, maxHeight: 102)
                VStack(spacing: 8) {
                    Text(title).font(.system(.title, design: .rounded, weight: .black))
                        .foregroundStyle(game == nil ? TiltFuseColors.ink : Color.white)
                        .shadow(color: .black.opacity(0.2), radius: 1, y: 2)
                        .minimumScaleFactor(0.7)
                    if let detail {
                        Text(detail).font(.headline.bold()).foregroundStyle(TiltFuseColors.ink)
                            .padding(.vertical, 5).padding(.horizontal, 14).background(.white, in: Capsule())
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
