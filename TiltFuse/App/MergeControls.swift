import SwiftUI

enum MergeControl: String, CaseIterable {
    case buttons, swipe, both
    static let key = "droprush.merge.controls.v1"

    func title(_ l: GameLanguage) -> String {
        switch self {
        case .buttons: l.localizedArcade("Buttons", "Tuşlar", "Botones", "Tasten", "Boutons", "ボタン", "Botões")
        case .swipe: l.localizedArcade("Swipe", "Kaydırma", "Deslizar", "Wischen", "Glisser", "スワイプ", "Deslizar")
        case .both: l.localizedArcade("Both", "Her ikisi", "Ambos", "Beides", "Les deux", "両方", "Ambos")
        }
    }
}

struct MergeControlSetting: View {
    @AppStorage(MergeControl.key) private var selection: MergeControl = .both
    @Environment(\.gameLanguage) private var language

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            GlossyLabel(language.localizedArcade("Controls", "Kontrol türü", "Controles", "Steuerung", "Commandes", "操作方法", "Controles"),
                        icon: .controls, iconSize: 26)
                .font(.system(.subheadline, design: .rounded, weight: .heavy))
            HStack(spacing: 6) {
                ForEach(MergeControl.allCases, id: \.self) { option in
                    let selected = selection == option
                    Button {
                        selection = option
                        ArcadeFeedback.click()
                    } label: {
                        Text(option.title(language))
                            .font(.system(.subheadline, design: .rounded, weight: .heavy))
                            .lineLimit(2).minimumScaleFactor(0.68)
                            .foregroundStyle(selected ? .white : TiltFuseColors.rushBlue)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .arcadeCard(14, fill: selected ? TiltFuseColors.rushBlue : .white, accent: TiltFuseColors.rushBlue)
                    }
                    .buttonStyle(ArcadePressStyle(cornerRadius: 14))
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
        }
        .padding(12).arcadeCard(20)
    }
}
