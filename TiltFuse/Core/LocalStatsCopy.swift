enum LocalStatsCopy: CaseIterable {
    case title, source, tutorial, finished, unrecorded, rounds, average, replay
    case byMode, losses, visits, day, visited, missed, pending, noLosses

    func text(_ language: GameLanguage) -> String {
        func row(_ en: String, _ tr: String, _ es: String, _ de: String,
                 _ fr: String, _ ja: String, _ pt: String) -> String {
            switch language {
            case .en: en
            case .tr: tr
            case .es: es
            case .de: de
            case .fr: fr
            case .ja: ja
            case .pt: pt
            }
        }

        switch self {
        case .title:
            return row("My stats", "İstatistiklerim", "Mis estadísticas", "Meine Statistik",
                       "Mes statistiques", "プレイ記録", "Minhas estatísticas")
        case .source:
            return row("Only on this device. These figures are never shared or combined with other players’ data.",
                       "Yalnızca bu cihazdaki oyunlarını gösterir. Verilerin paylaşılmaz ve diğer oyuncuların verileriyle birleştirilmez.",
                       "Solo en este dispositivo. Estos datos no se comparten ni se combinan con los de otros jugadores.",
                       "Nur auf diesem Gerät. Deine Daten werden weder geteilt noch mit denen anderer Spieler zusammengeführt.",
                       "Uniquement sur cet appareil. Ces données ne sont ni partagées ni regroupées avec celles des autres joueurs.",
                       "この端末だけの記録です。外部に送信したり、他のプレイヤーのデータと集計したりすることはありません。",
                       "Somente neste dispositivo. Seus dados não são compartilhados nem combinados com os de outros jogadores.")
        case .tutorial:
            return row("Tutorial", "Öğretici", "Tutorial", "Anleitung", "Tutoriel", "チュートリアル", "Tutorial")
        case .finished:
            return row("Completed", "Tamamlandı", "Completado", "Abgeschlossen", "Terminé", "完了", "Concluído")
        case .unrecorded:
            return row("No record yet", "Henüz kayıt yok", "Sin registro", "Noch kein Eintrag",
                       "Pas encore enregistré", "記録なし", "Sem registro")
        case .rounds:
            return row("Rounds finished", "Biten turlar", "Partidas terminadas", "Beendete Runden",
                       "Parties terminées", "終了したプレイ", "Partidas concluídas")
        case .average:
            return row("Average round", "Ortalama tur süresi", "Duración media", "Mittlere Dauer",
                       "Durée moyenne", "平均プレイ時間", "Duração média")
        case .replay:
            return row("Rounds replayed", "Tekrar oynanan turlar", "Reintentos directos", "Direkte Neustarts",
                       "Parties relancées", "すぐに再挑戦", "Reinícios imediatos")
        case .byMode:
            return row("Rounds by mode", "Modlara göre turlar", "Partidas por modo", "Runden je Modus",
                       "Parties par mode", "モード別の回数", "Partidas por modo")
        case .losses:
            return row("Endless losses by level", "Sınırsız Akış’ta kaybettiğin seviyeler",
                       "Derrotas por nivel en modo sin fin", "Niederlagen pro Level im Endlosmodus",
                       "Défaites par niveau en mode sans fin", "エンドレスで負けたレベル", "Derrotas por nível no modo infinito")
        case .visits:
            return row("Return days since stats began (UTC)", "İlk kayıttan sonra geri döndüğün günler (UTC)",
                       "Regresos desde el primer registro (UTC)", "Rückkehr seit Statistikbeginn (UTC)",
                       "Retours depuis le premier relevé (UTC)", "記録開始後の再訪日（UTC）", "Retornos desde o primeiro registro (UTC)")
        case .day:
            return row("Day %d", "%d. gün", "Día %d", "Tag %d", "Jour %d", "%d日目", "Dia %d")
        case .visited:
            return row("Visited", "Giriş yaptın", "Volviste", "Besucht", "De retour", "再訪あり", "Voltou")
        case .missed:
            return row("No visit", "Giriş yok", "Sin visita", "Kein Besuch", "Aucune visite", "再訪なし", "Sem acesso")
        case .pending:
            return row("Upcoming", "Henüz gelmedi", "Pendiente", "Ausstehend", "À venir", "これから", "Pendente")
        case .noLosses:
            return row("No losses yet", "Henüz kaybetmedin", "Aún no hay derrotas", "Noch keine Niederlagen",
                       "Aucune défaite", "まだ負けていません", "Nenhuma derrota")
        }
    }
}
