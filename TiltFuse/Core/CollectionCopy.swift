import Foundation

private extension GameLanguage {
    func collectionRow(_ en: String, _ tr: String, _ es: String, _ de: String,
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
}

extension CosmeticCategory {
    func name(_ l: GameLanguage) -> String {
        switch self {
        case .blocks: l.collectionRow("Blocks", "Bloklar", "Bloques", "Blöcke", "Blocs", "ブロック", "Blocos")
        case .trails: l.collectionRow("Trails", "Kuyruklar", "Estelas", "Spuren", "Traînées", "軌跡", "Rastros")
        case .bursts: l.collectionRow("Bursts", "Patlamalar", "Explosiones", "Explosionen", "Explosions", "バースト", "Explosões")
        case .music: l(.music)
        case .sounds: l(.effects)
        case .fields: l.collectionRow("Fields", "Alanlar", "Tableros", "Felder", "Plateaux", "フィールド", "Tabuleiros")
        }
    }
}

extension Cosmetic {
    func name(_ l: GameLanguage) -> String {
        switch self {
        case .block(.classic), .trail(.classic), .burst(.classic), .field(.classic): l(.themeClassic)
        case .music(.classic), .sound(.classic): l(.themeClassic)
        case .music(.marimba): "Marimba"
        case .music(.orbit): l.collectionRow("Night Orbit", "Gece Yörüngesi", "Órbita nocturna", "Nachtorbit", "Orbite nocturne", "夜の軌道", "Órbita noturna")
        case .sound(.bubble): l.collectionRow("Bubble", "Kabarcık", "Burbuja", "Blase", "Bulle", "泡", "Bolha")
        case .sound(.wood): l.collectionRow("Wood", "Ahşap", "Madera", "Holz", "Bois", "木", "Madeira")
        case .block(.satin): l(.themeSatin)
        case .block(.crystal), .burst(.crystal): l(.themeCrystal)
        case .block(.neon): l(.themeNeon)
        case .block(.jelly): l(.themeJelly)
        case .block(.aurora): l(.themeAurora)
        case .block(.obsidian): l.collectionRow("Obsidian", "Obsidyen", "Obsidiana", "Obsidian", "Obsidienne", "黒曜石", "Obsidiana")
        case .block(.pearl): l.collectionRow("Pearl", "İnci", "Perla", "Perle", "Perle", "パール", "Pérola")
        case .block(.hologram): l.collectionRow("Hologram", "Hologram", "Holograma", "Hologramm", "Hologramme", "ホログラム", "Holograma")
        case .block(.opal): l.collectionRow("Opal", "Opal", "Ópalo", "Opal", "Opale", "オパール", "Opala")
        case .block(.prism): l.collectionRow("Prism", "Prizma", "Prisma", "Prisma", "Prisme", "プリズム", "Prisma")
        case .block(.crown): l.collectionRow("Crown", "Taç", "Corona", "Krone", "Couronne", "王冠", "Coroa")
        case .trail(.rainbow): l.collectionRow("Rainbow", "Gökkuşağı", "Arcoíris", "Regenbogen", "Arc-en-ciel", "虹", "Arco-íris")
        case .trail(.comet): l.collectionRow("Comet", "Kuyruklu Yıldız", "Cometa", "Komet", "Comète", "彗星", "Cometa")
        case .trail(.electric): l.collectionRow("Electric", "Şimşek", "Relámpago", "Blitz", "Éclair", "稲妻", "Relâmpago")
        case .trail(.borealis): l.collectionRow("Northern Lights", "Kuzey Işıkları", "Aurora boreal", "Nordlicht", "Aurore boréale", "極光", "Aurora boreal")
        case .trail(.pulse): l.collectionRow("Pulse", "Nabız", "Pulso", "Puls", "Pulsation", "パルス", "Pulso")
        case .trail(.slipstream): l.collectionRow("Slipstream", "Hava Akımı", "Rebufo", "Windschatten", "Sillage", "スリップストリーム", "Vácuo")
        case .trail(.solar): l.collectionRow("Solar Flare", "Güneş Alevi", "Fulguración solar", "Sonnensturm", "Éruption solaire", "太陽フレア", "Erupção solar")
        case .burst(.confetti): l.collectionRow("Confetti", "Konfeti", "Confeti", "Konfetti", "Confettis", "紙吹雪", "Confete")
        case .burst(.supernova): l.collectionRow("Supernova", "Süpernova", "Supernova", "Supernova", "Supernova", "超新星", "Supernova")
        case .burst(.lotus): l.collectionRow("Lotus", "Nilüfer", "Loto", "Lotus", "Lotus", "蓮", "Lótus")
        case .burst(.fireworks): l.collectionRow("Fireworks", "Havai Fişek", "Fuegos artificiales", "Feuerwerk", "Feu d’artifice", "花火", "Fogos de artifício")
        case .burst(.corona): l.collectionRow("Golden Halo", "Altın Hale", "Halo dorado", "Goldener Schein", "Halo doré", "金の光輪", "Halo dourado")
        case .field(.ocean): l.collectionRow("Ocean", "Okyanus", "Océano", "Ozean", "Océan", "海", "Oceano")
        case .field(.sunset): l.collectionRow("Sunset", "Gün Batımı", "Atardecer", "Abendrot", "Coucher de soleil", "夕暮れ", "Pôr do sol")
        case .field(.sakura): l.collectionRow("Sakura", "Sakura", "Cerezo en flor", "Kirschblüte", "Fleurs de cerisier", "桜", "Cerejeira")
        case .field(.orbit): l.collectionRow("Orbit", "Yörünge", "Órbita", "Umlaufbahn", "Orbite", "軌道", "Órbita")
        case .field(.twilight): l.collectionRow("Twilight", "Alacakaranlık", "Crepúsculo", "Dämmerung", "Crépuscule", "黄昏", "Crepúsculo")
        case .field(.palace): l.collectionRow("Sun Palace", "Güneş Sarayı", "Palacio del Sol", "Sonnenpalast", "Palais du soleil", "太陽の宮殿", "Palácio do Sol")
        }
    }
}

extension DailyMission {
    func title(_ l: GameLanguage) -> String {
        let goal = l.number(Int64(target))
        switch metric {
        case .matches: return l(.missionMatches)
        case .blocks: return l(.missionBlocks)
        case .specials: return l(.missionSpecials)
        case .combos: return l(.missionCombos)
        case .rounds: return l(.missionRounds)
        case .crosses: return l.collectionRow("Trigger Cross Blasts", "Artı patlaması yap", "Haz explosiones en cruz",
                                              "Kreuzexplosionen auslösen", "Déclenche des explosions en croix", "十字爆発を起こそう", "Crie explosões em cruz")
        case .clears: return l.collectionRow("Clear the board (5+)", "Tahtayı temizle (5+)", "Vacía el tablero (5+)",
                                            "Feld leeren (5+)", "Vide le plateau (5+)", "全消ししよう（5個以上）", "Limpe o tabuleiro (5+)")
        case .peak: return l.collectionRow("Reach a ×\(goal) combo", "×\(goal) kombo yap", "Logra un combo ×\(goal)",
                                          "×\(goal)-Kombo erreichen", "Atteins un combo ×\(goal)", "×\(goal)コンボを達成しよう", "Faça um combo ×\(goal)")
        case .endlessBlocks: return l == .tr ? "Sınırsız Akış’ta blok patlat" : l(.endless) + " · " + l(.missionBlocks)
        case .blitzCombos: return l == .tr ? "Blitz’de kombo yap" : l(.blitzShort) + " · " + l(.missionCombos)
        case .dailyMatches: return l == .tr ? "Günlük Meydan Okuma’da eşleşme yap" : l(.dailyShort) + " · " + l(.missionMatches)
        }
    }
}

enum CollectionCopy: CaseIterable {
    case balance, lifetime, spend, error, shield, spentShield, legend, setBonus, available
    case easy, medium, hard, streak, event, confirmation, missionsTab

    func text(_ l: GameLanguage) -> String {
        switch self {
        case .missionsTab: l.collectionRow("Missions", "Görevler", "Misiones", "Missionen", "Missions", "ミッション", "Missões")
        case .balance: l.collectionRow("Balance", "Bakiye", "Saldo", "Guthaben", "Solde", "残高", "Saldo")
        case .lifetime: l.collectionRow("Total earned", "Toplam kazanılan", "Total ganado", "Insgesamt verdient", "Total gagné", "獲得合計", "Total ganho")
        case .spend: l.collectionRow("Unlock", "Kilidi aç", "Desbloquear", "Freischalten", "Débloquer", "解放", "Desbloquear")
        case .error: l.collectionRow("Purchase couldn’t be confirmed. Check iCloud, your connection and your balance, then try again.",
                                     "Alım doğrulanamadı. iCloud’u, bağlantını ve bakiyeni kontrol edip tekrar dene.",
                                     "No se pudo confirmar la compra. Comprueba iCloud, tu conexión y el saldo e inténtalo de nuevo.",
                                     "Kauf nicht bestätigt. Prüfe iCloud, Verbindung und Guthaben und versuche es erneut.",
                                     "Achat non confirmé. Vérifie iCloud, ta connexion et ton solde, puis réessaie.",
                                     "購入を確認できませんでした。iCloudと通信状況、残高を確認して、もう一度お試しください。",
                                     "Não foi possível confirmar a compra. Confira o iCloud, sua conexão e seu saldo e tente novamente.")
        case .shield: l.collectionRow("One missed day is protected this month.", "Bu ay bir gün kaçırırsan serin korunur.",
                                      "Puedes faltar un día este mes.", "Ein Fehltag pro Monat ist geschützt.",
                                      "Tu peux manquer un jour ce mois-ci.", "今月は1日休んでも連続記録が続きます。", "Você pode faltar um dia neste mês.")
        case .spentShield: l.collectionRow("Streak protection used this month.", "Bu ayın seri koruması kullanıldı.",
                                           "Ya usaste la protección del mes.", "Serienschutz für diesen Monat verbraucht.",
                                           "Protection du mois utilisée.", "今月の連続記録保護は使用済みです。", "Proteção da sequência usada neste mês.")
        case .legend: l.collectionRow("Legendary set", "Efsanevi set", "Set legendario", "Legendäres Set",
                                      "Collection légendaire", "レジェンドセット", "Conjunto lendário")
        case .setBonus: l.collectionRow("Complete all three", "Üç görevi de tamamla", "Completa las tres", "Alle drei abschließen",
                                        "Termine les trois missions", "3つとも達成", "Conclua as três")
        case .available: l.collectionRow("Ready to unlock", "Açılabilir", "Disponible", "Freischaltbar", "À débloquer", "解放可能", "Disponível")
        case .easy: l.collectionRow("Easy", "Kolay", "Fácil", "Leicht", "Facile", "初級", "Fácil")
        case .medium: l.collectionRow("Medium", "Orta", "Media", "Mittel", "Intermédiaire", "中級", "Média")
        case .hard: l.collectionRow("Hard", "Zor", "Difícil", "Schwer", "Difficile", "上級", "Difícil")
        case .streak: l(.loginStreak)
        case .event: l.collectionRow("Weekly event", "Haftalık etkinlik", "Evento semanal", "Wochenevent", "Événement hebdomadaire", "週間イベント", "Evento semanal")
        case .confirmation: l.collectionRow("Spend stars and equip?", "Yıldız harcayıp kullanmak ister misin?", "¿Gastar estrellas y equipar?",
                                           "Sterne ausgeben und ausrüsten?", "Dépenser des étoiles et équiper ?", "スターを使って装備しますか？", "Gastar estrelas e equipar?")
        }
    }
}
