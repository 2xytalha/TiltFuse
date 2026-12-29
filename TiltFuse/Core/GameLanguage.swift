import Foundation

enum GameLanguage: String, CaseIterable, Sendable {
    case en, tr, es, de, fr, ja, pt

    static let storageKey = "tiltfuse.language"

    static func preferred(_ identifiers: [String]) -> Self {
        for identifier in identifiers {
            let code = identifier.prefix { $0 != "-" && $0 != "_" }
            if let language = Self(rawValue: code.lowercased()) { return language }
        }
        return .en
    }

    var nativeName: String {
        switch self {
        case .en: "English"
        case .tr: "Türkçe"
        case .es: "Español"
        case .de: "Deutsch"
        case .fr: "Français"
        case .ja: "日本語"
        case .pt: "Português"
        }
    }

    var locale: Locale { Locale(identifier: rawValue) }

    func number(_ value: Int64) -> String {
        value.formatted(.number.locale(locale))
    }

    func decimal(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0...1)).locale(locale))
    }

    func bonus(_ value: Double) -> String {
        "+" + callAsFunction(.seconds, decimal(value))
    }

    func caps(_ key: GameText) -> String {
        callAsFunction(key).uppercased(with: locale)
    }

    func callAsFunction(_ key: GameText, _ arguments: String...) -> String {
        let row = key.translation
        var text: String
        switch self {
        case .en: text = row.en
        case .tr: text = row.tr
        case .es: text = row.es
        case .de: text = row.de
        case .fr: text = row.fr
        case .ja: text = row.ja
        case .pt: text = row.pt
        }
        for (index, value) in arguments.enumerated() {
            text = text.replacingOccurrences(of: "{\(index)}", with: value)
        }
        return text
    }
}

/// SwiftUI, SpriteKit and off-screen share rendering use the same typed catalog.
/// Each entry must supply all seven translations to compile.
fileprivate struct Translation {
    let en, tr, es, de, fr, ja, pt: String
}

enum GameText: CaseIterable, Sendable {
    case settings, language, endless, blitz, daily, endlessInfo, weekly, weeklyBest
    case blitzInfo, dailyInfo, highScore, blitzBest, dailyBest, startHint
    case audio, music, effects, tilt, tiltControl, sensitivity
    case low, normal, high, enabled, disabled, hideOptions
    case showOptions, recenter, pending, home, pause, paused
    case resume, restart, replay, overflow, boardFull, timeUp
    case newGame, newRecord, hapticsSetting
    case gameOver, score, finalScore, time, left, timeLeft
    case bestCombo, timeEarned, seconds, dailyShort, blitzShort, level
    case levelShort, colors, blitzRules, dailyRules, blocks, drops
    case allBlocks, newDaily, retry, playToday, rules, complete
    case share, fever, untilLevel, maxLevel, nextFactor, maxBase
    case lives, next, nextBlock, lastMatches, combo, comboFactor
    case danger, opening, firstStage, medium, speedUp, hard
    case dangerZone, newFactor, clear, mint, coral, violet
    case honey, blue, rose, green, orange, lime
    case indigo, ice
    case about, developer, versionBuild, privacyPolicy, privacyDetails, privacyOnline, gameCenterPrivacy
    case colorBomb
    case colorBombHint
    case freezePower
    case extraTimePower
    case frenzyPower
    case endlessBonusRules
    case blitzBonusRules
    case tutorial, colorSymbols
    case skip
    case done
    case continueStep
    case play
    case menuProgress
    case close
    case back
    case newBadge
    case unlockCollectionIntro
    case unlockCareerWeeklyIntro
    case steer
    case dragOnly
    case matchThree
    case matchFour
    case matchFive
    case touchLine
    case nice
    case chainTip
    case crossTip
    case lineTip
    case starsGuide
    case starsGuideTip
    case missionsGuide
    case missionsGuideTip
    case collectionGuide
    case collectionGuideTip

    case leaderboards, worldwide, friends, yourRank, localBest
    case connectGameCenter, gcChecking, gcOffline, gcUnavailable, gcNoEntries
    case gcRefresh, gcLoading, gcNotRanked, gcPending, gcDailyUTC

    case dailyMissions, blockThemes, missionStars, starsHint
    case missionMatches, missionBlocks, missionSpecials, missionCombos, missionRounds, missionDone
    case allMissionsDone, themeClassic, themeSatin, themeCrystal, themeNeon, themeJelly
    case themeSelected, themeEquip, unlockAtStars
    case loginStreak, streakDays, loginBonus, streakHint, streakLock, themeAurora, themeWon, colorUnlocked

    case starPickup, nearBest, toTheme, roundReward, notifyTitle, notifyBody, notifyStreakBody

    fileprivate var translation: Translation {
        switch self {
        case .starPickup:
            Translation(en: "+1 star",
                        tr: "+1 yıldız",
                        es: "+1 estrella",
                        de: "+1 Stern",
                        fr: "+1 étoile",
                        ja: "スター +1",
                        pt: "+1 estrela")
        case .nearBest:
            Translation(en: "{0} points to a new best",
                        tr: "Rekora {0} puan kaldı",
                        es: "A {0} puntos del récord",
                        de: "Noch {0} Punkte zum Rekord",
                        fr: "Encore {0} points pour le record",
                        ja: "新記録まであと{0}点",
                        pt: "Faltam {0} pontos para o recorde")
        case .toTheme:
            Translation(en: "{0} more ★ for {1}",
                        tr: "{1} için {0} ★ kaldı",
                        es: "Faltan {0} ★ para {1}",
                        de: "Noch {0} ★ für {1}",
                        fr: "Encore {0} ★ pour {1}",
                        ja: "{1}まであと{0} ★",
                        pt: "Faltam {0} ★ para {1}")
        case .roundReward:
            Translation(en: "This round",
                        tr: "Bu tur",
                        es: "Esta partida",
                        de: "Diese Runde",
                        fr: "Cette partie",
                        ja: "今回の報酬",
                        pt: "Nesta partida")
        case .notifyTitle:
            Translation(en: "Daily reminders",
                        tr: "Günlük hatırlatmalar",
                        es: "Recordatorios diarios",
                        de: "Tägliche Erinnerungen",
                        fr: "Rappels quotidiens",
                        ja: "毎日のお知らせ",
                        pt: "Lembretes diários")
        case .notifyBody:
            Translation(en: "Get reminders to protect your streak, catch daily challenges, missions and saved games.",
                        tr: "Serini korumak, günlük meydan okuma, görevler ve kayıtlı turlar için hatırlatma al.",
                        es: "Recibe avisos para proteger tu racha, retos diarios, misiones y partidas guardadas.",
                        de: "Erinnerungen zum Schutz deiner Serie sowie für Herausforderungen, Missionen und Spielstände.",
                        fr: "Reçois des rappels pour protéger ta série, tes défis du jour, missions et parties sauvegardées.",
                        ja: "連続記録の保護、デイリー、ミッション、セーブしたゲームのお知らせを受け取ろう。",
                        pt: "Receba avisos para proteger sua sequência, desafios diários, missões e partidas salvas.")
        case .notifyStreakBody:
            Translation(en: "You built an impressive 7-day streak! Turn on reminders so an evening nudge keeps it safe.",
                        tr: "Harika bir 7 günlük seri yakaladın! Akşam hatırlatmasıyla serini güvende tutmak için bildirimleri aç.",
                        es: "¡Lograste una gran racha de 7 días! Activa los avisos para protegerla cada tarde.",
                        de: "Starke 7-Tage-Serie! Aktiviere Erinnerungen, damit dich ein Abendhinweis schützt.",
                        fr: "Superbe série de 7 jours ! Active les rappels pour recevoir un rappel le soir et la garder intacte.",
                        ja: "7日連続記録を達成！夕方の通知をオンにして連続記録を守ろう。",
                        pt: "Você alcançou uma ótima sequência de 7 dias! Ative os lembretes para protegê-la à noite.")
        case .loginStreak:
            Translation(en: "Login streak",
                        tr: "Giriş serisi",
                        es: "Racha de días",
                        de: "Anmeldeserie",
                        fr: "Série de connexions",
                        ja: "連続ログイン",
                        pt: "Sequência de acessos")
        case .streakDays:
            Translation(en: "Day {0}",
                        tr: "{0}. gün",
                        es: "Día {0}",
                        de: "Tag {0}",
                        fr: "Jour {0}",
                        ja: "{0}日目",
                        pt: "Dia {0}")
        case .loginBonus:
            Translation(en: "Daily reward",
                        tr: "Giriş ödülü",
                        es: "Premio diario",
                        de: "Tagesbonus",
                        fr: "Bonus du jour",
                        ja: "ログイン報酬",
                        pt: "Bônus diário")
        case .streakHint:
            Translation(en: "One star a day. Seven days in a row unlock Aurora.",
                        tr: "Her gün 1 yıldız. Üst üste 7 gün gir, Aurora’yı aç.",
                        es: "Una estrella al día. Juega 7 días seguidos para desbloquear Aurora.",
                        de: "Täglich ein Stern. 7 Tage in Folge schalten Aurora frei.",
                        fr: "Une étoile par jour. 7 jours de suite débloquent Aurora.",
                        ja: "毎日星を1個獲得。7日連続でオーロラを解放。",
                        pt: "Uma estrela por dia. Entre 7 dias seguidos para liberar Aurora.")
        case .streakLock:
            Translation(en: "7 days in a row",
                        tr: "Üst üste 7 gün",
                        es: "7 días seguidos",
                        de: "7 Tage in Folge",
                        fr: "7 jours de suite",
                        ja: "7日連続",
                        pt: "7 dias seguidos")
        case .themeAurora:
            Translation(en: "Aurora",
                        tr: "Aurora",
                        es: "Aurora",
                        de: "Aurora",
                        fr: "Aurora",
                        ja: "オーロラ",
                        pt: "Aurora")
        case .themeWon:
            Translation(en: "{0} unlocked",
                        tr: "{0} açıldı",
                        es: "{0} desbloqueado",
                        de: "{0} freigeschaltet",
                        fr: "{0} débloqué",
                        ja: "{0}を解放",
                        pt: "{0} liberado")
        case .colorUnlocked:
            Translation(en: "New color",
                        tr: "Yeni renk",
                        es: "Nuevo color",
                        de: "Neue Farbe",
                        fr: "Nouvelle couleur",
                        ja: "新しい色",
                        pt: "Nova cor")
        case .dailyMissions:
            Translation(en: "Daily missions",
                        tr: "Günlük görevler",
                        es: "Misiones diarias",
                        de: "Tagesmissionen",
                        fr: "Missions du jour",
                        ja: "デイリーミッション",
                        pt: "Missões diárias")
        case .blockThemes:
            Translation(en: "Collection",
                        tr: "Koleksiyon",
                        es: "Colección",
                        de: "Sammlung",
                        fr: "Collection",
                        ja: "コレクション",
                        pt: "Coleção")
        case .missionStars:
            Translation(en: "Reward stars",
                        tr: "Ödül yıldızları",
                        es: "Estrellas de premio",
                        de: "Belohnungssterne",
                        fr: "Étoiles bonus",
                        ja: "報酬スター",
                        pt: "Estrelas de recompensa")
        case .starsHint:
            Translation(en: "Spend stars on cosmetics. Your lifetime total always stays intact.",
                        tr: "Yıldızlarını kozmetikler için harca. Kazandığın toplam yıldız sayısı değişmez.",
                        es: "Gasta estrellas en cosméticos sin reducir tu total histórico.",
                        de: "Gib Sterne für Designs aus. Deine Gesamtzahl bleibt erhalten.",
                        fr: "Dépense des étoiles pour personnaliser le jeu. Ton total cumulé est conservé.",
                        ja: "星を使って見た目を変えよう。獲得した星の合計は減りません。",
                        pt: "Use estrelas em itens visuais. Seu total acumulado permanece igual.")
        case .missionMatches:
            Translation(en: "Create matches",
                        tr: "Eşleşme yap",
                        es: "Crea combinaciones",
                        de: "Bilde Gruppen",
                        fr: "Crée des combinaisons",
                        ja: "マッチを作ろう",
                        pt: "Faça combinações")
        case .missionBlocks:
            Translation(en: "Clear blocks",
                        tr: "Blok patlat",
                        es: "Elimina bloques",
                        de: "Entferne Blöcke",
                        fr: "Élimine des blocs",
                        ja: "ブロックを消そう",
                        pt: "Elimine blocos")
        case .missionSpecials:
            Translation(en: "Trigger special blasts (4+)",
                        tr: "Özel patlama yap (4+)",
                        es: "Activa explosiones especiales (4+)",
                        de: "Löse Spezialexplosionen aus (4+)",
                        fr: "Déclenche des explosions spéciales (4+)",
                        ja: "特殊爆発を起こそう（4以上）",
                        pt: "Ative explosões especiais (4+)")
        case .missionCombos:
            Translation(en: "Make combo matches",
                        tr: "Kombolu eşleşme yap",
                        es: "Haz combinaciones en cadena",
                        de: "Erziele Kombos",
                        fr: "Enchaîne des combos",
                        ja: "コンボを決めよう",
                        pt: "Faça combos")
        case .missionRounds:
            Translation(en: "Finish scored rounds",
                        tr: "Skorlu tur tamamla",
                        es: "Termina partidas con puntos",
                        de: "Beende Runden mit Punkten",
                        fr: "Termine des parties avec un score",
                        ja: "スコアを獲得してラウンドを終えよう",
                        pt: "Termine partidas com pontos")
        case .missionDone:
            Translation(en: "Done",
                        tr: "Tamamlandı",
                        es: "Hecho",
                        de: "Erledigt",
                        fr: "Terminé",
                        ja: "達成",
                        pt: "Concluída")
        case .allMissionsDone:
            Translation(en: "All daily missions complete!",
                        tr: "Tüm günlük görevler tamamlandı!",
                        es: "¡Todas las misiones diarias completadas!",
                        de: "Alle Tagesmissionen erledigt!",
                        fr: "Toutes les missions du jour sont terminées !",
                        ja: "デイリーミッション全達成！",
                        pt: "Todas as missões diárias concluídas!")
        case .themeClassic:
            Translation(en: "Classic",
                        tr: "Klasik",
                        es: "Clásico",
                        de: "Klassisch",
                        fr: "Classique",
                        ja: "クラシック",
                        pt: "Clássico")
        case .themeSatin:
            Translation(en: "Satin",
                        tr: "Saten",
                        es: "Satén",
                        de: "Satin",
                        fr: "Satin",
                        ja: "サテン",
                        pt: "Cetim")
        case .themeCrystal:
            Translation(en: "Crystal",
                        tr: "Kristal",
                        es: "Cristal",
                        de: "Kristall",
                        fr: "Cristal",
                        ja: "クリスタル",
                        pt: "Cristal")
        case .themeNeon:
            Translation(en: "Neon",
                        tr: "Neon",
                        es: "Neón",
                        de: "Neon",
                        fr: "Néon",
                        ja: "ネオン",
                        pt: "Neon")
        case .themeJelly:
            Translation(en: "Jelly",
                        tr: "Jöle",
                        es: "Gelatina",
                        de: "Jelly",
                        fr: "Gelée",
                        ja: "ジェリー",
                        pt: "Gelatina")
        case .themeSelected:
            Translation(en: "Selected",
                        tr: "Seçili",
                        es: "Seleccionado",
                        de: "Ausgewählt",
                        fr: "Sélectionné",
                        ja: "選択中",
                        pt: "Selecionado")
        case .themeEquip:
            Translation(en: "Use theme",
                        tr: "Temayı kullan",
                        es: "Usar tema",
                        de: "Design verwenden",
                        fr: "Utiliser le thème",
                        ja: "テーマを使う",
                        pt: "Usar tema")
        case .unlockAtStars:
            Translation(en: "{0} stars",
                        tr: "{0} yıldız",
                        es: "{0} estrellas",
                        de: "{0} Sterne",
                        fr: "{0} étoiles",
                        ja: "スター {0} 個",
                        pt: "{0} estrelas")
        case .leaderboards:
            Translation(en: "Leaderboards",
                        tr: "Sıralamalar",
                        es: "Clasificaciones",
                        de: "Bestenlisten",
                        fr: "Classements",
                        ja: "ランキング",
                        pt: "Rankings")
        case .worldwide:
            Translation(en: "Global",
                        tr: "Global",
                        es: "Global",
                        de: "Global",
                        fr: "Mondial",
                        ja: "世界",
                        pt: "Global")
        case .friends:
            Translation(en: "Friends",
                        tr: "Arkadaşlar",
                        es: "Amigos",
                        de: "Freunde",
                        fr: "Amis",
                        ja: "フレンド",
                        pt: "Amigos")
        case .yourRank:
            Translation(en: "Your rank",
                        tr: "Sıralaman",
                        es: "Tu posición",
                        de: "Dein Rang",
                        fr: "Ton rang",
                        ja: "あなたの順位",
                        pt: "Sua posição")
        case .localBest:
            Translation(en: "Local best",
                        tr: "Cihaz rekoru",
                        es: "Récord local",
                        de: "Lokaler Rekord",
                        fr: "Record local",
                        ja: "端末の記録",
                        pt: "Recorde local")
        case .connectGameCenter:
            Translation(en: "Connect Game Center",
                        tr: "Game Center’a bağlan",
                        es: "Conectar Game Center",
                        de: "Game Center verbinden",
                        fr: "Connecter Game Center",
                        ja: "Game Center に接続",
                        pt: "Conectar Game Center")
        case .gcChecking:
            Translation(en: "Connecting to Game Center…",
                        tr: "Game Center’a bağlanılıyor…",
                        es: "Conectando con Game Center…",
                        de: "Game Center wird verbunden…",
                        fr: "Connexion à Game Center…",
                        ja: "Game Center に接続中…",
                        pt: "Conectando ao Game Center…")
        case .gcOffline:
            Translation(en: "Sign in to Game Center to view rankings.",
                        tr: "Sıralamaları görmek için Game Center’a giriş yap.",
                        es: "Inicia sesión en Game Center para ver las clasificaciones.",
                        de: "Melde dich bei Game Center an, um Ranglisten zu sehen.",
                        fr: "Connecte-toi à Game Center pour voir les classements.",
                        ja: "ランキングを見るには Game Center にサインインしてください。",
                        pt: "Entre no Game Center para ver os rankings.")
        case .gcUnavailable:
            Translation(en: "Rankings unavailable. Try again later.",
                        tr: "Sıralamalara ulaşılamıyor. Daha sonra tekrar dene.",
                        es: "Clasificación no disponible. Inténtalo más tarde.",
                        de: "Bestenliste nicht verfügbar. Versuche es später erneut.",
                        fr: "Classement indisponible. Réessaie plus tard.",
                        ja: "ランキングを取得できません。後でお試しください。",
                        pt: "Ranking indisponível. Tente novamente mais tarde.")
        case .gcNoEntries:
            Translation(en: "No scores yet.",
                        tr: "Henüz skor yok.",
                        es: "Aún no hay puntuaciones.",
                        de: "Noch keine Punkte.",
                        fr: "Aucun score pour le moment.",
                        ja: "まだスコアがありません。",
                        pt: "Ainda não há pontuações.")
        case .gcRefresh:
            Translation(en: "Refresh",
                        tr: "Yenile",
                        es: "Actualizar",
                        de: "Aktualisieren",
                        fr: "Actualiser",
                        ja: "更新",
                        pt: "Atualizar")
        case .gcLoading:
            Translation(en: "Loading rankings…",
                        tr: "Sıralamalar yükleniyor…",
                        es: "Cargando clasificaciones…",
                        de: "Bestenlisten werden geladen…",
                        fr: "Chargement des classements…",
                        ja: "ランキングを読み込み中…",
                        pt: "Carregando rankings…")
        case .gcNotRanked:
            Translation(en: "No ranked score yet",
                        tr: "Henüz sıralamaya girmedin",
                        es: "Aún no tienes posición",
                        de: "Noch kein Rang",
                        fr: "Pas encore de classement",
                        ja: "まだランクインしていません",
                        pt: "Ainda sem classificação")
        case .gcPending:
            Translation(en: "Scores waiting to sync.",
                        tr: "Gönderilmeyi bekleyen skorlar var.",
                        es: "Puntuaciones pendientes de sincronizar.",
                        de: "Punkte warten auf Synchronisierung.",
                        fr: "Scores en attente de synchronisation.",
                        ja: "同期を待っているスコアがあります。",
                        pt: "Pontuações aguardando sincronização.")
        case .gcDailyUTC:
            Translation(en: "Resets at 00:00 UTC",
                        tr: "00:00 UTC’de yenilenir",
                        es: "Se renueva a las 00:00 UTC",
                        de: "Neustart um 00:00 UTC",
                        fr: "Renouvelé à 00:00 UTC",
                        ja: "00:00 UTC に更新",
                        pt: "Reinicia às 00:00 UTC")
        case .colorBomb:
            Translation(en: "Color Bomb!",
                        tr: "Renk Bombası!",
                        es: "¡Bomba de color!",
                        de: "Farbbombe!",
                        fr: "Bombe de couleur !",
                        ja: "カラーボム！",
                        pt: "Bomba de cor!")
        case .colorBombHint:
            Translation(en: "Move a block to start a match.",
                        tr: "Eşleşme için bir bloğu hareket ettir.",
                        es: "Mueve un bloque para combinar.",
                        de: "Bewege einen Block zum Kombinieren.",
                        fr: "Déplace un bloc pour les combiner.",
                        ja: "ブロックを動かしてそろえよう。",
                        pt: "Mova um bloco para combinar.")
        case .freezePower:
            Translation(en: "Freeze!",
                        tr: "Zaman Dondu!",
                        es: "¡Congelación!",
                        de: "Freeze!",
                        fr: "Gel !",
                        ja: "フリーズ！",
                        pt: "Congelamento!")
        case .extraTimePower:
            Translation(en: "+5 seconds!",
                        tr: "+5 saniye!",
                        es: "¡+5 segundos!",
                        de: "+5 Sekunden!",
                        fr: "+5 secondes !",
                        ja: "＋5秒！",
                        pt: "+5 segundos!")
        case .frenzyPower:
            Translation(en: "3× Frenzy!",
                        tr: "3× Çılgınlık!",
                        es: "¡Frenesí ×3!",
                        de: "3× Punkterausch!",
                        fr: "Frénésie ×3 !",
                        ja: "スコア3倍！",
                        pt: "Frenesi ×3!")
        case .endlessBonusRules:
            Translation(en: "From level 5, Color Bomb turns all blocks one color. Move one to match. From level 26, Freeze stops drops for 5 seconds.",
                        tr: "5. seviyede Renk Bombası açılır. Tek renge dönen bloklardan birini hareket ettirip eşleştir. 26. seviyeden itibaren Dondurma, düşüşü 5 saniyeliğine durdurur.",
                        es: "Desde el nivel 5, la bomba pinta todos los bloques del mismo color. Mueve uno para combinar. Desde el nivel 26, congela la caída 5 s.",
                        de: "Ab Level 5 färbt die Farbbombe alle Blöcke gleich. Bewege einen zum Kombinieren. Ab Level 26 stoppt Frost den Fall für 5 s.",
                        fr: "Dès le niveau 5, la bombe unifie la couleur des blocs. Déplace un bloc pour les associer. Dès le niveau 26, le gel arrête la chute pendant 5 s.",
                        ja: "レベル5からカラーボムで全ブロックが同色に。1つ動かしてそろえよう。レベル26からフリーズで5秒間落下を停止。",
                        pt: "A partir do nível 5, a bomba deixa os blocos da mesma cor. Mova um para combinar. A partir do nível 26, o gelo trava as quedas por 5 s.")
        case .blitzBonusRules:
            Translation(en: "Tap flying bonuses to add 5 seconds or triple your points for 7 seconds.",
                        tr: "Uçan bonuslara dokunarak 5 saniye ekle veya 7 saniye boyunca puanlarını üçe katla.",
                        es: "Toca los bonus voladores para sumar 5 segundos o triplicar tus puntos durante 7 segundos.",
                        de: "Tippe auf fliegende Boni für 5 Extrasekunden oder 7 Sekunden lang dreifache Punkte.",
                        fr: "Touche les bonus volants pour ajouter 5 secondes ou tripler tes points pendant 7 secondes.",
                        ja: "飛んでくるボーナスをタップして5秒追加、または7秒間スコア3倍！",
                        pt: "Toque nos bônus voadores para ganhar 5 segundos ou triplicar seus pontos por 7 segundos.")
        case .privacyPolicy:
            Translation(en: "Privacy policy",
                        tr: "Gizlilik politikası",
                        es: "Política de privacidad",
                        de: "Datenschutzrichtlinie",
                        fr: "Politique de confidentialité",
                        ja: "プライバシーポリシー",
                        pt: "Política de privacidade")
        case .privacyOnline:
            Translation(en: "Read online",
                        tr: "Çevrimiçi oku",
                        es: "Leer en línea",
                        de: "Online lesen",
                        fr: "Lire en ligne",
                        ja: "オンラインで読む",
                        pt: "Ler online")
        case .gameCenterPrivacy:
            Translation(en: "Apple Game Center privacy",
                        tr: "Apple Game Center gizlilik bildirimi",
                        es: "Privacidad de Apple Game Center",
                        de: "Apple Game Center Datenschutz",
                        fr: "Confidentialité Apple Game Center",
                        ja: "Apple Game Center のプライバシー",
                        pt: "Privacidade do Apple Game Center")
        case .privacyDetails:
            Translation(en: "DropRush! has no ads, tracking, analytics SDK or developer server. Settings, motion, timing, saved runs and play statistics stay on this device. Statistics include tutorial completion, round length, modes, losses, replays and return visits.\n\nIf you enable iCloud, your stars, collection, career, achievements, streaks and scores merge in your private Apple account. Pausing sync keeps both copies.\n\nGame Center is optional. Apple processes scores, achievements, player IDs, display names and rankings. Other players may see results. Pending submissions are saved locally. You choose what to share. Delete the app to remove local data. Manage backups, iCloud and Game Center with Apple. For support, contact Talha Ateş above.",
                        tr: "DropRush! reklam, takip, analiz SDK’sı veya geliştirici sunucusu kullanmaz. Ayarlar, hareket ve zamanlama verileri, kayıtlı tur ve oyun istatistikleri cihazında kalır. Öğreticiyi tamamlama, tur süresi, modlar, kayıplar, tekrarlar ve geri dönüşler burada tutulur.\n\niCloud’u açarsan yıldızların, koleksiyonun, kariyerin, başarımların, serilerin ve skorların özel iCloud alanında birleştirilir. Eşzamanlamayı duraklatırsan iki kopya da korunur.\n\nGame Center isteğe bağlıdır. Apple skorları, başarımları, oyuncu kimliklerini, görünen adları ve sıralamaları işler. Sonuçları başka oyuncular görebilir. Bekleyen gönderimler cihazında saklanır. Neyi paylaşacağını sen seçersin. Uygulamayı silmek yerel verileri kaldırır. Yedekleri, iCloud ve Game Center verilerini Apple ayarlarından yönetebilirsin. Destek için yukarıdaki bağlantılardan Talha Ateş’e ulaşabilirsin.",
                        es: "DropRush! no usa anuncios, rastreo, SDK de análisis ni servidores propios. Los ajustes, el movimiento, los tiempos, las partidas guardadas y las estadísticas de tutorial, duración, modos, derrotas, repeticiones y visitas quedan en el dispositivo.\n\nSi activas iCloud, tus estrellas, colección, carrera, logros, rachas y puntuaciones se combinan en tu cuenta privada. Pausar conserva ambas copias.\n\nGame Center es opcional. Apple procesa puntuaciones, logros, identificadores, nombres y clasificaciones. Otros jugadores pueden ver resultados. Los envíos pendientes se guardan aquí. Tú decides qué compartir. Borra la app para eliminar los datos locales. Gestiona copias, iCloud y Game Center con Apple. Contacta con Talha Ateş mediante los enlaces de arriba.",
                        de: "DropRush! nutzt keine Werbung, Tracking, Analyse-SDKs oder eigenen Server. Einstellungen, Bewegung, Zeitmessung, Spielstände und Statistiken zu Tutorial, Rundenzeit, Modi, Niederlagen, Wiederholungen und Besuchen bleiben auf diesem Gerät.\n\nMit iCloud werden Sterne, Sammlung, Karriere, Erfolge, Serien und Rekorde in deiner privaten iCloud zusammengeführt. Beim Pausieren bleiben beide Kopien erhalten.\n\nGame Center ist optional. Apple verarbeitet Punkte, Erfolge, Spieler-IDs, Namen und Ranglisten. Ergebnisse können für andere sichtbar sein. Ausstehende Meldungen bleiben lokal. Du entscheidest, was du teilst. Lösche die App, um lokale Daten zu entfernen. Backups, iCloud und Game Center verwaltest du bei Apple. Kontakt zu Talha Ateş über die Links oben.",
                        fr: "DropRush! est sans publicité, suivi, SDK d’analyse ni serveur du développeur. Réglages, mouvements, mesures du temps, sauvegardes et statistiques sur le tutoriel, la durée, les modes, les défaites, les replays et les visites restent sur cet appareil.\n\nSi tu actives iCloud, étoiles, collection, carrière, succès, séries et scores sont regroupés dans ton iCloud privé. Une pause conserve les deux copies.\n\nGame Center est facultatif. Apple traite scores, succès, identifiants, noms et classements. Les autres joueurs peuvent voir les résultats. Les envois en attente sont conservés ici. Tu choisis quoi partager. Supprimer l’app efface les données locales. Gère les sauvegardes, iCloud et Game Center chez Apple. Contacte Talha Ateş via les liens ci-dessus.",
                        ja: "DropRush! は広告、トラッキング、分析SDK、開発者サーバーを使用しません。設定、動き、時間計測、中断データ、チュートリアル完了、プレイ時間、モード、敗北、再プレイ、再訪の統計は端末内に保存されます。\n\niCloudを有効にすると、星、コレクション、キャリア、実績、連続記録、スコアが個人用iCloudで統合されます。同期を一時停止しても両方のデータは残ります。\n\nGame Centerの利用は任意です。Appleはスコア、実績、プレイヤーID、表示名、順位を処理します。他のプレイヤーに結果が表示される場合があります。未送信の記録は端末に残ります。共有内容は自分で選べます。アプリを削除すると端末のデータが消えます。バックアップ、iCloud、Game CenterはAppleで管理してください。お問い合わせは上記のリンクからTalha Ateşまで。",
                        pt: "DropRush! não usa anúncios, rastreamento, SDK de análise nem servidor próprio. Ajustes, movimento, tempo, partidas salvas e estatísticas de tutorial, duração, modos, derrotas, repetições e retornos ficam neste dispositivo.\n\nSe você ativar o iCloud, estrelas, coleção, carreira, conquistas, sequências e pontuações serão combinadas no seu iCloud privado. Pausar mantém as duas cópias.\n\nO Game Center é opcional. A Apple processa pontuações, conquistas, IDs, nomes e classificações. Outros jogadores podem ver resultados. Envios pendentes ficam aqui. Você escolhe o que compartilhar. Excluir o app remove os dados locais. Gerencie backups, iCloud e Game Center com a Apple. Fale com Talha Ateş pelos links acima.")
        case .about:
            Translation(en: "About", tr: "Hakkında", es: "Acerca de", de: "Über",
                        fr: "À propos", ja: "このゲームについて", pt: "Sobre")
        case .developer:
            Translation(en: "Developer", tr: "Geliştirici", es: "Desarrollador", de: "Entwickler",
                        fr: "Développeur", ja: "開発者", pt: "Desenvolvedor")
        case .versionBuild:
            Translation(en: "v{0} (Build {1})", tr: "v{0} (Derleme {1})", es: "v{0} (Compilación {1})",
                        de: "v{0} (Build {1})", fr: "v{0} (Build {1})", ja: "v{0}（ビルド {1}）",
                        pt: "v{0} (Compilação {1})")
        case .colorSymbols:
            Translation(en: "Color vision symbols", tr: "Renk körlüğü sembolleri", es: "Símbolos para daltonismo",
                        de: "Symbole bei Farbsehschwäche", fr: "Symboles pour le daltonisme", ja: "色覚補助記号", pt: "Símbolos para daltonismo")
        case .tutorial:
            Translation(en: "How to play",
                        tr: "Nasıl oynanır?",
                        es: "Cómo jugar",
                        de: "Spielanleitung",
                        fr: "Comment jouer",
                        ja: "遊び方",
                        pt: "Como jogar")
        case .skip:
            Translation(en: "Skip",
                        tr: "Atla",
                        es: "Saltar",
                        de: "Überspringen",
                        fr: "Passer",
                        ja: "スキップ",
                        pt: "Pular")
        case .done:
            Translation(en: "Done",
                        tr: "Tamam",
                        es: "Listo",
                        de: "Fertig",
                        fr: "Terminé",
                        ja: "完了",
                        pt: "Concluir")
        case .continueStep:
            Translation(en: "Continue",
                        tr: "Devam et",
                        es: "Continuar",
                        de: "Weiter",
                        fr: "Continuer",
                        ja: "次へ",
                        pt: "Continuar")
        case .menuProgress:
            Translation(en: "Progress",
                        tr: "İlerleme",
                        es: "Progreso",
                        de: "Fortschritt",
                        fr: "Progression",
                        ja: "進捗",
                        pt: "Progresso")
        case .play:
            Translation(en: "Play",
                        tr: "Oyna",
                        es: "Jugar",
                        de: "Spielen",
                        fr: "Jouer",
                        ja: "プレイ",
                        pt: "Jogar")
        case .close:
            Translation(en: "Close",
                        tr: "Kapat",
                        es: "Cerrar",
                        de: "Schließen",
                        fr: "Fermer",
                        ja: "閉じる",
                        pt: "Fechar")
        case .back:
            Translation(en: "Back",
                        tr: "Geri",
                        es: "Atrás",
                        de: "Zurück",
                        fr: "Retour",
                        ja: "戻る",
                        pt: "Voltar")
        case .newBadge:
            Translation(en: "New!",
                        tr: "Yeni!",
                        es: "¡Nuevo!",
                        de: "Neu!",
                        fr: "Nouveau !",
                        ja: "新着！",
                        pt: "Novo!")
        case .unlockCollectionIntro:
            Translation(en: "You earned your first star! Spend stars in Collection to unlock block themes, trails, bursts and fields.",
                        tr: "İlk yıldızını kazandın! Koleksiyon’da yıldızlarınla yeni blok temaları, kuyruklar, patlamalar ve alanlar açabilirsin.",
                        es: "¡Ganaste tu primera estrella! Usa tus estrellas en Colección para desbloquear temas, estelas, explosiones y tableros.",
                        de: "Du hast deinen ersten Stern verdient! Schalte in der Sammlung mit Sternen Designs, Spuren, Explosionen und Felder frei.",
                        fr: "Tu as gagné ta première étoile ! Débloque thèmes, traînées, explosions et plateaux dans Collection.",
                        ja: "最初のスターを獲得！コレクションで星を使ってテーマやエフェクトを解放しよう。",
                        pt: "Você ganhou sua primeira estrela! Use estrelas na Coleção para liberar temas, rastros, explosões e tabuleiros.")
        case .unlockCareerWeeklyIntro:
            Translation(en: "Events unlocked! Compete under new rules each week.",
                        tr: "Etkinlikler açıldı! Her hafta farklı kurallarla yarış.",
                        es: "¡Eventos desbloqueados! Compite con reglas nuevas cada semana.",
                        de: "Events freigeschaltet! Spiele jede Woche mit neuen Regeln.",
                        fr: "Événements débloqués ! De nouvelles règles chaque semaine.",
                        ja: "イベントが解放されました！毎週違うルールで競おう。",
                        pt: "Eventos liberados! Compita com novas regras toda semana.")
        case .steer:
            Translation(en: "Tilt right or drag the falling block to the target.",
                        tr: "Telefonu sağa eğ veya düşen bloğu hedefe sürükle.",
                        es: "Inclina a la derecha o arrastra el bloque al objetivo.",
                        de: "Neige nach rechts oder ziehe den Block ins Ziel.",
                        fr: "Incline à droite ou fais glisser le bloc vers la cible.",
                        ja: "右に傾けるか、落ちるブロックを的にドラッグしよう。",
                        pt: "Incline para a direita ou arraste o bloco até o alvo.")
        case .dragOnly:
            Translation(en: "Drag the falling block to the target.",
                        tr: "Düşen bloğu hedefe sürükle.",
                        es: "Arrastra el bloque al objetivo.",
                        de: "Ziehe den fallenden Block ins Ziel.",
                        fr: "Fais glisser le bloc vers la cible.",
                        ja: "落ちるブロックを的にドラッグしよう。",
                        pt: "Arraste o bloco até o alvo.")
        case .matchThree:
            Translation(en: "Drop the block between the two of the same color.",
                        tr: "Bloğu aynı renkteki iki bloğun arasına bırak.",
                        es: "Suelta el bloque entre los dos del mismo color.",
                        de: "Setze den Block zwischen die beiden gleichfarbigen Blöcke.",
                        fr: "Place le bloc entre les deux de même couleur.",
                        ja: "同じ色の2個の間にブロックを置こう。",
                        pt: "Solte o bloco entre os dois da mesma cor.")
        case .matchFour:
            Translation(en: "Fill the gap to match four and blast a cross.",
                        tr: "Boşluğu doldur. Dörtlüyle satırı ve sütunu temizle.",
                        es: "Completa cuatro para borrar la fila y la columna.",
                        de: "Fülle die Lücke. Vier räumen Reihe und Spalte ab.",
                        fr: "Aligne quatre blocs pour effacer la ligne et la colonne.",
                        ja: "隙間を埋めて4個つなげ、縦横を消そう。",
                        pt: "Complete quatro para limpar a linha e a coluna.")
        case .matchFive:
            Translation(en: "Join five to clear the whole board!",
                        tr: "Beşliyi tamamla, tüm tahtayı temizle!",
                        es: "¡Une cinco para limpiar el tablero!",
                        de: "Verbinde fünf und räume das ganze Feld ab!",
                        fr: "Aligne cinq blocs pour vider le plateau !",
                        ja: "5個つなげて全消ししよう！",
                        pt: "Junte cinco para limpar o tabuleiro!")
        case .touchLine:
            Translation(en: "Drag the block up to the red line. Try it here safely.",
                        tr: "Bloğu kırmızı çizgiye sürükle. Burada denemek serbest!",
                        es: "Arrastra el bloque a la línea roja. ¡Aquí puedes probar!",
                        de: "Ziehe den Block zur roten Linie. Hier kannst du üben!",
                        fr: "Fais glisser le bloc jusqu’à la ligne rouge pour essayer.",
                        ja: "練習だよ。ブロックを赤い線まで上げよう。",
                        pt: "Arraste o bloco até a linha vermelha. Aqui é só treino!")
        case .nice:
            Translation(en: "Right on target!",
                        tr: "Tam isabet!",
                        es: "¡En el blanco!",
                        de: "Volltreffer!",
                        fr: "En plein dans le mille !",
                        ja: "大成功！",
                        pt: "Na mosca!")
        case .chainTip:
            Translation(en: "Three pop! Match again quickly for a combo.",
                        tr: "Üçlü patladı! Hızla tekrar eşleştir, kombo yap.",
                        es: "¡Trío! Combina de nuevo rápido para lograr un combo.",
                        de: "Drei platzen! Verbinde schnell erneut für eine Kombo.",
                        fr: "Bravo ! Enchaîne vite pour faire un combo.",
                        ja: "3個消えた！すぐ次を消すとコンボ！",
                        pt: "Três estouraram! Combine de novo rápido para fazer um combo.")
        case .crossTip:
            Translation(en: "Cross Blast! One row and one column cleared.",
                        tr: "Artı patlaması! Bir satır ve bir sütun temizlendi.",
                        es: "¡Explosión en cruz! Fila y columna eliminadas.",
                        de: "Kreuzexplosion! Reihe und Spalte sind frei.",
                        fr: "Explosion en croix ! Ligne et colonne effacées.",
                        ja: "十字爆発！縦と横が消えた！",
                        pt: "Explosão em cruz! Linha e coluna eliminadas.")
        case .lineTip:
            Translation(en: "In Endless, you lose a life. In Blitz and Daily, rescue blocks in 3 s.",
                        tr: "Sınırsız modda bir can gider. Blitz ve günlük oyunda bloğu 3 sn içinde kurtar.",
                        es: "En infinito pierdes una vida. En Blitz y el reto diario tienes 3 s para salvar el bloque.",
                        de: "Im Endlosmodus verlierst du ein Leben. In Blitz und Tagesfolge hast du 3 s zur Rettung.",
                        fr: "En mode infini, tu perds une vie. En Blitz et défi du jour, tu as 3 s pour sauver le bloc.",
                        ja: "エンドレスではライフが1減るよ。ブリッツとデイリーでは3秒以内に戻そう。",
                        pt: "No infinito você perde uma vida. No Blitz e no diário, resgate o bloco em 3 s.")
        case .starsGuide:
            Translation(en: "Earn stars from daily check-ins, missions and flying stars.",
                        tr: "Günlük girişler, görevler ve uçan yıldızlarla yıldız kazan.",
                        es: "Gana estrellas con accesos diarios, misiones y estrellas voladoras.",
                        de: "Verdiene Sterne durch tägliche Logins, Missionen und fliegende Sterne.",
                        fr: "Gagne des étoiles grâce aux connexions, missions et étoiles volantes.",
                        ja: "毎日ログイン、ミッション、飛んでくる星でスターを集めよう。",
                        pt: "Ganhe estrelas com acessos diários, missões e estrelas voadoras.")
        case .starsGuideTip:
            Translation(en: "Spend stars on cosmetics anytime. Your lifetime star total never decreases.",
                        tr: "Yıldızlarını istediğin zaman kozmetiklerde harca. Toplam kazandığın yıldız sayısı hiç düşmez.",
                        es: "Gasta estrellas en cosméticos cuando quieras. Tu total histórico nunca baja.",
                        de: "Gib Sterne jederzeit für Designs aus. Deine Gesamtzahl sinkt nie.",
                        fr: "Dépense tes étoiles pour personnaliser le jeu. Ton total cumulé ne baisse jamais.",
                        ja: "スターはいつでもアイテム解放に使えるよ。獲得合計は減りません。",
                        pt: "Use estrelas em cosméticos quando quiser. Seu total acumulado nunca diminui.")
        case .missionsGuide:
            Translation(en: "Complete three new daily missions every day for star rewards.",
                        tr: "Her gün üç yeni günlük görevi tamamla ve yıldız ödülleri kazan.",
                        es: "Completa tres misiones diarias cada día para ganar estrellas.",
                        de: "Schließe jeden Tag drei Tagesmissionen ab und sichere dir Sterne.",
                        fr: "Termine trois nouvelles missions chaque jour pour remporter des étoiles.",
                        ja: "毎日更新される3つのミッションを達成してスターをもらおう。",
                        pt: "Conclua três novas missões diárias todos os dias para ganhar estrelas.")
        case .missionsGuideTip:
            Translation(en: "Rewards credit automatically as you play. Finish all three for an extra bonus star!",
                        tr: "Ödüller oynadıkça otomatik eklenir. Üç görevi de bitirerek ekstra bonus yıldız kazan!",
                        es: "Las recompensas se acreditan al jugar. ¡Completa las tres para una estrella extra!",
                        de: "Belohnungen werden beim Spielen gutgeschrieben. Alle drei bringen einen Bonusstern!",
                        fr: "Les récompenses s’ajoutent automatiquement. Termine les trois pour une étoile bonus !",
                        ja: "報酬はプレイ中に自動で加算。3つ全部クリアでボーナススターも獲得！",
                        pt: "As recompensas entram automaticamente ao jogar. Conclua as três para ganhar uma estrela bônus!")
        case .collectionGuide:
            Translation(en: "Customize blocks, trails, bursts and fields in Collection.",
                        tr: "Koleksiyon’da blokları, kuyrukları, patlamaları ve oyun alanlarını özelleştir.",
                        es: "Personaliza bloques, estelas, explosiones y tableros en Colección.",
                        de: "Gestalte Blöcke, Spuren, Explosionen und Felder in der Sammlung.",
                        fr: "Personnalise blocs, traînées, explosions et plateaux dans Collection.",
                        ja: "コレクションでブロック、軌跡、バースト、フィールドをカスタマイズしよう。",
                        pt: "Personalize blocos, rastros, explosões e tabuleiros na Coleção.")
        case .collectionGuideTip:
            Translation(en: "Unlock cosmetics with stars, login streaks and weekly events. Revisit this guide anytime in Settings.",
                        tr: "Kozmetikleri yıldızlar, giriş serileri ve haftalık etkinliklerle aç. Bu rehbere istediğin zaman Ayarlar’dan ulaşabilirsin.",
                        es: "Desbloquea diseños con estrellas, rachas y eventos semanales. Vuelve a esta guía cuando quieras en Ajustes.",
                        de: "Schalte Designs mit Sternen, Serien und Wochenevents frei. Diese Anleitung findest du jederzeit in den Einstellungen.",
                        fr: "Débloque des styles avec tes étoiles, séries et événements. Retrouve ce guide à tout moment dans Réglages.",
                        ja: "スター、連続ログイン、週間イベントでアイテムを解放。設定からいつでも見返せます。",
                        pt: "Libere itens com estrelas, sequências e eventos semanais. Acesse este guia quando quiser em Configurações.")
        case .settings:
            Translation(en: "Settings",
                        tr: "Ayarlar",
                        es: "Ajustes",
                        de: "Einstellungen",
                        fr: "Réglages",
                        ja: "設定",
                        pt: "Configurações")
        case .language:
            Translation(en: "Language",
                        tr: "Dil",
                        es: "Idioma",
                        de: "Sprache",
                        fr: "Langue",
                        ja: "言語",
                        pt: "Idioma")
        case .endless:
            Translation(en: "Endless Flow",
                        tr: "Sınırsız Akış",
                        es: "Flujo infinito",
                        de: "Endlosmodus",
                        fr: "Flux infini",
                        ja: "エンドレス",
                        pt: "Fluxo infinito")
        case .blitz:
            Translation(en: "2-Minute Blitz",
                        tr: "2 Dakikalık Blitz",
                        es: "Blitz de 2 minutos",
                        de: "2-Minuten-Blitz",
                        fr: "Blitz de 2 minutes",
                        ja: "2分間ブリッツ",
                        pt: "Blitz de 2 minutos")
        case .weekly:
            Translation(en: "Events",
                        tr: "Etkinlikler",
                        es: "Eventos",
                        de: "Events",
                        fr: "Événements",
                        ja: "イベント",
                        pt: "Eventos")
        case .weeklyBest:
            Translation(en: "Weekly best",
                        tr: "Haftanın rekoru",
                        es: "Récord semanal",
                        de: "Wochenrekord",
                        fr: "Record de la semaine",
                        ja: "今週のベスト",
                        pt: "Recorde semanal")
        case .daily:
            Translation(en: "Daily Seed",
                        tr: "Günlük Meydan Okuma",
                        es: "Secuencia diaria",
                        de: "Tagesfolge",
                        fr: "Séquence du jour",
                        ja: "デイリーチャレンジ",
                        pt: "Sequência diária")
        case .endlessInfo:
            Translation(en: "5 lives · No time limit",
                        tr: "5 can · Sınırsız süre",
                        es: "5 vidas · Sin límite de tiempo",
                        de: "5 Leben · Kein Zeitlimit",
                        fr: "5 vies · Temps illimité",
                        ja: "ライフ5個・時間制限なし",
                        pt: "5 vidas · Tempo ilimitado")
        case .blitzInfo:
            Translation(en: "Earn extra time with combos",
                        tr: "Kombolarla ek süre kazan",
                        es: "Gana tiempo con combos",
                        de: "Mehr Zeit durch Kombos",
                        fr: "Gagne du temps avec les combos",
                        ja: "コンボで時間を延ばそう",
                        pt: "Ganhe tempo com combos")
        case .dailyInfo:
            Translation(en: "100 blocks · Same for everyone",
                        tr: "100 blok · Herkese aynı sıra",
                        es: "100 bloques · Mismo orden para todos",
                        de: "100 Blöcke · Gleiche Folge für alle",
                        fr: "100 blocs · Même ordre pour tous",
                        ja: "100ブロック・全員同じ順番",
                        pt: "100 blocos · Mesma ordem para todos")
        case .highScore:
            Translation(en: "High score",
                        tr: "En yüksek skor",
                        es: "Mejor puntuación",
                        de: "Bestpunktzahl",
                        fr: "Meilleur score",
                        ja: "ハイスコア",
                        pt: "Melhor pontuação")
        case .blitzBest:
            Translation(en: "Best Blitz score",
                        tr: "Blitz rekoru",
                        es: "Récord de Blitz",
                        de: "Blitz-Rekord",
                        fr: "Record Blitz",
                        ja: "ブリッツ最高スコア",
                        pt: "Recorde no Blitz")
        case .dailyBest:
            Translation(en: "Today’s best",
                        tr: "Günün rekoru",
                        es: "Récord de hoy",
                        de: "Tagesrekord",
                        fr: "Record du jour",
                        ja: "今日のベスト",
                        pt: "Recorde de hoje")
        case .startHint:
            Translation(en: "Starts the game",
                        tr: "Oyunu başlatır",
                        es: "Inicia la partida",
                        de: "Startet das Spiel",
                        fr: "Lance la partie",
                        ja: "ゲームを開始します",
                        pt: "Inicia a partida")
        case .audio:
            Translation(en: "Sound",
                        tr: "Ses",
                        es: "Sonido",
                        de: "Ton",
                        fr: "Son",
                        ja: "サウンド",
                        pt: "Som")
        case .music:
            Translation(en: "Music",
                        tr: "Müzik",
                        es: "Música",
                        de: "Musik",
                        fr: "Musique",
                        ja: "音楽",
                        pt: "Música")
        case .effects:
            Translation(en: "Sound effects",
                        tr: "Ses efektleri",
                        es: "Efectos de sonido",
                        de: "Soundeffekte",
                        fr: "Effets sonores",
                        ja: "効果音",
                        pt: "Efeitos sonoros")
        case .tilt:
            Translation(en: "Tilt settings",
                        tr: "Eğim ayarları",
                        es: "Inclinación",
                        de: "Neigung",
                        fr: "Inclinaison",
                        ja: "傾き設定",
                        pt: "Inclinação")
        case .tiltControl:
            Translation(en: "Tilt control",
                        tr: "Eğim kontrolü",
                        es: "Control por inclinación",
                        de: "Neigungssteuerung",
                        fr: "Contrôle par inclinaison",
                        ja: "傾き操作",
                        pt: "Controle por inclinação")
        case .sensitivity:
            Translation(en: "Sensitivity",
                        tr: "Hassasiyet",
                        es: "Sensibilidad",
                        de: "Empfindlichkeit",
                        fr: "Sensibilité",
                        ja: "感度",
                        pt: "Sensibilidade")
        case .low:
            Translation(en: "Low",
                        tr: "Düşük",
                        es: "Baja",
                        de: "Niedrig",
                        fr: "Faible",
                        ja: "低",
                        pt: "Baixa")
        case .normal:
            Translation(en: "Normal",
                        tr: "Normal",
                        es: "Normal",
                        de: "Normal",
                        fr: "Normale",
                        ja: "標準",
                        pt: "Normal")
        case .high:
            Translation(en: "High",
                        tr: "Yüksek",
                        es: "Alta",
                        de: "Hoch",
                        fr: "Élevée",
                        ja: "高",
                        pt: "Alta")
        case .enabled:
            Translation(en: "On",
                        tr: "Açık",
                        es: "Sí",
                        de: "An",
                        fr: "Oui",
                        ja: "オン",
                        pt: "Sim")
        case .disabled:
            Translation(en: "Off",
                        tr: "Kapalı",
                        es: "No",
                        de: "Aus",
                        fr: "Non",
                        ja: "オフ",
                        pt: "Não")
        case .hideOptions:
            Translation(en: "Hides options",
                        tr: "Seçenekleri gizler",
                        es: "Oculta las opciones",
                        de: "Blendet Optionen aus",
                        fr: "Masque les options",
                        ja: "オプションを隠します",
                        pt: "Oculta as opções")
        case .showOptions:
            Translation(en: "Shows options",
                        tr: "Seçenekleri gösterir",
                        es: "Muestra las opciones",
                        de: "Zeigt Optionen an",
                        fr: "Affiche les options",
                        ja: "オプションを表示します",
                        pt: "Mostra as opções")
        case .recenter:
            Translation(en: "Recenter tilt",
                        tr: "Eğimi merkezle",
                        es: "Centrar inclinación",
                        de: "Neigung zentrieren",
                        fr: "Recentrer l’inclinaison",
                        ja: "傾きをリセット",
                        pt: "Centralizar inclinação")
        case .pending:
            Translation(en: "Recenter pending",
                        tr: "Merkezleme bekliyor",
                        es: "Centrado pendiente",
                        de: "Zentrierung ausstehend",
                        fr: "Recentrage en attente",
                        ja: "リセット待機中",
                        pt: "Centralização pendente")
        case .home:
            Translation(en: "Main menu",
                        tr: "Ana menü",
                        es: "Menú principal",
                        de: "Hauptmenü",
                        fr: "Menu principal",
                        ja: "メインメニュー",
                        pt: "Menu principal")
        case .pause:
            Translation(en: "Pause",
                        tr: "Duraklat",
                        es: "Pausar",
                        de: "Pause",
                        fr: "Pause",
                        ja: "一時停止",
                        pt: "Pausar")
        case .paused:
            Translation(en: "Paused",
                        tr: "Duraklatıldı",
                        es: "En pausa",
                        de: "Pausiert",
                        fr: "En pause",
                        ja: "一時停止中",
                        pt: "Em pausa")
        case .resume:
            Translation(en: "Resume",
                        tr: "Devam et",
                        es: "Continuar",
                        de: "Fortsetzen",
                        fr: "Reprendre",
                        ja: "再開",
                        pt: "Continuar")
        case .newGame:
            Translation(en: "New game", tr: "Yeni Oyun", es: "Nueva partida",
                        de: "Neues Spiel", fr: "Nouvelle partie", ja: "新しいゲーム", pt: "Novo jogo")
        case .newRecord:
            Translation(en: "New record!", tr: "Yeni Rekor!", es: "¡Nuevo récord!",
                        de: "Neuer Rekord!", fr: "Nouveau record !", ja: "新記録！", pt: "Novo recorde!")
        case .hapticsSetting:
            Translation(en: "Vibration", tr: "Titreşim", es: "Vibración",
                        de: "Vibration", fr: "Vibrations", ja: "振動", pt: "Vibração")
        case .restart:
            Translation(en: "Restart",
                        tr: "Yeniden başlat",
                        es: "Reiniciar",
                        de: "Neu starten",
                        fr: "Recommencer",
                        ja: "最初から",
                        pt: "Reiniciar")
        case .replay:
            Translation(en: "Play again",
                        tr: "Yeniden oyna",
                        es: "Volver a jugar",
                        de: "Noch mal spielen",
                        fr: "Rejouer",
                        ja: "もう一度遊ぶ",
                        pt: "Jogar de novo")
        case .overflow:
            Translation(en: "Overflow in {0} s",
                        tr: "Taşmaya {0} sn",
                        es: "Desborde en {0} s",
                        de: "Überlauf in {0} s",
                        fr: "Débordement dans {0} s",
                        ja: "あと{0}秒であふれます",
                        pt: "Transborda em {0} s")
        case .boardFull:
            Translation(en: "Board overflow",
                        tr: "Tahta taştı",
                        es: "Tablero lleno",
                        de: "Spielfeld voll",
                        fr: "Plateau plein",
                        ja: "ブロックがあふれました",
                        pt: "Tabuleiro cheio")
        case .timeUp:
            Translation(en: "Time’s up!",
                        tr: "Süre doldu!",
                        es: "¡Se acabó el tiempo!",
                        de: "Zeit abgelaufen!",
                        fr: "Temps écoulé !",
                        ja: "タイムアップ！",
                        pt: "Tempo esgotado!")
        case .gameOver:
            Translation(en: "Game over",
                        tr: "Oyun bitti",
                        es: "Fin de la partida",
                        de: "Spiel vorbei",
                        fr: "Partie terminée",
                        ja: "ゲームオーバー",
                        pt: "Fim de jogo")
        case .score:
            Translation(en: "Score",
                        tr: "Skor",
                        es: "Puntos",
                        de: "Punkte",
                        fr: "Score",
                        ja: "スコア",
                        pt: "Pontos")
        case .finalScore:
            Translation(en: "Final score",
                        tr: "Final skor",
                        es: "Puntuación final",
                        de: "Endpunktzahl",
                        fr: "Score final",
                        ja: "最終スコア",
                        pt: "Pontuação final")
        case .time:
            Translation(en: "Time",
                        tr: "Süre",
                        es: "Tiempo",
                        de: "Zeit",
                        fr: "Temps",
                        ja: "時間",
                        pt: "Tempo")
        case .left:
            Translation(en: "Left",
                        tr: "Kalan",
                        es: "Resta",
                        de: "Rest",
                        fr: "Reste",
                        ja: "残り",
                        pt: "Falta")
        case .timeLeft:
            Translation(en: "Time left",
                        tr: "Kalan süre",
                        es: "Tiempo restante",
                        de: "Restzeit",
                        fr: "Temps restant",
                        ja: "残り時間",
                        pt: "Tempo restante")
        case .bestCombo:
            Translation(en: "Best combo",
                        tr: "En iyi kombo",
                        es: "Mejor combo",
                        de: "Beste Kombo",
                        fr: "Meilleur combo",
                        ja: "最大コンボ",
                        pt: "Melhor combo")
        case .timeEarned:
            Translation(en: "Time earned",
                        tr: "Kazanılan süre",
                        es: "Tiempo extra",
                        de: "Bonuszeit",
                        fr: "Temps gagné",
                        ja: "追加時間",
                        pt: "Tempo extra")
        case .seconds:
            Translation(en: "{0} s",
                        tr: "{0} sn",
                        es: "{0} s",
                        de: "{0} s",
                        fr: "{0} s",
                        ja: "{0}秒",
                        pt: "{0} s")
        case .dailyShort:
            Translation(en: "Daily",
                        tr: "Günlük",
                        es: "Diario",
                        de: "Täglich",
                        fr: "Du jour",
                        ja: "デイリー",
                        pt: "Diário")
        case .blitzShort:
            Translation(en: "Blitz",
                        tr: "Blitz",
                        es: "Blitz",
                        de: "Blitz",
                        fr: "Blitz",
                        ja: "ブリッツ",
                        pt: "Blitz")
        case .level:
            Translation(en: "Level {0}",
                        tr: "Seviye {0}",
                        es: "Nivel {0}",
                        de: "Level {0}",
                        fr: "Niveau {0}",
                        ja: "レベル{0}",
                        pt: "Nível {0}")
        case .levelShort:
            Translation(en: "Lv. {0}",
                        tr: "Sv. {0}",
                        es: "Nv. {0}",
                        de: "Lv. {0}",
                        fr: "Niv. {0}",
                        ja: "Lv.{0}",
                        pt: "Nv. {0}")
        case .colors:
            Translation(en: "{0} colors",
                        tr: "{0} renk",
                        es: "{0} colores",
                        de: "{0} Farben",
                        fr: "{0} couleurs",
                        ja: "{0}色",
                        pt: "{0} cores")
        case .blitzRules:
            Translation(en: "Each combo of ×2 or higher adds 0.5 s and 1 Fever point. Get 5 points for another 5 s. You have 3 s to move blocks below the line.",
                        tr: "×2 ve üstü her kombo 0,5 sn ve 1 Fever puanı kazandırır. 5 puanda 5 sn daha kazanırsın. Çizgiyi aşan blokları 3 sn içinde indir.",
                        es: "Cada combo de ×2 o más suma 0,5 s y 1 punto Fever. Con 5 puntos ganas 5 s más. Tienes 3 s para bajar los bloques que pasen la línea.",
                        de: "Jede Kombo ab ×2 bringt 0,5 s und 1 Fever-Punkt. Bei 5 Punkten gibt es 5 s extra. Hol die Blöcke in 3 s unter die Linie zurück.",
                        fr: "Chaque combo de ×2 ou plus rapporte 0,5 s et 1 point Fever. À 5 points, tu gagnes 5 s de plus. Tu as 3 s pour ramener les blocs sous la ligne.",
                        ja: "×2以上のコンボごとに0.5秒とフィーバー1ポイントを獲得。5ポイントでさらに5秒追加。線を越えたブロックは3秒以内に戻そう。",
                        pt: "Cada combo de ×2 ou mais dá 0,5 s e 1 ponto Fever. Com 5 pontos, ganhe mais 5 s. Traga os blocos de volta para baixo da linha em 3 s.")
        case .dailyRules:
            Translation(en: "Everyone gets the same four colors in the same order. Move blocks below the line within 3 s. You get 3 more seconds after the last drop.",
                        tr: "Herkese aynı dört renk ve aynı blok sırası. Çizgiyi aşan blokları 3 sn içinde indir. Son bloktan sonra 3 saniyen daha var.",
                        es: "Los cuatro colores y el orden son iguales para todos. Baja los bloques que pasen la línea en 3 s. Tras el último bloque tienes 3 s más.",
                        de: "Alle erhalten dieselben vier Farben in derselben Reihenfolge. Hol die Blöcke in 3 s unter die Linie zurück. Nach dem letzten Block bleiben dir noch 3 s.",
                        fr: "Les quatre couleurs et leur ordre sont les mêmes pour tous. Ramène les blocs sous la ligne en 3 s. Après le dernier bloc, il te reste 3 s.",
                        ja: "4色のブロックが全員同じ順番で落ちてきます。線を越えたブロックは3秒以内に戻そう。最後のブロックが出たら残り3秒です。",
                        pt: "Todos recebem as mesmas quatro cores na mesma ordem. Traga os blocos de volta para baixo da linha em 3 s. Após o último bloco, você tem mais 3 s.")
        case .blocks:
            Translation(en: "Blocks",
                        tr: "Blok",
                        es: "Bloques",
                        de: "Blöcke",
                        fr: "Blocs",
                        ja: "ブロック",
                        pt: "Blocos")
        case .drops:
            Translation(en: "Blocks dropped: {0}/{1}",
                        tr: "Gelen blok: {0}/{1}",
                        es: "Bloques caídos: {0}/{1}",
                        de: "Gefallene Blöcke: {0}/{1}",
                        fr: "Blocs tombés : {0}/{1}",
                        ja: "落下ブロック数：{0}/{1}",
                        pt: "Blocos que caíram: {0}/{1}")
        case .allBlocks:
            Translation(en: "100 blocks complete!",
                        tr: "100 blok tamam!",
                        es: "¡100 bloques completados!",
                        de: "100 Blöcke geschafft!",
                        fr: "100 blocs terminés !",
                        ja: "100ブロック達成！",
                        pt: "100 blocos concluídos!")
        case .newDaily:
            Translation(en: "New daily best!",
                        tr: "Yeni günlük rekor!",
                        es: "¡Nuevo récord diario!",
                        de: "Neuer Tagesrekord!",
                        fr: "Nouveau record du jour !",
                        ja: "本日の新記録！",
                        pt: "Novo recorde diário!")
        case .retry:
            Translation(en: "Try again",
                        tr: "Tekrar dene",
                        es: "Reintentar",
                        de: "Erneut versuchen",
                        fr: "Réessayer",
                        ja: "もう一度挑戦",
                        pt: "Tentar de novo")
        case .playToday:
            Translation(en: "Play today’s challenge",
                        tr: "Bugünün oyununa başla",
                        es: "Jugar el reto de hoy",
                        de: "Heutige Runde spielen",
                        fr: "Jouer au défi du jour",
                        ja: "今日のチャレンジに挑戦",
                        pt: "Jogar o desafio de hoje")
        case .rules:
            Translation(en: "Rules v{0}",
                        tr: "Kural v{0}",
                        es: "Reglas v{0}",
                        de: "Regeln v{0}",
                        fr: "Règles v{0}",
                        ja: "ルール v{0}",
                        pt: "Regras v{0}")
        case .complete:
            Translation(en: "Complete",
                        tr: "Tamamlandı",
                        es: "Completado",
                        de: "Geschafft",
                        fr: "Terminé",
                        ja: "クリア",
                        pt: "Concluído")
        case .share:
            Translation(en: "Share score",
                        tr: "Skoru paylaş",
                        es: "Compartir puntuación",
                        de: "Punkte teilen",
                        fr: "Partager le score",
                        ja: "スコアを共有",
                        pt: "Compartilhar pontuação")
        case .fever:
            Translation(en: "Fever",
                        tr: "Fever",
                        es: "Fever",
                        de: "Fever",
                        fr: "Fever",
                        ja: "フィーバー",
                        pt: "Fever")
        case .untilLevel:
            Translation(en: "Until level {0}",
                        tr: "Sv. {0} için kalan",
                        es: "Para el nivel {0}",
                        de: "Bis Level {0}",
                        fr: "Avant le niv. {0}",
                        ja: "レベル{0}まで",
                        pt: "Até o nível {0}")
        case .maxLevel:
            Translation(en: "Max level",
                        tr: "En yüksek seviye",
                        es: "Nivel máximo",
                        de: "Max. Level",
                        fr: "Niveau max.",
                        ja: "最高レベル",
                        pt: "Nível máximo")
        case .nextFactor:
            Translation(en: "Next multiplier",
                        tr: "Sonraki çarpan",
                        es: "Próx. multiplicador",
                        de: "Nächster Faktor",
                        fr: "Prochain bonus",
                        ja: "次の倍率",
                        pt: "Próx. multiplicador")
        case .maxBase:
            Translation(en: "Max base",
                        tr: "Maksimum taban",
                        es: "Base máxima",
                        de: "Max. Basis",
                        fr: "Base max.",
                        ja: "基本倍率上限",
                        pt: "Base máxima")
        case .lives:
            Translation(en: "Lives",
                        tr: "Can",
                        es: "Vidas",
                        de: "Leben",
                        fr: "Vies",
                        ja: "ライフ",
                        pt: "Vidas")
        case .next:
            Translation(en: "Next",
                        tr: "Sırada",
                        es: "Siguiente",
                        de: "Danach",
                        fr: "Suivant",
                        ja: "次",
                        pt: "Próximo")
        case .nextBlock:
            Translation(en: "Next block, {0}",
                        tr: "Sıradaki blok, {0}",
                        es: "Siguiente bloque, {0}",
                        de: "Nächster Block, {0}",
                        fr: "Bloc suivant, {0}",
                        ja: "次のブロック、{0}",
                        pt: "Próximo bloco, {0}")
        case .lastMatches:
            Translation(en: "Last matches, {0} s left",
                        tr: "Son eşleşmeler için {0} sn",
                        es: "Últimas combinaciones, quedan {0} s",
                        de: "Letzte Treffer, noch {0} s",
                        fr: "Dernières combinaisons, encore {0} s",
                        ja: "最後のマッチまで残り{0}秒",
                        pt: "Últimas combinações, restam {0} s")
        case .combo:
            Translation(en: "Combo",
                        tr: "Kombo",
                        es: "Combo",
                        de: "Kombo",
                        fr: "Combo",
                        ja: "コンボ",
                        pt: "Combo")
        case .comboFactor:
            Translation(en: "Combo multiplier {0}",
                        tr: "Kombo çarpanı {0}",
                        es: "Multiplicador de combo {0}",
                        de: "Kombo-Faktor {0}",
                        fr: "Multiplicateur de combo {0}",
                        ja: "コンボ倍率{0}",
                        pt: "Multiplicador de combo {0}")
        case .danger:
            Translation(en: "Danger",
                        tr: "Tehlike",
                        es: "Peligro",
                        de: "Gefahr",
                        fr: "Danger",
                        ja: "危険",
                        pt: "Perigo")
        case .opening:
            Translation(en: "Start",
                        tr: "Başlangıç",
                        es: "Inicio",
                        de: "Start",
                        fr: "Départ",
                        ja: "スタート",
                        pt: "Início")
        case .firstStage:
            Translation(en: "Stage 1",
                        tr: "Aşama 1",
                        es: "Fase 1",
                        de: "Stufe 1",
                        fr: "Étape 1",
                        ja: "ステージ1",
                        pt: "Fase 1")
        case .medium:
            Translation(en: "Medium",
                        tr: "Orta seviye",
                        es: "Nivel medio",
                        de: "Mittel",
                        fr: "Intermédiaire",
                        ja: "中級",
                        pt: "Nível médio")
        case .speedUp:
            Translation(en: "Speed up!",
                        tr: "Hızlan!",
                        es: "¡Más rápido!",
                        de: "Tempo hoch!",
                        fr: "Accélération !",
                        ja: "スピードアップ！",
                        pt: "Mais rápido!")
        case .hard:
            Translation(en: "Hard",
                        tr: "Zor seviye",
                        es: "Nivel difícil",
                        de: "Schwer",
                        fr: "Difficile",
                        ja: "上級",
                        pt: "Nível difícil")
        case .dangerZone:
            Translation(en: "Danger zone!",
                        tr: "Tehlike bölgesi!",
                        es: "¡Zona de peligro!",
                        de: "Gefahrenzone!",
                        fr: "Zone de danger !",
                        ja: "危険ゾーン！",
                        pt: "Zona de perigo!")
        case .newFactor:
            Translation(en: "New multiplier",
                        tr: "Yeni çarpan",
                        es: "Nuevo multiplicador",
                        de: "Neuer Faktor",
                        fr: "Nouveau multiplicateur",
                        ja: "新しい倍率",
                        pt: "Novo multiplicador")
        case .clear:
            Translation(en: "Board clear!",
                        tr: "Tahta temiz!",
                        es: "¡Tablero limpio!",
                        de: "Feld geräumt!",
                        fr: "Plateau vidé !",
                        ja: "全消し！",
                        pt: "Tabuleiro limpo!")
        case .mint:
            Translation(en: "Turquoise",
                        tr: "Turkuaz",
                        es: "Turquesa",
                        de: "Türkis",
                        fr: "Turquoise",
                        ja: "ターコイズ",
                        pt: "Turquesa")
        case .coral:
            Translation(en: "Red",
                        tr: "Kırmızı",
                        es: "Rojo",
                        de: "Rot",
                        fr: "Rouge",
                        ja: "赤",
                        pt: "Vermelho")
        case .violet:
            Translation(en: "Purple",
                        tr: "Mor",
                        es: "Morado",
                        de: "Violett",
                        fr: "Violet",
                        ja: "紫",
                        pt: "Roxo")
        case .honey:
            Translation(en: "Yellow",
                        tr: "Sarı",
                        es: "Amarillo",
                        de: "Gelb",
                        fr: "Jaune",
                        ja: "黄",
                        pt: "Amarelo")
        case .blue:
            Translation(en: "Blue",
                        tr: "Mavi",
                        es: "Azul",
                        de: "Blau",
                        fr: "Bleu",
                        ja: "青",
                        pt: "Azul")
        case .rose:
            Translation(en: "Pink",
                        tr: "Pembe",
                        es: "Rosa",
                        de: "Rosa",
                        fr: "Rose",
                        ja: "ピンク",
                        pt: "Rosa")
        case .green:
            Translation(en: "Green",
                        tr: "Yeşil",
                        es: "Verde",
                        de: "Grün",
                        fr: "Vert",
                        ja: "緑",
                        pt: "Verde")
        case .orange:
            Translation(en: "Orange",
                        tr: "Turuncu",
                        es: "Naranja",
                        de: "Orange",
                        fr: "Orange",
                        ja: "オレンジ",
                        pt: "Laranja")
        case .lime:
            Translation(en: "Lime green",
                        tr: "Limon yeşili",
                        es: "Verde lima",
                        de: "Limettengrün",
                        fr: "Vert citron",
                        ja: "黄緑",
                        pt: "Verde-limão")
        case .indigo:
            Translation(en: "Indigo",
                        tr: "İndigo",
                        es: "Índigo",
                        de: "Indigo",
                        fr: "Indigo",
                        ja: "藍色",
                        pt: "Índigo")
        case .ice:
            Translation(en: "Ice blue",
                        tr: "Buz mavisi",
                        es: "Azul hielo",
                        de: "Eisblau",
                        fr: "Bleu glacier",
                        ja: "アイスブルー",
                        pt: "Azul-gelo")
        }
    }
}

extension GameLanguage {
    func localizedArcade(_ en: String, _ tr: String, _ es: String, _ de: String,
                         _ fr: String, _ ja: String, _ pt: String) -> String {
        switch self {
        case .en: en
        case .tr: tr
        case .es: es
        case .de: de
        case .fr: fr
        case .ja: ja
        case .pt: pt
        }
    }

    func relayTip(_ type: Relay) -> String {
        type == .pulse
            ? localizedArcade("Match ◎ to pop 3 nearby", "◎ eşleştir, 3 komşuyu patlat", "Combina ◎ y rompe 3 cercanos",
                              "◎ trifft 3 Nachbarn", "Aligne ◎ pour casser 3 voisins", "◎ で近くの3個を消そう", "Combine ◎ e estoure 3 vizinhos")
            : localizedArcade("Match ↔ to pop 3 in its row", "↔ eşleştir, sıradan 3 blok sil", "Combina ↔ y rompe 3 en fila",
                              "↔ trifft 3 in der Reihe", "Aligne ↔ pour en casser 3 en ligne", "↔ で横の3個を消そう", "Combine ↔ e estoure 3 na linha")
    }
}
