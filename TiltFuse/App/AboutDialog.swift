import SafariServices
import SwiftUI

struct AboutDialog: View {
    @Environment(\.gameLanguage) private var language
    @Environment(\.openURL) private var openURL
    @State private var browsingGitHub = false
    let close: () -> Void

    private var version: String {
        let info = Bundle.main.infoDictionary
        let release = info?["CFBundleShortVersionString"] as? String ?? "—"
        let build = info?["CFBundleVersion"] as? String ?? "—"
        return language(.versionBuild, release, build)
    }

    var body: some View {
        RushPage {
            VStack(spacing: 12) {
                HStack {
                    Text(language(.about))
                        .font(.system(.title2, design: .rounded, weight: .black))
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    Button {
                        ArcadeFeedback.click()
                        close()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.headline)
                            .frame(width: 44, height: 44)
                            .background(TiltFuseColors.rose, in: Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(language(.close))
                }

                VStack(spacing: 6) {
                    Text(language(.developer))
                        .font(.system(.subheadline, design: .rounded, weight: .bold))
                        .foregroundStyle(TiltFuseColors.dailyInk)
                    Text("Talha Ateş")
                        .font(.system(.title, design: .rounded, weight: .black))
                }
                .padding(.vertical, 18)
                .frame(maxWidth: .infinity)
                .arcadeCard(20, fill: TiltFuseColors.iris, accent: TiltFuseColors.dailyInk)
                .accessibilityElement(children: .combine)

                profile("GitHub", handle: "@2xytalha", icon: "chevron.left.forwardslash.chevron.right",
                        color: TiltFuseColors.rushBlue, fill: TiltFuseColors.sky) {
                    browsingGitHub = true
                }
                profile("X (Twitter)", handle: "@_talhates_", icon: "at",
                        color: TiltFuseColors.mint, fill: TiltFuseColors.mintWash) {
                    if let url = URL(string: "https://x.com/_talhates_") { openURL(url) }
                }

                Text(version)
                    .font(.system(.footnote, design: .rounded, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(TiltFuseColors.mutedInk)
                    .padding(.vertical, 6)
            }
            .padding(18)
            .arcadeCard(28, accent: TiltFuseColors.rushBlue)
            .accessibilityAction(.escape) { close() }
        }
        .background(TiltFuseColors.sky.ignoresSafeArea())
        .foregroundStyle(TiltFuseColors.ink)
        .fullScreenCover(isPresented: $browsingGitHub) {
            GitHubBrowser().ignoresSafeArea()
        }
    }

    private func profile(_ name: String, handle: String, icon: String, color: Color,
                         fill: Color, action: @escaping () -> Void) -> some View {
        Button {
            ArcadeFeedback.click()
            action()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(width: 38, height: 38)
                    .background(color, in: RoundedRectangle(cornerRadius: 13))
                VStack(alignment: .leading, spacing: 2) {
                    Text(name).font(.system(.headline, design: .rounded, weight: .heavy))
                    Text(handle).font(.system(.subheadline, design: .rounded, weight: .semibold))
                        .foregroundStyle(color)
                }
                Spacer(minLength: 2)
                Image(systemName: "arrow.up.right").foregroundStyle(color)
            }
            .padding(14)
            .arcadeCard(18, fill: fill, accent: color)
        }
        .buttonStyle(ArcadePressStyle(cornerRadius: 18))
        .accessibilityAddTraits(.isLink)
    }
}

private struct GitHubBrowser: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> SFSafariViewController {
        SFSafariViewController(url: URL(string: "https://github.com/2xytalha")!)
    }

    func updateUIViewController(_ controller: SFSafariViewController, context: Context) {}
}
