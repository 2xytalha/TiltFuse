import Foundation
import UserNotifications

private enum ReminderText {
    case dailyBody, missionBody, resumeBody, nightBody, comebackBody

    func localized(_ language: GameLanguage) -> String {
        let copy: (String, String, String, String, String, String, String)
        switch self {
        case .dailyBody:
            copy = ("Same blocks for everyone. What can you score today?","Bugün herkes aynı bloklarla oynuyor. Sen kaç puan yapacaksın?","Todos tienen los mismos bloques. ¿Cuántos puntos lograrás?","Alle haben dieselben Blöcke. Wie viele Punkte schaffst du?","Les mêmes blocs pour tous. Quel sera ton score ?","今日はみんな同じブロック。何点取れるかな？","Os blocos são iguais para todos. Quantos pontos você consegue?")
        case .missionBody:
            copy = ("Finish a mission to earn stars.","Bir görev tamamla, yıldız kazan!","Completa una misión para ganar estrellas.","Schließe eine Mission ab und sammle Sterne.","Termine une mission pour gagner des étoiles.","ミッションを達成して星を集めよう！","Complete uma missão e ganhe estrelas.")
        case .resumeBody:
            copy = ("Your Endless Flow run is saved. Pick up where you left off.","Sınırsız Akış turun kayıtlı. Kaldığın yerden devam et!","Tu partida está guardada. ¡Sigue jugando!","Deine Runde ist gespeichert. Spiel weiter!","Ta partie est sauvegardée. Reprends-la !","前回の続きからプレイしよう！","Sua partida está salva. Continue de onde parou!")
        case .nightBody:
            copy = ("Still up? Try a quick Blitz round.","Hâlâ ayakta mısın? Bir tur Blitz'e ne dersin?","¿Sigues despierto? ¡Prueba Blitz!","Noch wach? Lust auf eine Runde Blitz?","Encore debout ? Une partie de Blitz ?","まだ起きてる？ブリッツで遊ぼう！","Ainda acordado? Que tal uma rodada de Blitz?")
        case .comebackBody:
            copy = ("Ready to beat your personal best?","Kendi rekorunu geçmeye hazır mısın?","¿Listo para superar tu récord?","Bereit für einen neuen Rekord?","Prêt à battre ton record ?","自己ベストに挑戦しよう！","Vamos superar seu recorde?")
        }
        return switch language {
        case .en: copy.0
        case .tr: copy.1
        case .es: copy.2
        case .de: copy.3
        case .fr: copy.4
        case .ja: copy.5
        case .pt: copy.6
        }
    }
}

@MainActor
enum GameReminders {
    static let prefix = "droprush.reminders."
    static let center = UNUserNotificationCenter.current()
    static let defaults = UserDefaults.standard

    private static var scheduling: Task<Void, Never>?

    private static func status() async -> UNAuthorizationStatus {
        await withCheckedContinuation { continuation in
            center.getNotificationSettings { settings in
                continuation.resume(returning: settings.authorizationStatus)
            }
        }
    }

    static func canRequest() async -> Bool { await status() == .notDetermined }

    static func requestIfNeeded() async {
        guard await status() == .notDetermined else { return }
        _ = try? await center.requestAuthorization(options: [.alert, .sound])
    }

    static func clear() {
        scheduling?.cancel()
        scheduling = nil
        // A reminder that became due while away counts against today's budget.
        let now = Date()
        let dates = defaults.dictionary(forKey: prefix + "pending") as? [String: Date] ?? [:]
        var sent = defaults.dictionary(forKey: prefix + "sent") as? [String: Date] ?? [:]
        for (key, date) in dates where date <= now { sent[key] = date }
        defaults.set(sent, forKey: prefix + "sent")
        defaults.removeObject(forKey: prefix + "pending")
        center.removePendingNotificationRequests(withIdentifiers:
            ["daily", "missions", "night", "resume", "away"].map { prefix + $0 })
    }

    static func schedule(language: GameLanguage, progress: CollectionProgress) {
        clear()
        // iOS authorization applies to every reminder type, including silent nights.
        // A rapid return to the app cancels this request before it can enqueue alerts.
        scheduling = Task {
            let permission = await status()
            guard !Task.isCancelled,
                  permission == .authorized || permission == .provisional || permission == .ephemeral
            else { return }
            plan(language: language, progress: progress)
        }
    }

    private static func plan(language: GameLanguage, progress: CollectionProgress) {
        let now = Date()
        let calendar = Calendar.current
        let sent = defaults.dictionary(forKey: prefix + "sent") as? [String: Date] ?? [:]
        var planned = Array(sent.values)
        var pending: [String: Date] = [:]
        func slot(_ hour: Int, _ minute: Int = 0) -> Date? {
            calendar.nextDate(after: now, matching: DateComponents(hour: hour, minute: minute),
                              matchingPolicy: .nextTime)
        }
        func add(_ key: String, _ date: Date, _ title: String, _ body: ReminderText) {
            guard date.timeIntervalSince(now) >= 60,
                  planned.filter({ calendar.isDate($0, inSameDayAs: date) }).count < 4,
                  planned.allSatisfy({ abs($0.timeIntervalSince(date)) >= 3600 }) else { return }
            if let prior = sent[key], calendar.isDate(prior, inSameDayAs: date) { return }
            pending[key] = date
            planned.append(date)
            let content = UNMutableNotificationContent()
            content.title = title
            content.body = body.localized(language)
            if key == "night" { content.interruptionLevel = .passive }
            else { content.sound = .default }
            // Default iOS tap opens the app. Never push a controller or replace a live scene.
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: date.timeIntervalSince(now), repeats: false)
            center.add(UNNotificationRequest(identifier: prefix + key, content: content, trigger: trigger)) { error in
                if let error { print("Reminder scheduling failed: \((error as NSError).code)") }
            }
        }
        if let date = slot(12) {
            let challenge = DailyChallenge(date: date)
            if defaults.string(forKey: prefix + "played") != String(challenge.dayUTC),
               ModeRecord(.daily, on: challenge).best() == 0 {
                add("daily", date, language(.daily), .dailyBody)
            }
        }
        if let date = slot(19), progress.day != DailyChallenge(date: date).dayUTC ||
            progress.missions.contains(where: { progress.progress(for: $0) < $0.target }) {
            add("missions", date, language(.dailyMissions), .missionBody)
        }
        if let date = slot(0, 30) {
            add("night", date, language(.blitz), .nightBody)
        }
        if let save = EndlessSaveStore.device?.read(), save.progress.scoring.score > 0 {
            let date = now.addingTimeInterval(10800)
            if (10..<22).contains(calendar.component(.hour, from: date)) {
                add("resume", date, language(.endless) + " · " + language.number(save.progress.scoring.score), .resumeBody)
            }
        }
        if let date = calendar.date(byAdding: .day, value: 3, to: now),
           let evening = calendar.nextDate(after: date, matching: DateComponents(hour: 18, minute: 0), matchingPolicy: .nextTime) {
            add("away", evening, "DropRush!", .comebackBody)
        }
        defaults.set(pending, forKey: prefix + "pending")
    }
}
