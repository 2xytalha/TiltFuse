import Foundation

/// An unfinished Endless round. Only game-domain state is persisted; SpriteKit
/// objects, audio, touches, camera effects and wall-clock timestamps are not.
struct EndlessProgress: Codable, Sendable {
    let scoring: RoundScoring
    let health: RoundLives
    let preview: BlockColor
    let recordAtStart: Int64
    let cues: RoundCueSignals
    // Missing in v1.0 saves. A resumed game keeps its own level clock until it ends.
    var accelerated: Bool?
    var earnedStars: Int?
    var career: CareerRound?
    var legacyTiming: Bool { accelerated != true }

    var valid: Bool {
        scoring.validEndlessState && (1...RoundLives.maximum).contains(health.remaining) &&
            recordAtStart >= 0
    }
}

struct SavedBlock: Codable, Sendable {
    let id: BlockID
    let color: BlockColor
    let position: PlayVector
    let velocity: PlayVector
    let rotation: Double
    let spin: Double
    let resting: Bool
    let incomingLevel: Int?
    let contacted: Bool
    let protected: Bool
    let precise: Bool

    var valid: Bool {
        id.rawValue > 0 &&
            [position.x, position.y, velocity.x, velocity.y, rotation, spin]
                .allSatisfy { $0.isFinite && abs($0) < 1_000_000 } &&
            (incomingLevel.map { (1...DifficultyProfile.maximumLevel).contains($0) } ?? true)
    }
}

struct EndlessSave: Codable, Sendable {
    static let currentSchema = 1
    var schema = EndlessSave.currentSchema
    let progress: EndlessProgress
    let clock: PlayClock
    let blocks: [SavedBlock]
    let cadence: SpawnCadence
    let stages: StageSignals
    let bonuses: FlyBySchedule
    let recolorGate: RecolorMatchGate
    let clusterFuse: ClusterFuse
    let rescue: EndlessRescue
    let hazard: CeilingHazard
    let magneticContacts: [ContactEdge: Double]
    let pendingGroups: [[BlockID]]
    let fusing: Set<BlockID>
    let pendingDamage: Bool
    let nextID: UInt64
    let spawnIndex: Int
    let spawnBlockedUntil: Double
    let nextRescueCheck: Double
    let unitsPerVelocity: Double
    let calibrated: Bool
    let preciseID: BlockID?
    let preciseUntil: Double

    var valid: Bool {
        guard schema == Self.currentSchema, progress.valid, clock.validSavedState,
              blocks.count <= 80, blocks.allSatisfy(\.valid),
              nextID < UInt64.max - 1, (0..<4).contains(spawnIndex),
              [spawnBlockedUntil, nextRescueCheck, preciseUntil].allSatisfy({ $0.isFinite && $0 >= 0 }),
              unitsPerVelocity.isFinite, (0.5...250).contains(unitsPerVelocity) else { return false }
        let ids = Set(blocks.map(\.id))
        guard pendingGroups.count <= blocks.count / 3 else { return false }
        let pending = pendingGroups.flatMap { $0 }
        return ids.count == blocks.count && blocks.allSatisfy { $0.id.rawValue <= nextID } &&
            pendingGroups.allSatisfy { $0.count >= 3 } &&
            Set(pending).count == pending.count && Set(pending).isSubset(of: ids) &&
            fusing.isSubset(of: ids) &&
            (preciseID.map { ids.contains($0) } ?? true)
    }
}

/// One atomic file. A failed write leaves the prior checkpoint intact.
struct EndlessSaveStore: Sendable {
    private static let maximumBytes = 1_000_000
    // Keep all instances ordered, including the instance used when a round
    // ends. A queued frame must never recreate a deleted checkpoint.
    private static let io = DispatchQueue(label: "com.talhaates.droprush.endless", qos: .utility)
    private let url: URL
    init(url: URL) { self.url = url }

    static let device: Self? = {
        guard let directory = FileManager.default.urls(for: .applicationSupportDirectory,
                                                        in: .userDomainMask).first else { return nil }
        return Self(url: directory.appendingPathComponent("DropRush", isDirectory: true)
            .appendingPathComponent("endless-v1.json"))
    }()

    func enqueue(_ save: EndlessSave) {
        Self.io.async { _ = writeNow(save) }
    }

    @discardableResult
    func write(_ save: EndlessSave) -> Bool {
        Self.io.sync { writeNow(save) }
    }

    private func writeNow(_ save: EndlessSave) -> Bool {
        guard save.valid else { return false }
        do {
            let encoder = JSONEncoder()
            encoder.nonConformingFloatEncodingStrategy = .convertToString(
                positiveInfinity: "+Inf", negativeInfinity: "-Inf", nan: "NaN")
            let data = try encoder.encode(save)
            guard data.count < Self.maximumBytes else { return false }
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(),
                                                    withIntermediateDirectories: true)
            try data.write(to: url, options: .atomic)
            return true
        } catch { return false }
    }

    func read() -> EndlessSave? { Self.io.sync { readNow() } }

    private func readNow() -> EndlessSave? {
        // Bound the actual read even if a damaged file is much larger than a
        // normal checkpoint. Keep the previous schema and decoding policy.
        guard let handle = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? handle.close() }
        guard let data = try? handle.read(upToCount: Self.maximumBytes),
              data.count < Self.maximumBytes else { return nil }
        let decoder = JSONDecoder()
        decoder.nonConformingFloatDecodingStrategy = .convertFromString(
            positiveInfinity: "+Inf", negativeInfinity: "-Inf", nan: "NaN")
        guard let save = try? decoder.decode(EndlessSave.self, from: data), save.valid else { return nil }
        return save
    }

    func clear() {
        Self.io.sync { _ = try? FileManager.default.removeItem(at: url) }
    }
}
