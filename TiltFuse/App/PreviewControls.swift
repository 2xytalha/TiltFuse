#if UNSIGNED_PREVIEW
import SwiftUI

@MainActor
struct PreviewControls: View {
    let audio: AudioManager
    @Environment(\.gameLanguage) private var language
    @ObservedObject var menu: MenuUXStore
    @ObservedObject var collection: CollectionStore
    @ObservedObject var career: CareerStore
    @State private var xp = 0
    @State private var badges = 0
    @State private var stars = 0
    @State private var tier = 0
    @State private var selection: [CosmeticCategory: Cosmetic] = [:]

    private var tr: Bool { language == .tr }

    var body: some View {
        DisclosureGroup(menu.previewUnlocked ? "Debug • ON" : "Debug") {
            VStack(spacing: 14) {
                Text(tr ? "Önizleme değerleri kaydedilmez. Oynadığın turlar normal şekilde işlenir." :
                     "Preview values are temporary. Played rounds still count normally.")
                    .font(.footnote)
                Stepper(language(.level, String(CareerSummary.level(for: xp))), value: Binding(
                    get: { CareerSummary.level(for: xp) }, set: { xp = CareerSummary.threshold($0) }
                ), in: 1...100)
                HStack {
                    Text("XP")
                    TextField("XP", value: $xp, format: .number)
                        .keyboardType(.numberPad).textFieldStyle(.roundedBorder)
                    GlossyArtImage(.star, size: 20)
                    TextField("Stars", value: $stars, format: .number)
                        .keyboardType(.numberPad).textFieldStyle(.roundedBorder)
                }
                Stepper("\(CareerCopy.achievements.text(language)) · \(badges)", value: $badges,
                        in: 0...CareerBadge.allCases.count)
                Picker(WeeklyCopy.short.text(language), selection: $tier) {
                    Text("—").tag(0)
                    ForEach(WeeklyTier.allCases, id: \.rawValue) { value in
                        Text(value.copy.text(language)).tag(value.rawValue)
                    }
                }.pickerStyle(.segmented)
                ForEach(CosmeticCategory.allCases, id: \.self) { category in
                    HStack {
                        Text(category.name(language))
                        Spacer()
                        Picker(category.name(language), selection: Binding(
                            get: { selection[category] ?? collection.wearing(category) },
                            set: { selection[category] = $0 }
                        )) {
                            ForEach(category.items, id: \.self) { item in
                                Text(item.name(language)).tag(item)
                            }
                        }.labelsHidden()
                    }
                }
                MenuAction(tr ? "Tümünü aç ve uygula" : "Unlock all and apply", symbol: "checkmark") {
                    xp = min(max(0, xp), CareerSummary.threshold(100))
                    stars = min(max(0, stars), 999999)
                    collection.previewUnlocked = true
                    menu.previewUnlocked = true
                    collection.previewStars = stars
                    collection.previewTier = tier
                    career.previewSummary = .preview(xp: xp, badges: badges)
                    for item in selection.values { collection.equip(item) }
                    audio.audition(collection)
                }
                MenuAction(tr ? "Önizlemeyi kapat" : "Reset preview", symbol: "arrow.clockwise", primary: false) {
                    menu.previewUnlocked = false
                    collection.previewUnlocked = false
                    audio.select(collection.progress)
                    collection.previewStars = nil
                    collection.previewTier = nil
                    career.previewSummary = nil
                    loadValues()
                }
            }
            .font(.system(.subheadline, design: .rounded, weight: .bold))
            .padding(.top, 12)
        }
        .onAppear { loadValues() }
        .padding(14).arcadeCard()
    }

    private func loadValues() {
        xp = career.displayedSummary.xp
        badges = career.displayedSummary.earned.count
        stars = collection.previewStars ?? collection.progress.balance
        tier = collection.previewTier ?? collection.progress.weeklyTier(for: WeeklyChallenge(date: .now))?.rawValue ?? 0
        selection = [:]
    }
}
#endif
