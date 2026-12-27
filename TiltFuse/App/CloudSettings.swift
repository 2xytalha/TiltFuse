import SwiftUI

struct CloudSettings: View {
    @Environment(\.gameLanguage) private var language
    @ObservedObject var cloud: ProgressCloud
    let close: () -> Void

    var body: some View {
        RushPage(backTitle: language(.back), onBack: close) {
            VStack(spacing: 14) {
                RushHeader(title: CloudCopy.title.text(language), symbol: "icloud.fill", accent: TiltFuseColors.rushBlue)
                VStack(alignment: .leading, spacing: 14) {
                    Toggle(CloudCopy.title.text(language), isOn: Binding(
                        get: { cloud.enabled },
                        set: { enabled in cloud.setEnabled(enabled) }
                    ))
                        .font(.system(.headline, design: .rounded, weight: .heavy))
                        .tint(TiltFuseColors.mint).disabled(cloud.busy)
                    Text(CloudCopy.detail.text(language))
                    GlossyLabel(CloudCopy.spend.text(language), icon: .star, iconSize: 16)
                        .foregroundStyle(TiltFuseColors.mutedInk)
                }
                .font(.system(.subheadline, design: .rounded, weight: .medium))
                .fixedSize(horizontal: false, vertical: true)
                .padding(18).arcadeCard()
                HStack(spacing: 9) {
                    if cloud.busy { ProgressView() }
                    Text(cloud.status.text(language))
                    if cloud.status == .synced, let date = cloud.lastSync {
                        Text(date, style: .time).monospacedDigit()
                    }
                }
                .font(.system(.subheadline, design: .rounded, weight: .bold))
                .multilineTextAlignment(.center)
                if cloud.enabled {
                    MenuAction(CloudCopy.sync.text(language), symbol: "arrow.triangle.2.circlepath") { cloud.refresh() }
                        .disabled(cloud.busy)
                }
            }
        }
    }
}
