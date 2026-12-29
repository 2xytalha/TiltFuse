import SwiftUI

struct FitView: View {
    @ObservedObject var store: CollectionStore
    let audio: AudioManager
    let close: () -> Void
    @Environment(\.gameLanguage) private var language
    @Environment(\.accessibilityReduceMotion) private var reduced
    @AppStorage(BlockFit.bestKey) private var best = 0
    @State private var game = BlockFit.restore(UserDefaults.standard.data(forKey: BlockFit.saveKey))
        ?? BlockFit(seed: UInt64.random(in: 1...UInt64.max))
    @State private var slot = 0
    @State private var boardFrame: CGRect = .zero
    @GestureState private var drag: Drag?
    @State private var lastGain = 0

    private struct Drag: Equatable {
        let index: Int
        let point: CGPoint
    }

    var body: some View {
        GeometryReader { geo in
            let side = min(500, max(232, min(geo.size.width - 34, geo.size.height - 304)))
            ScrollView {
                VStack(spacing: 15) {
                    SideHeader(title: language.fitTitle, asset: "FitTiles", back: close)
                    HStack(spacing: 12) {
                        stat(language(.score), game.score)
                        stat(language(.highScore), best)
                    }
                    if !game.over {
                        Text(lastGain > 0 ? "+\(lastGain)  ·  " + language(.combo) + " ×\(game.combo)" : language.fitHint)
                            .font(.subheadline.bold()).multilineTextAlignment(.center)
                    }
                    grid(side)
                    if game.over {
                        Text(language(.gameOver)).font(.title.bold())
                        MenuAction(language(.retry), symbol: "arrow.clockwise", primary: true) {
                            game = BlockFit(seed: UInt64.random(in: 1...UInt64.max))
                            lastGain = 0
                            slot = 0
                            save()
                        }
                    } else { tray(side) }
                }
                .padding(.horizontal, 12).padding(.vertical, 6)
                .frame(maxWidth: 550, minHeight: geo.size.height)
                .frame(maxWidth: .infinity)
                .fontDesign(.rounded).foregroundStyle(TiltFuseColors.ink)
            }
            .scrollDisabled(drag != nil)
            .overlay(alignment: .topLeading) {
                if let drag, let piece = game.rack[drag.index] {
                    shape(piece, unit: side/8)
                        .position(x: drag.point.x, y: drag.point.y - side/7)
                        .opacity(0.88).allowsHitTesting(false)
                }
            }
            .coordinateSpace(name: "fit")
        }
        .onAppear { slot = game.rack.firstIndex(where: { $0 != nil }) ?? 0 }
        .accessibilityAction(.escape) { close() }
    }

    private func stat(_ title: String, _ value: Int) -> some View {
        VStack(spacing: 2) {
            Text(title).font(.caption.bold())
            Text(language.number(Int64(value))).font(.title2.bold()).monospacedDigit()
        }.padding(6).frame(maxWidth: .infinity).arcadeCard()
    }

    private func origin(_ input: Drag) -> Int? {
        guard let piece = game.rack[input.index], boardFrame.width > 0 else { return nil }
        let unit = boardFrame.width / 8
        let x = Int(((input.point.x - boardFrame.minX)/unit - CGFloat(piece.width)/2).rounded())
        let y = Int(((input.point.y - boardFrame.minY - boardFrame.width/7)/unit - CGFloat(piece.height)/2).rounded())
        guard (0..<8).contains(x), (0..<8).contains(y) else { return nil }
        return y * 8 + x
    }

    private func grid(_ side: CGFloat) -> some View {
        let unit = side / 8
        let target = drag.flatMap { origin($0) }
        let highlighted = target.flatMap { game.targets(drag?.index ?? slot, at: $0) } ?? []
        return VStack(spacing: 0) {
            ForEach(0..<8, id: \.self) { y in
                HStack(spacing: 0) {
                    ForEach(0..<8, id: \.self) { x in
                        cell(y*8+x, unit, highlighted.contains(y*8+x))
                    }
                }
            }
        }
        .background(GeometryReader { proxy in
            Color.clear.onChange(of: proxy.frame(in: .named("fit")), initial: true) { _, frame in boardFrame = frame }
        })
        .padding(6).arcadeCard(22, fill: Color(red: 0.04, green: 0.13, blue: 0.36), accent: TiltFuseColors.electric)
        .animation(reduced ? nil : .easeOut(duration: 0.16), value: game.board)
    }

    private func cell(_ index: Int, _ unit: CGFloat, _ lit: Bool) -> some View {
        Button { commit(slot, index) } label: {
            ZStack {
                RoundedRectangle(cornerRadius: unit * 0.18)
                    .fill(lit ? TiltFuseColors.mint : Color.white.opacity(0.11)).padding(1)
                if let color = game.board[index] {
                    ThemedBlockFace(color: color, theme: store.theme).transition(.scale)
                }
            }.frame(width: unit, height: unit)
        }.buttonStyle(.plain)
            .accessibilityLabel("\(index / 8 + 1), \(index % 8 + 1)")
            .accessibilityValue(game.board[index].map { language($0.title) } ?? "—")
    }

    private func shape(_ piece: BlockFit.Piece, unit: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(piece.cells, id: \.self) { cell in
                ThemedBlockFace(color: piece.color, theme: store.theme)
                    .frame(width: unit, height: unit)
                    .offset(x: CGFloat(cell % 8)*unit, y: CGFloat(cell / 8)*unit)
            }
        }.frame(width: CGFloat(piece.width)*unit, height: CGFloat(piece.height)*unit, alignment: .topLeading)
    }

    private func tray(_ side: CGFloat) -> some View {
        HStack(spacing: 4) {
            ForEach(0..<3, id: \.self) { index in
                traySlot(index, side)
            }
        }.padding(7).arcadeCard(22, fill: TiltFuseColors.cream, accent: TiltFuseColors.gold)
    }

    private func traySlot(_ index: Int, _ side: CGFloat) -> some View {
        let width = (side-24)/3
        return ZStack {
            RoundedRectangle(cornerRadius: 16).fill(.white.opacity(0.6))
            if let piece = game.rack[index] {
                shape(piece, unit: min(32, (width-8)/CGFloat(max(piece.width, piece.height))))
                    .opacity(drag?.index == index ? 0.25 : 1)
            }
        }
        .frame(width: width, height: width)
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(slot == index ? TiltFuseColors.electric : .clear, lineWidth: 2))
        .contentShape(Rectangle())
        .onTapGesture { if game.rack[index] != nil { slot = index } }
        .highPriorityGesture(DragGesture(minimumDistance: 4, coordinateSpace: .named("fit"))
            .updating($drag) { value, state, _ in
                if game.rack[index] != nil { state = Drag(index: index, point: value.location) }
            }.onEnded { value in
                if let at = origin(Drag(index: index, point: value.location)) { commit(index, at) }
            })
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(language.fitTitle + " \(index+1)")
        .accessibilityValue(game.rack[index].map { "\($0.width) × \($0.height), " + language($0.color.title) } ?? "")
        .accessibilityHidden(game.rack[index] == nil)
        .accessibilityAddTraits(slot == index ? [.isButton, .isSelected] : .isButton)
        .accessibilityAction { slot = index }
    }

    private func commit(_ index: Int, _ at: Int) {
        let old = game.score
        guard let lines = game.place(index, at: at) else { return }
        lastGain = lines > 0 ? game.score - old : 0
        best = max(best, game.score)
        slot = game.rack.firstIndex(where: { $0 != nil }) ?? 0
        ArcadeFeedback.click()
        if lines > 0 { audio.interfaceCue(lines > 1 ? .star : .assemble) }
        save()
    }

    private func save() {
        if let data = try? JSONEncoder().encode(game) {
            UserDefaults.standard.set(data, forKey: BlockFit.saveKey)
        }
    }
}
