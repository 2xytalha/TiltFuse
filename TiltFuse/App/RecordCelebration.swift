import SwiftUI

/// A short, one-shot celebration. The label remains on screen afterwards;
/// Reduce Motion receives the same result without the moving decoration.
struct RecordCelebration: View {
    let title: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var revealed = false

    var body: some View {
        ZStack {
            if !reduceMotion {
                ForEach(0..<10, id: \.self) { index in
                    let angle = Double(index) * .pi / 5
                    GlossyArtImage(index.isMultiple(of: 3) ? .star : .sparkles,
                                   size: 14 + CGFloat(index % 3) * 4)
                        .offset(x: revealed ? CGFloat(cos(angle)) * 116 : 0,
                                y: revealed ? CGFloat(sin(angle)) * 34 : 0)
                        .opacity(revealed ? 0 : 0.92)
                        .animation(.easeOut(duration: 0.85).delay(0.12), value: revealed)
                        .accessibilityHidden(true)
                }
            }
            GlossyLabel(title, icon: .trophy, iconSize: 24, spacing: 8)
                .font(.system(.title3, design: .rounded, weight: .black))
                .foregroundStyle(TiltFuseColors.ink)
                .lineLimit(1).minimumScaleFactor(0.68)
                .padding(.vertical, 13).padding(.horizontal, 24)
                .arcadeCard(20, fill: TiltFuseColors.cream, accent: TiltFuseColors.gold)
                .scaleEffect(reduceMotion || revealed ? 1 : 0.72)
                .animation(reduceMotion ? nil : .spring(response: 0.42, dampingFraction: 0.52), value: revealed)
        }
        .frame(maxWidth: .infinity, minHeight: 60)
        .onAppear { revealed = true }
        .accessibilityAddTraits(.isHeader)
    }
}
