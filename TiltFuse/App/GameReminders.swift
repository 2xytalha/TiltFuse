import Foundation
import UserNotifications

private enum ReminderText {
    case streakBody, dailyBody, missionBody, resumeBody, comebackBody

    func localized(_ language: GameLanguage, streak: Int = 0) -> String {
        let days = language.number(Int64(streak))
        let copy: (String, String, String, String, String, String, String)
        switch self {
        case .streakBody:
            copy = (
                "Keep your \(days)-day streak alive! Drop in for a quick check-in before the day ends.",
                "\(days) günlük serin tehlikede! Gün bitmeden kısa bir giriş yap ve serini koru.",
                "¡Mantén viva tu racha de \(days) días! Entra antes de que termine el día.",
                "Halte deine \(days)-Tage-Serie am Leben! Schau kurz vorbei, bevor der Tag endet.",
                "Garde ta série de \(days) jours intacte ! Passe faire un tour avant la fin de la journée.",
                "\(days)日連続記録を守ろう！今日が終わる前にログインしよう。",
                "Mantenha sua sequência de \(days) dias! Entre rapidinho antes que o dia acabe."
            )
        case .dailyBody:
            copy = ("Same blocks for everyone. What can you score today?","Bugün herkes aynı bloklarla oynuyor. Sen kaç puan yapacaksın?","Todos tienen los mismos bloques. ¿Cuántos puntos lograrás?","Alle haben dieselben Blöcke. Wie viele Punkte schaffst du?","Les mêmes blocs pour tous. Quel sera ton score ?","今日はみんな同じブロック。何点取れるかな？","Os blocos são iguais para todos. Quantos pontos você consegue?")
        case .missionBody:
            copy = ("Finish a mission to earn stars.","Bir görev tamamla, yıldız kazan!","Completa una misión para ganar estrellas.","Schließe eine Mission ab und sammle Sterne.","Termine une mission pour gagner des étoiles.","ミッションを達成して星を集めよう！","Complete uma missão e ganhe estrelas.")
        case .resumeBody:
            copy = ("Your Endless Flow run is saved. Pick up where you left off.","Sınırsız Akış turun kayıtlı. Kaldığın yerden devam et!","Tu partida está guardada. ¡Sigue jugando!","Deine Runde ist gespeichert. Spiel weiter!","Ta partie est sauvegardée. Reprends-la !","前回の続きからプレイしよう！","Sua partida está salva. Continue de onde parou!")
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

    // Keep "night" in the cancellation list so any legacy 00:30 Blitz request
    // scheduled by earlier builds is always removed on launch.
    private static let allIdentifiers = ["streak", "daily", "missions", "night", "resume", "away"]
        .map { prefix + $0 }

    private static var scheduling: Task<Void, Never>?

    private static func status() async -> UNAuthorizationStatus {
        await withCheckedContinuation { continuation in
            center.getNotificationSettings { settings in
                continuation.resume(returning: settings.authorizationStatus)
            }
        }
    }

    /// Only true when the system has never asked yet; denied and authorized
    /// users are never shown the pre-prompt or system dialog again.
    static func canRequest() async -> Bool { await status() == .notDetermined }

    static func requestIfNeeded() async {
        guard await status() == .notDetermined else { return }
        _ = try? await center.requestAuthorization(options: [.alert, .sound])
    }

    static func recordVisit(date: Date = .now) {
        defaults.set(String(DailyChallenge(date: date).dayUTC), forKey: prefix + "visited")
        clear()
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
        center.removePendingNotificationRequests(withIdentifiers: allIdentifiers)
        center.removeDeliveredNotifications(withIdentifiers: allIdentifiers)
    }

    static func schedule(language: GameLanguage, progress: CollectionProgress) {
        clear()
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
        let visitedUTC = defaults.string(forKey: prefix + "visited").flatMap(UInt64.init)
            ?? (progress.streak > 0 ? progress.day : nil)
        let playedUTC = defaults.string(forKey: prefix + "played").flatMap(UInt64.init)
        let savedEndless = EndlessSaveStore.device?.read()
        let resumableScore = savedEndless?.progress.scoring.score ?? 0
        let incompleteMissions = progress.missions.contains { progress.progress(for: $0) < $0.target }

        let planned = ReminderPlanner.plan(.init(
            now: now,
            calendar: calendar,
            sent: sent,
            streak: progress.streak,
            lastVisitDayUTC: visitedUTC,
            dailyPlayedDayUTC: playedUTC,
            dailyBestForDay: { ModeRecord(.daily, on: $0).best() },
            collectionDayUTC: progress.day,
            hasIncompleteMissions: incompleteMissions,
            hasResumableEndless: resumableScore > 0
        ))

        var pending: [String: Date] = [:]
        for item in planned {
            let title: String
            let body: String
            switch item.kind {
            case .streak:
                title = language(.loginStreak)
                body = ReminderText.streakBody.localized(language, streak: progress.streak)
            case .resume:
                title = language(.endless) + " · " + language.number(resumableScore)
                body = ReminderText.resumeBody.localized(language)
            case .daily:
                title = language(.daily)
                body = ReminderText.dailyBody.localized(language)
            case .missions:
                title = language(.dailyMissions)
                body = ReminderText.missionBody.localized(language)
            case .away:
                title = "DropRush!"
                body = ReminderText.comebackBody.localized(language)
            }
            pending[item.kind.rawValue] = item.date
            let content = UNMutableNotificationContent()
            content.title = title
            content.body = body
            content.sound = .default
            // Default iOS tap opens the app. Never push a controller or replace a live scene.
            let interval = max(1, item.date.timeIntervalSince(now))
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
            center.add(UNNotificationRequest(identifier: prefix + item.kind.rawValue,
                                             content: content, trigger: trigger)) { error in
                if let error { print("Reminder scheduling failed: \((error as NSError).code)") }
            }
        }
        defaults.set(pending, forKey: prefix + "pending")
    }
}
