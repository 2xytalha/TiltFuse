import Combine
import Foundation

@MainActor
final class CareerStore: ObservableObject {
    enum Sync { case local, syncing, ready, pending, differentAccount }

    private static let key = "droprush.career.v1"
    private static let tokenKey = "droprush.career.writer.v1"
    private let installation: String
    @Published private(set) var progress: CareerProgress
    @Published private(set) var summary: CareerSummary
    #if UNSIGNED_PREVIEW
    @Published var previewSummary: CareerSummary?
    #endif
    var displayedSummary: CareerSummary {
        #if UNSIGNED_PREVIEW
        if let previewSummary { return previewSummary }
        #endif
        return summary
    }
    @Published private(set) var earnedXP = 0
    @Published private(set) var unlocked: [CareerBadge] = []
    @Published private(set) var sync: Sync = .local

    private weak var gameCenter: GameCenterService?
    private weak var rewardCollection: CollectionStore?
    private var tracking: AnyCancellable?
    private var pendingUnlocks: Set<String> = []
    private var active = false
    private var duringRound = 0

    init() {
        let defaults = UserDefaults.standard
        let token = defaults.string(forKey: Self.tokenKey) ?? UUID().uuidString
        if defaults.string(forKey: Self.tokenKey) == nil { defaults.set(token, forKey: Self.tokenKey) }
        installation = token
        let saved = defaults.data(forKey: Self.key)
        let decoded = saved.flatMap { try? JSONDecoder().decode(CareerProgress.self, from: $0) }
        if decoded == nil, let saved {
            // Preserve an unreadable local record before adopting new progress.
            defaults.set(saved, forKey: Self.key + ".backup")
        }
        let initial = decoded ?? CareerProgress()
        progress = initial
        summary = initial.summary
    }

    func attach(to service: GameCenterService, collection: CollectionStore) {
        gameCenter = service
        rewardCollection = collection
        service.career = self
        if tracking == nil {
            tracking = collection.$progress
                // A partial block counter never needs a lifetime ledger scan.
                .removeDuplicates { old, next in
                    old.solvedPuzzles == next.solvedPuzzles && old.day == next.day && old.stars == next.stars && old.balance == next.balance &&
                    old.bestStreak == next.bestStreak && old.completedMissions == next.completedMissions &&
                    Cosmetic.weeklyRewards.allSatisfy { old.owns($0) == next.owns($0) }
                }
                .map { CareerCollection($0) }
                .removeDuplicates()
                .sink { [weak self] projection in self?.track(projection) }
        }
        let defaults = UserDefaults.standard
        trackArcade(beat: defaults.integer(forKey: BlockFit.bestKey),
                    merge: defaults.integer(forKey: NumberMerge.bestKey),
                    tile: NumberMerge.restore(defaults.data(forKey: NumberMerge.saveKey))?.highest ?? 0)
        scheduleMilestones()
        service.syncAchievements()
    }

    func trackArcade(beat: Int, merge: Int, tile: Int) {
        var next = progress
        next.trackArcade(beat: beat, merge: merge, tile: tile)
        if save(next, announce: false) { gameCenter?.syncAchievements() }
    }

    func begin(mode: GameMode) -> CareerRound {
        active = true
        duringRound = 0
        earnedXP = 0
        unlocked.removeAll()
        return progress.begin(installation: installation, mode: mode)
    }

    func abandon() {
        guard active else { return }
        active = false
        if duringRound > 0 { gameCenter?.syncAchievements() }
        duringRound = 0
    }

    private func track(_ projection: CareerCollection) {
        var next = progress
        next.track(projection)
        let previous = summary.xp
        guard save(next, announce: true) else { return }
        if active {
            duringRound += max(0, summary.xp - previous)
        } else {
            gameCenter?.syncAchievements()
        }
    }

    func finish(_ run: CareerRound, mode: GameMode, score: Int64, combo: Int, seconds: Int, level: Int,
                personalBest: Bool, daily: DailyResult?, collection: CollectionProgress) {
        let previous = summary.xp
        var next = progress
        next.track(CareerCollection(collection))
        _ = next.finish(run, mode: mode, score: score, combo: combo, seconds: seconds,
                        level: level, personalBest: personalBest, daily: daily)
        _ = save(next, announce: true)
        earnedXP = duringRound + max(0, summary.xp - previous)
        active = false
        duringRound = 0
        unlocked = CareerBadge.allCases.filter { pendingUnlocks.contains($0.id) }
        pendingUnlocks.removeAll()
        gameCenter?.syncAchievements()
    }

    func merge(_ other: CareerProgress) {
        var next = progress
        next.merge(other)
        if save(next, announce: false) { gameCenter?.syncAchievements() }
    }

    func restoreAchievements(_ reported: [String: Int]) {
        var next = progress
        next.restoreAchievements(reported)
        _ = save(next, announce: false)
    }

    func setSync(_ value: Sync) {
        if sync != value { sync = value }
    }

    func retry() { gameCenter?.refresh() }

    private func save(_ next: CareerProgress, announce: Bool) -> Bool {
        guard next != progress, let data = try? JSONEncoder().encode(next) else { return false }
        UserDefaults.standard.set(data, forKey: Self.key)
        let newSummary = next.summary
        if announce { pendingUnlocks.formUnion(newSummary.earned.subtracting(summary.earned)) }
        summary = newSummary
        progress = next
        scheduleMilestones()
        return true
    }

    private func scheduleMilestones() {
        guard let collection = rewardCollection,
              summary.milestoneStars > collection.progress.careerRewardStars else { return }
        // Collection publishes synchronously before setting its new value.
        // Do not mutate it recursively from the Combine tracking callback.
        Task { @MainActor [weak self] in
            guard let self else { return }
            _ = self.rewardCollection?.awardCareer(level: self.summary.level)
        }
    }
}
