import Foundation

enum CloudChecks {
    static func run() {
        let day = Date(timeIntervalSince1970: 1_798_761_600)
        let legacy = Data(#"{"day":20270101,"stars":35,"selected":"jelly","counters":[]}"#.utf8)
        let wallet = CollectionProgress.decode(legacy, date: day)
        precondition(wallet.stars == 35 && wallet.theme == .jelly)
        let endlessKey = GameMode.endless.recordKey()
        let dailyKey = DailyChallenge(date: day).recordKey
        let weeklyKey = WeeklyChallenge(date: day).recordKey
        let starting = ProgressSnapshot(collection: wallet, career: CareerProgress(),
            records: [endlessKey: 900, dailyKey: 500, "tiltfuse.musicVolume": 9])
        precondition(starting.records.count == 2)
        let a = starting.merged(with: nil, buying: .trail(.rainbow))
        let b = starting.merged(with: nil, buying: .field(.ocean))
        precondition(a.collection.balance == 15 && b.collection.balance == 15)
        // Device A commits first. The failed B request must restart using its
        // original unspent snapshot and the winning change tag.
        let retry = starting.merged(with: a, buying: .field(.ocean))
        precondition(!retry.collection.owns(.field(.ocean)) && retry == a)
        precondition(starting.merged(with: a, buying: .trail(.rainbow)) == a)
        precondition(a.merged(with: a) == a)
        // Two independent offline profiles may have spent before linking.
        let imported = a.merged(with: b)
        precondition(imported.collection.balance == 0 && imported.collection.stars == 35)
        precondition(imported.collection.owns(.trail(.rainbow)) && imported.collection.owns(.field(.ocean)))
        precondition(WalletRoute.route(enabled: false, linked: true) == .paused)
        precondition(WalletRoute.route(enabled: true, linked: true) == .server)
        precondition(WalletRoute.route(enabled: false, linked: false) == .local)
        precondition(DeferredWallet.permits(cost: 20, spent: 0, balance: 35, linked: true))
        precondition(!DeferredWallet.permits(cost: 20, spent: 20, balance: 35, linked: true))
        precondition(!DeferredWallet.permits(cost: 35, spent: 0, balance: 34, linked: true))
        precondition(!DeferredWallet.permits(cost: 20, spent: 0, balance: 35, linked: false))
        precondition(!DeferredWallet.permits(cost: 60, spent: 0, balance: 100, linked: true))
        precondition(!DeferredWallet.permits(cost: 20, spent: -1, balance: 35, linked: true))
        print("PASS stale spend rejection, idempotent retries, deferred spending cap and linked-wallet rules")

        var fresh = starting.collection
        fresh.checkIn(date: day)
        fresh.awardWeekly(5)
        var career = CareerProgress()
        let run = career.begin(installation: "test", mode: .blitz)
        career.finish(run, mode: .blitz, score: 12_345, combo: 3, seconds: 120, level: 1,
                      personalBest: true, daily: nil)
        let next = ProgressSnapshot(collection: fresh, career: career,
            records: [endlessKey: 100, weeklyKey: 700, dailyKey: 1_250, "tiltfuse.daily.v1.x.highScore": 999])
        let merged = next.merged(with: a)
        precondition(merged.records == [endlessKey: 900, weeklyKey: 700, dailyKey: 1_250])
        precondition(merged.collection.balance == 16 && merged.collection.owns(Cosmetic.weekly(5)))
        precondition(merged.career.summary.xp >= career.summary.xp && merged.merged(with: next) == merged)
        let bytes = try! merged.encoded()
        let decoded = try! ProgressSnapshot.decode(bytes)
        precondition(decoded == merged)
        var newer = try! JSONSerialization.jsonObject(with: bytes) as! [String: Any]
        newer["schema"] = 3
        let future = try! JSONSerialization.data(withJSONObject: newer)
        precondition((try? ProgressSnapshot.decode(future)) == nil)
        precondition((try? ProgressSnapshot.decode(bytes.dropLast())) == nil)
        precondition((try? ProgressSnapshot.decode(Data(count: ProgressSnapshot.limit))) == nil)
        newer["schema"] = 1
        let originalSchema = try! JSONSerialization.data(withJSONObject: newer)
        precondition((try? ProgressSnapshot.decode(originalSchema)) != nil)
        newer["records"] = ["tiltfuse.soundEffectsEnabled": 1]
        let invalid = try! JSONSerialization.data(withJSONObject: newer)
        precondition((try? ProgressSnapshot.decode(invalid)) == nil)
        let suite = "DropRush.CloudChecks.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(9_999, forKey: endlessKey)
        defaults.set(true, forKey: "tiltfuse.soundEffectsEnabled")
        merged.applyRecords(defaults)
        let read = ProgressSnapshot.recordValues(defaults)
        precondition(read[endlessKey] == 9_999 && read[weeklyKey] == 700 && read[dailyKey] == 1_250)
        precondition(read["tiltfuse.soundEffectsEnabled"] == nil && defaults.bool(forKey: "tiltfuse.soundEffectsEnabled"))
        for language in GameLanguage.allCases {
            precondition(CloudCopy.allCases.allSatisfy { !$0.text(language).isEmpty })
        }
        print("PASS merged records, career, weekly cosmetics, schema rejection, preference isolation, cloud labels")
    }
}
