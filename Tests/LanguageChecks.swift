import Foundation

enum LanguageChecks {
    static func run() {
        precondition(GameLanguage.allCases.count == 7)
        precondition(GameLanguage.preferred(["pt-BR"]) == .pt)
        precondition(GameLanguage.preferred(["zh-Hant", "es_MX"]) == .es)
        precondition(GameLanguage.preferred(["ar"]) == .en)
        precondition(GameLanguage.tr.caps(.danger) == "TEHLİKE")
        precondition(GameLanguage.tr(.daily) == "Günlük Meydan Okuma")
        precondition(GameLanguage.tr(.themeWon, GameLanguage.tr(.themeAurora)) == "Aurora açıldı")
        let day = DailyChallenge(date: Date(timeIntervalSince1970: 1_797_552_000))
        let result = DailyResult(challenge: day, score: 34_500, bestCombo: 7, drops: 100, outcome: .complete)
        for language in GameLanguage.allCases {
            precondition(GameLanguage(rawValue: language.rawValue) == language)
            precondition(Set(GameMode.allCases.map { language($0.recordLabel) }).count == 3)
            for key in GameText.allCases {
                let text = language(key)
                precondition(!text.isEmpty)
                for token in ["{0}", "{1}"] {
                    precondition(text.contains(token) == GameLanguage.en(key).contains(token))
                }
                let filled = language(key, "1", "2")
                precondition(!filled.contains("{") && !filled.contains("}"))
            }
            let share = result.summary(in: language)
            precondition(share.contains(language(.daily)) && share.contains(language(.complete)))
            precondition(share.contains(language.number(result.score)) && share.contains("100/100"))
            precondition(share.contains(day.dateLabel(in: language) + " UTC"))
        }
        checkRecords()
        print("PASS seven languages, placeholders, daily sharing and independent high scores")
    }

    private static func checkRecords() {
        let suite = "DropRush.Tests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suite) else { preconditionFailure() }
        defer { defaults.removePersistentDomain(forName: suite) }

        let midnight = Date(timeIntervalSince1970: 1_797_552_000)
        let yesterday = DailyChallenge(date: midnight.addingTimeInterval(-1))
        let today = DailyChallenge(date: midnight)
        let endless = ModeRecord(.endless)
        let blitz = ModeRecord(.blitz)
        let previous = ModeRecord(.daily, on: yesterday)
        let current = ModeRecord(.daily, on: today)

        defaults.set(800, forKey: "tiltfuse.highScore")
        defaults.set(900, forKey: "tiltfuse.blitz.highScore")
        precondition(endless.best(in: defaults) == 800 && blitz.best(in: defaults) == 900)
        precondition(previous.submit(1_000, in: defaults))
        precondition(current.best(in: defaults) == 0)
        precondition(current.submit(500, in: defaults))
        precondition(!current.submit(500, in: defaults))
        precondition(!current.submit(400, in: defaults))
        precondition(blitz.submit(5_000_000_000, in: defaults))
        precondition(previous.submit(2_000, in: defaults))
        precondition(ModeRecord(.daily, on: yesterday).best(in: defaults) == 2_000)
        precondition(ModeRecord(.daily, on: today).best(in: defaults) == 500)
        precondition(ModeRecord(.blitz).best(in: defaults) == 5_000_000_000)
        precondition(ModeRecord(.endless).best(in: defaults) == 800)
    }
}
