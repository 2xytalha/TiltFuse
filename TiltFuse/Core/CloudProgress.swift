import Foundation

/// Only game progression is replicated. A remote value must never be able to
/// overwrite an arbitrary preference, a saved game or a Game Center queue.
struct ProgressSnapshot: Codable, Equatable, Sendable {
    private(set) var schema = 2
    private(set) var collection: CollectionProgress
    private(set) var career: CareerProgress
    private(set) var records: [String: Int64]

    init(collection: CollectionProgress, career: CareerProgress, records: [String: Int64]) {
        self.collection = collection
        self.career = career
        self.records = records.filter { Self.isRecord($0.key) && Self.validScore($0.value) }
    }

    private static func validScore(_ value: Int64) -> Bool { value > 0 && value < Int64.max / 4 }

    static func isRecord(_ key: String) -> Bool {
        if key == "tiltfuse.highScore" || key == "tiltfuse.blitz.highScore" { return true }
        let parts = key.split(separator: ".", omittingEmptySubsequences: false)
        return parts.count == 5 && parts[0] == "tiltfuse" && (parts[1] == "daily" || parts[1] == "weekly")
            && parts[2] == "v1" && parts[3].count == 8 && parts[3].utf8.allSatisfy { (48...57).contains($0) }
            && parts[4] == "highScore"
    }

    static func recordValues(_ defaults: UserDefaults = .standard) -> [String: Int64] {
        var result: [String: Int64] = [:]
        for (key, value) in defaults.dictionaryRepresentation() where isRecord(key) {
            if let score = (value as? NSNumber)?.int64Value, validScore(score) { result[key] = score }
        }
        return result
    }

    func applyRecords(_ defaults: UserDefaults = .standard) {
        for (key, score) in records where Self.isRecord(key) && Self.validScore(score) {
            if score > Int64(defaults.integer(forKey: key)) { defaults.set(score, forKey: key) }
        }
    }

    /// Compute again from the original local snapshot after EACH change-tag
    /// conflict. Never feed an unconfirmed purchase into a subsequent attempt.
    func merged(with server: Self?, buying item: Cosmetic? = nil) -> Self {
        var result = self
        if let server {
            // Equipment is device-specific. Keep the server's selection stable
            // to avoid alternating writes between differently styled devices.
            result.collection = server.collection
            result.collection.merge(collection)
            result.career.merge(server.career)
            result.records.merge(server.records, uniquingKeysWith: max)
        }
        if let item { _ = result.collection.purchase(item) }
        result.career.track(CareerCollection(result.collection))
        // Merge career and wallet before awarding a milestone. A single receipt
        // boundary prevents re-awards across devices and across retries.
        while result.collection.awardCareer(level: result.career.summary.level) > 0 {
            result.career.track(CareerCollection(result.collection))
        }
        return result
    }

    static let limit = 850_000

    func encoded() throws -> Data {
        let bytes = try JSONEncoder().encode(self)
        guard bytes.count < Self.limit else { throw CloudFailure.unreadable }
        return bytes
    }

    static func decode(_ bytes: Data) throws -> Self {
        guard bytes.count < limit, let result = try? JSONDecoder().decode(Self.self, from: bytes),
              (1...2).contains(result.schema),
              result.records.allSatisfy({ isRecord($0.key) && validScore($0.value) }) else {
            throw CloudFailure.unreadable
        }
        return result
    }
}

enum CloudFailure: Error { case changedAccount, unavailable, unreadable, conflict, connection }

/// Cosmetic-only deferred spends are capped between confirmed syncs. This is
/// intentionally not an unrestricted replica of the server wallet.
enum DeferredWallet {
    static let limit = 35
    static func permits(cost: Int, spent: Int, balance: Int, linked: Bool) -> Bool {
        linked && (0...limit).contains(spent) && cost > 0 &&
            cost <= limit - spent && cost <= balance
    }
}

/// A device that has joined an account never switches back to local debits
/// simply because it went offline, signed out or paused automatic sync.
enum WalletRoute: Equatable {
    case local, server, paused
    static func route(enabled: Bool, linked: Bool) -> Self {
        enabled ? .server : (linked ? .paused : .local)
    }
}
