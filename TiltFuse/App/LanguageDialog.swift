import SwiftUI

private extension GameLanguage {
    var flag: String {
        switch self {
        case .en: "🇺🇸"
        case .tr: "🇹🇷"
        case .es: "🇪🇸"
        case .de: "🇩🇪"
        case .fr: "🇫🇷"
        case .ja: "🇯🇵"
        case .pt: "🇧🇷"
        }
    }
}

struct LanguageDialog: View {
    @Binding var language: GameLanguage
    let close: () -> Void

    var body: some View {
        RushPage(backTitle: language(.back), onBack: close) {
            VStack(spacing: 8) {
                RushHeader(title: language(.language), symbol: "globe", accent: TiltFuseColors.dailyInk)
                ForEach(GameLanguage.allCases, id: \.self) { option in
                    let selected = option == language
                    Button {
                        ArcadeFeedback.click()
                        language = option
                        close()
                    } label: {
                        HStack(spacing: 12) {
                            Text(option.flag).font(.title2).accessibilityHidden(true)
                            Text(option.nativeName)
                                .font(.system(.headline, design: .rounded, weight: .bold))
                            Spacer()
                            if selected {
                                GlossyArtImage(.check, size: 22, fallbackSymbol: "checkmark.circle.fill")
                                    .accessibilityHidden(true)
                            }
                        }
                        .padding(.horizontal, 15)
                        .frame(minHeight: 48)
                        .foregroundStyle(selected ? Color.white : TiltFuseColors.ink)
                        .background(selected ? TiltFuseColors.rushBlue : TiltFuseColors.sky,
                                    in: RoundedRectangle(cornerRadius: 16))
                    }
                    .buttonStyle(ArcadePressStyle(cornerRadius: 16))
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
            .padding(16)
            .arcadeCard(28, accent: TiltFuseColors.rushBlue)
            .accessibilityAction(.escape) { close() }
        }
        .background(TiltFuseColors.sky.ignoresSafeArea())
        .foregroundStyle(TiltFuseColors.ink)
    }
}
