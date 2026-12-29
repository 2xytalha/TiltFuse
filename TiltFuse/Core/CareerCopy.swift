// Seven explicit values on each line keep the local UI in step with Game Center.
enum CareerCopy: CaseIterable {
    case career, achievements, unlocked, dailyStreak, challenge, invite, yesterday, today, noYesterday, differences, local, changed, synced, syncPending, xpHint

    case levelRewards, profileFrames, nextReward, earnedStars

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
        return switch self {
        case .levelRewards:
            row("Level rewards", "Seviye ödülleri", "Recompensas de nivel", "Stufenbelohnungen",
                "Récompenses de niveau", "レベル報酬", "Recompensas de nível")
        case .profileFrames:
            row("Rank", "Rütbe", "Rango", "Rang", "Rang", "ランク", "Patente")
        case .nextReward:
            row("Next reward", "Sonraki ödül", "Próxima recompensa", "Nächste Belohnung",
                "Prochaine récompense", "次の報酬", "Próxima recompensa")
        case .earnedStars:
            row("Stars earned", "Kazanılan yıldız", "Estrellas ganadas", "Verdiente Sterne",
                "Étoiles gagnées", "獲得した星", "Estrelas ganhas")
        case .career:
            row("Career",
                "Kariyer",
                "Carrera",
                "Karriere",
                "Carrière",
                "キャリア",
                "Carreira")
        case .achievements:
            row("Achievements",
                "Başarımlar",
                "Logros",
                "Erfolge",
                "Succès",
                "実績",
                "Conquistas")
        case .unlocked:
            row("Achievement unlocked",
                "Başarım açıldı",
                "Logro desbloqueado",
                "Erfolg freigeschaltet",
                "Succès débloqué",
                "実績を解除",
                "Conquista desbloqueada")
        case .dailyStreak:
            row("Daily Seed streak",
                "Günlük meydan okuma serisi",
                "Racha de la secuencia diaria",
                "Tagesfolgen in Serie",
                "Défis du jour consécutifs",
                "デイリー連続クリア",
                "Sequência de desafios diários")
        case .challenge:
            row("Challenge a friend",
                "Arkadaşına meydan oku",
                "Reta a un amigo",
                "Freunde herausfordern",
                "Défier un ami",
                "友だちに挑戦",
                "Desafie um amigo")
        case .invite:
            row("Same drops, same rules. Can you beat my score today?",
                "Aynı bloklar, aynı kurallar. Bugünkü skorumu geçebilir misin?",
                "Mismos bloques, mismas reglas. ¿Puedes superar mi puntuación de hoy?",
                "Gleiche Blöcke, gleiche Regeln. Schlägst du heute meinen Rekord?",
                "Mêmes blocs, mêmes règles. Peux-tu battre mon score du jour ?",
                "同じブロック、同じルール。今日のスコアに挑戦しよう！",
                "Mesmos blocos, mesmas regras. Consegue superar minha pontuação de hoje?")
        case .yesterday:
            row("Yesterday · Worldwide",
                "Dün · Dünya sıralaması",
                "Ayer · Mundial",
                "Gestern · Weltweit",
                "Hier · Classement mondial",
                "昨日の世界ランキング",
                "Ontem · Mundial")
        case .today:
            row("Today",
                "Bugün",
                "Hoy",
                "Heute",
                "Aujourd’hui",
                "今日",
                "Hoje")
        case .noYesterday:
            row("No ranking available for yesterday.",
                "Dünün sıralaması mevcut değil.",
                "No hay clasificación de ayer.",
                "Keine Rangliste für gestern verfügbar.",
                "Le classement d’hier est indisponible.",
                "昨日のランキングはありません。",
                "Ranking de ontem indisponível.")
        case .differences:
            row("Friends · Your lead or gap",
                "Arkadaşlarınla puan farkın",
                "Diferencia con tus amigos",
                "Punkteabstand zu Freunden",
                "Écart avec tes amis",
                "友だちとの得点差",
                "Diferença para seus amigos")
        case .local:
            row("Achievements saved locally",
                "Başarımlar bu cihazda kayıtlı",
                "Logros guardados localmente",
                "Erfolge lokal gespeichert",
                "Succès enregistrés sur cet appareil",
                "実績を端末に保存済み",
                "Conquistas salvas no dispositivo")
        case .changed:
            row("Switch back to your original Game Center account to sync achievements.",
                "Başarımları eşitlemek için ilk Game Center hesabına dön.",
                "Vuelve a tu primera cuenta de Game Center para sincronizar los logros.",
                "Wechsle zum ursprünglichen Game Center-Account, um Erfolge zu synchronisieren.",
                "Reviens au compte Game Center d’origine pour synchroniser les succès.",
                "実績を同期するには元のGame Centerアカウントに切り替えてください。",
                "Volte à conta original do Game Center para sincronizar as conquistas.")
        case .synced:
            row("Game Center synced",
                "Game Center ile eşitlendi",
                "Game Center sincronizado",
                "Mit Game Center synchronisiert",
                "Game Center synchronisé",
                "Game Centerと同期済み",
                "Game Center sincronizado")
        case .syncPending:
            row("Game Center sync pending",
                "Game Center eşitlemesi bekliyor",
                "Sincronización con Game Center pendiente",
                "Game Center-Synchronisierung ausstehend",
                "Synchronisation Game Center en attente",
                "Game Centerの同期待ち",
                "Sincronização do Game Center pendente")
        case .xpHint:
            row("Finish rounds to earn XP for blocks, blasts and records. Each mission adds 30 XP and each achievement adds 50 XP.",
                "Tur bitirdiğinde patlattığın bloklar, özel patlamalar ve rekorların için XP kazanırsın. Her görev 30, her başarım 50 XP verir.",
                "Termina rondas para ganar XP por bloques, explosiones y récords. Cada misión suma 30 XP y cada logro, 50 XP.",
                "Schließe Runden ab, um XP für Blöcke, Explosionen und Rekorde zu erhalten. Jede Aufgabe bringt 30 XP und jeder Erfolg 50 XP.",
                "Termine des parties pour gagner de l’XP grâce aux blocs, explosions et records. Chaque mission rapporte 30 XP et chaque succès 50 XP.",
                "プレイを終えるとブロック、爆発、記録に応じてXPを獲得。ミッションは各30 XP、実績は各50 XP。",
                "Termine rodadas para ganhar XP por blocos, explosões e recordes. Cada missão dá 30 XP e cada conquista, 50 XP.")
        }
    }
}

extension CareerTitle {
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
        return switch self {
        case .rookie:
            row("Rookie",
                "Çaylak",
                "Principiante",
                "Neuling",
                "Débutant",
                "ルーキー",
                "Iniciante")
        case .matcher:
            row("Matcher",
                "Eşleştirici",
                "Combinador",
                "Kombinierer",
                "As des associations",
                "マッチャー",
                "Combinador")
        case .challenger:
            row("Challenger",
                "Meydan Okuyan",
                "Aspirante",
                "Herausforderer",
                "Challenger",
                "チャレンジャー",
                "Desafiante")
        case .expert:
            row("Expert",
                "Uzman",
                "Experto",
                "Experte",
                "Expert",
                "エキスパート",
                "Especialista")
        case .master:
            row("Master",
                "Usta",
                "Maestro",
                "Meister",
                "Maître",
                "マスター",
                "Mestre")
        case .chainTen:
            row("First Links",
                "İlk Halkalar",
                "Primeros eslabones",
                "Erste Glieder",
                "Premiers maillons",
                "最初の鎖",
                "Primeiros elos")
        case .chainMaster:
            row("Chain Master",
                "Zincir Ustası",
                "Maestro de cadenas",
                "Kettenmeister",
                "Maître des chaînes",
                "チェーンマスター",
                "Mestre das correntes")
        case .beatThousand:
            row("Find the Beat",
                "Ritmi Yakala",
                "Siente el ritmo",
                "Im Takt",
                "En rythme",
                "リズムに乗って",
                "Entre no ritmo")
        case .beatMaster:
            row("Perfect Tempo",
                "Kusursuz Tempo",
                "Tempo perfecto",
                "Perfektes Tempo",
                "Tempo parfait",
                "完璧なテンポ",
                "Ritmo perfeito")
        case .mergeRank:
            row("On the Board",
                "Sıralama Barajı",
                "En la tabla",
                "In der Rangliste",
                "Au classement",
                "ランクイン",
                "Na classificação")
        case .mergeCrown:
            row("Merge Crown",
                "Birleşme Tacı",
                "Corona de fusión",
                "Fusionskrone",
                "Couronne de fusion",
                "合体の王冠",
                "Coroa da fusão")
        case .rushLegend:
            row("Rush Legend",
                "Rush Efsanesi",
                "Leyenda Rush",
                "Rush-Legende",
                "Légende Rush",
                "ラッシュレジェンド",
                "Lenda Rush")
        }
    }
}

extension CareerBadge {
    var symbol: String {
        switch self {
        case .firstRush: "flag.checkered"
        case .chainReaction: "link"
        case .unstoppable: "flame.fill"
        case .blastOff: "plus"
        case .crossfire: "plus.viewfinder"
        case .cleanSweep: "sparkles"
        case .starfall: "sparkle"
        case .breaker: "square.grid.2x2.fill"
        case .demolition: "square.grid.3x3.fill"
        case .highRoller: "chart.line.uptrend.xyaxis"
        case .millionaire: "crown.fill"
        case .survivor: "shield.fill"
        case .overdrive: "speedometer"
        case .speedDemon: "bolt.fill"
        case .extraTime: "stopwatch.fill"
        case .perfectDay: "calendar.badge.checkmark"
        case .dedicated: "7.circle.fill"
        case .allRounder: "circle.grid.2x2.fill"
        case .collector: "paintpalette.fill"
        case .trendsetter: "wand.and.stars"
        case .regular: "calendar"
        case .taskmaster: "checklist"
        case .sevenStars: "star.circle.fill"
        case .personalBest: "trophy.fill"
        case .chainTen, .chainMaster: "puzzlepiece.fill"
        case .beatThousand, .beatMaster: "square.grid.2x2.fill"
        case .mergeRank, .mergeCrown: "number.square.fill"
        case .rushLegend: "medal.fill"
        }
    }

    func name(_ language: GameLanguage) -> String {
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
        return switch self {
        case .firstRush:
            row("First Rush",
                "İlk Tur",
                "Primer impulso",
                "Erster Anlauf",
                "Premier élan",
                "初チャレンジ",
                "Primeiro impulso")
        case .chainReaction:
            row("Chain Reaction",
                "Zincirleme Tepki",
                "Reacción en cadena",
                "Kettenreaktion",
                "Réaction en chaîne",
                "連鎖反応",
                "Reação em cadeia")
        case .unstoppable:
            row("Unstoppable",
                "Durdurulamaz",
                "Imparable",
                "Unaufhaltsam",
                "Inarrêtable",
                "止まらない勢い",
                "Imparável")
        case .blastOff:
            row("Blast Off",
                "İlk Artı",
                "Primer cruce",
                "Kreuzstart",
                "Premier croisement",
                "初の十字消し",
                "Primeira cruz")
        case .crossfire:
            row("Crossfire",
                "Çapraz Ateş",
                "Fuego cruzado",
                "Kreuzfeuer",
                "Feu croisé",
                "十字の達人",
                "Fogo cruzado")
        case .cleanSweep:
            row("Clean Sweep",
                "Tertemiz",
                "Barrido total",
                "Freies Feld",
                "Table rase",
                "一掃",
                "Limpeza total")
        case .starfall:
            row("Starfall",
                "Yıldız Yağmuru",
                "Lluvia de estrellas",
                "Sternenregen",
                "Pluie d’étoiles",
                "星降る空",
                "Chuva de estrelas")
        case .breaker:
            row("Block Breaker",
                "Blok Kıran",
                "Rompebloques",
                "Blockbrecher",
                "Brise-blocs",
                "ブロック崩し",
                "Quebra-blocos")
        case .demolition:
            row("Demolition",
                "Yıkım Ustası",
                "Demolición",
                "Abrissprofi",
                "Démolition",
                "解体の達人",
                "Demolição")
        case .highRoller:
            row("Six Figures",
                "Altı Hane",
                "Seis cifras",
                "Sechsstellig",
                "Six chiffres",
                "6桁の壁",
                "Seis dígitos")
        case .millionaire:
            row("Millionaire",
                "Milyoner",
                "Millonario",
                "Millionär",
                "Millionnaire",
                "ミリオネア",
                "Milionário")
        case .survivor:
            row("Survivor",
                "Dirençli",
                "Superviviente",
                "Überlebenskünstler",
                "Survie",
                "サバイバー",
                "Sobrevivente")
        case .overdrive:
            row("Overdrive",
                "Tam Gaz",
                "A toda máquina",
                "Vollgas",
                "À plein régime",
                "フルスピード",
                "A todo vapor")
        case .speedDemon:
            row("Speed Demon",
                "Hız Tutkunu",
                "Pura velocidad",
                "Tempo-Teufel",
                "As de la vitesse",
                "スピードスター",
                "Velocista")
        case .extraTime:
            row("Overtime",
                "Uzatmalar",
                "Prórroga",
                "Verlängerung",
                "Prolongation",
                "延長戦",
                "Prorrogação")
        case .perfectDay:
            row("Perfect Day",
                "Kusursuz Gün",
                "Día perfecto",
                "Perfekter Tag",
                "Journée parfaite",
                "完璧な一日",
                "Dia perfeito")
        case .dedicated:
            row("Dedicated",
                "Kararlı",
                "Constancia",
                "Dranbleiben",
                "Assiduité",
                "継続の力",
                "Dedicação")
        case .allRounder:
            row("All-Rounder",
                "Her Telden",
                "Todoterreno",
                "Alleskönner",
                "Polyvalence",
                "オールラウンダー",
                "Versatilidade")
        case .collector:
            row("Collector",
                "Koleksiyoncu",
                "Coleccionista",
                "Sammler",
                "Collectionneur",
                "コレクター",
                "Colecionador")
        case .trendsetter:
            row("Trendsetter",
                "Tarz Sahibi",
                "Pura moda",
                "Trendsetter",
                "Tendance",
                "おしゃれ上級者",
                "Estilo próprio")
        case .regular:
            row("Regular",
                "Müdavim",
                "Habitual",
                "Stammgast",
                "Fidélité",
                "常連",
                "Presença garantida")
        case .taskmaster:
            row("Taskmaster",
                "Görev Ustası",
                "Misión cumplida",
                "Aufgabenprofi",
                "Maître des missions",
                "ミッション名人",
                "Mestre das missões")
        case .sevenStars:
            row("Seven Stars",
                "Yedi Yıldız",
                "Siete estrellas",
                "Sieben Sterne",
                "Sept étoiles",
                "七つ星",
                "Sete estrelas")
        case .personalBest:
            row("Record Chaser",
                "Rekor Peşinde",
                "Cazarécords",
                "Rekordjagd",
                "Chasse aux records",
                "記録への挑戦",
                "Caça aos recordes")
        case .chainTen:
            row("First Links",
                "İlk Halkalar",
                "Primeros eslabones",
                "Erste Glieder",
                "Premiers maillons",
                "最初の鎖",
                "Primeiros elos")
        case .chainMaster:
            row("Chain Master",
                "Zincir Ustası",
                "Maestro de cadenas",
                "Kettenmeister",
                "Maître des chaînes",
                "チェーンマスター",
                "Mestre das correntes")
        case .beatThousand:
            row("Find the Beat",
                "Ritmi Yakala",
                "Siente el ritmo",
                "Im Takt",
                "En rythme",
                "リズムに乗って",
                "Entre no ritmo")
        case .beatMaster:
            row("Perfect Tempo",
                "Kusursuz Tempo",
                "Tempo perfecto",
                "Perfektes Tempo",
                "Tempo parfait",
                "完璧なテンポ",
                "Ritmo perfeito")
        case .mergeRank:
            row("On the Board",
                "Sıralama Barajı",
                "En la tabla",
                "In der Rangliste",
                "Au classement",
                "ランクイン",
                "Na classificação")
        case .mergeCrown:
            row("Merge Crown",
                "Birleşme Tacı",
                "Corona de fusión",
                "Fusionskrone",
                "Couronne de fusion",
                "合体の王冠",
                "Coroa da fusão")
        case .rushLegend:
            row("Rush Legend",
                "Rush Efsanesi",
                "Leyenda Rush",
                "Rush-Legende",
                "Légende Rush",
                "ラッシュレジェンド",
                "Lenda Rush")
        }
    }

    func detail(_ language: GameLanguage) -> String {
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
        return switch self {
        case .firstRush:
            row("Finish a round with a score.",
                "Puan alarak bir turu bitir.",
                "Termina una ronda con puntos.",
                "Beende eine Runde mit Punkten.",
                "Termine une partie avec des points.",
                "スコアを獲得して1回プレイを終えよう。",
                "Conclua uma rodada com pontos.")
        case .chainReaction:
            row("Reach a ×4 combo.",
                "×4 kombo yap.",
                "Consigue un combo de ×4.",
                "Schaffe eine ×4-Kombo.",
                "Réalise un combo ×4.",
                "4コンボを達成しよう。",
                "Faça um combo de ×4.")
        case .unstoppable:
            row("Reach a ×8 combo.",
                "×8 kombo yap.",
                "Consigue un combo de ×8.",
                "Schaffe eine ×8-Kombo.",
                "Réalise un combo ×8.",
                "8コンボを達成しよう。",
                "Faça um combo de ×8.")
        case .blastOff:
            row("Trigger a Cross Blast with four blocks.",
                "4 blokla bir artı patlaması yap.",
                "Activa una explosión en cruz con 4 bloques.",
                "Löse mit 4 Blöcken eine Kreuzexplosion aus.",
                "Déclenche une explosion en croix avec 4 blocs.",
                "ブロック4個で十字消しを発動しよう。",
                "Ative uma explosão em cruz com 4 blocos.")
        case .crossfire:
            row("Trigger 100 Cross Blasts.",
                "100 artı patlaması yap.",
                "Activa 100 explosiones en cruz.",
                "Löse 100 Kreuzexplosionen aus.",
                "Déclenche 100 explosions en croix.",
                "十字消しを100回発動しよう。",
                "Ative 100 explosões em cruz.")
        case .cleanSweep:
            row("Clear the board with 5 or more blocks.",
                "5 veya daha fazla blokla tahtayı temizle.",
                "Despeja el tablero con 5 bloques o más.",
                "Räume mit mindestens 5 Blöcken das Feld ab.",
                "Vide le plateau avec au moins 5 blocs.",
                "ブロック5個以上で盤面を全消ししよう。",
                "Limpe o tabuleiro com 5 ou mais blocos.")
        case .starfall:
            row("Trigger 25 Board Clears.",
                "Tahtayı 25 kez temizle.",
                "Despeja el tablero 25 veces.",
                "Räume das Feld 25-mal ab.",
                "Vide le plateau 25 fois.",
                "全消しを25回達成しよう。",
                "Limpe o tabuleiro 25 vezes.")
        case .breaker:
            row("Pop 1,000 blocks.",
                "1.000 blok patlat.",
                "Elimina 1000 bloques.",
                "Lass 1.000 Blöcke platzen.",
                "Fais éclater 1 000 blocs.",
                "ブロックを1,000個消そう。",
                "Estoure 1.000 blocos.")
        case .demolition:
            row("Pop 10,000 blocks.",
                "10.000 blok patlat.",
                "Elimina 10 000 bloques.",
                "Lass 10.000 Blöcke platzen.",
                "Fais éclater 10 000 blocs.",
                "ブロックを10,000個消そう。",
                "Estoure 10.000 blocos.")
        case .highRoller:
            row("Score 100,000 in one round.",
                "Bir turda 100.000 puan al.",
                "Logra 100 000 puntos en una ronda.",
                "Hole 100.000 Punkte in einer Runde.",
                "Marque 100 000 points en une partie.",
                "1回のプレイで10万点を獲得しよう。",
                "Faça 100.000 pontos em uma rodada.")
        case .millionaire:
            row("Score 1,000,000 in one round.",
                "Bir turda 1.000.000 puan al.",
                "Logra 1 000 000 de puntos en una ronda.",
                "Hole 1.000.000 Punkte in einer Runde.",
                "Marque 1 000 000 de points en une partie.",
                "1回のプレイで100万点を獲得しよう。",
                "Faça 1.000.000 de pontos em uma rodada.")
        case .survivor:
            row("Last 10 minutes in Endless Flow.",
                "Sınırsız Akış’ta 10 dakika dayan.",
                "Aguanta 10 minutos en Flujo infinito.",
                "Halte im Endlosmodus 10 Minuten durch.",
                "Tiens 10 minutes en Flux infini.",
                "エンドレスで10分間生き残ろう。",
                "Resista por 10 minutos no Fluxo infinito.")
        case .overdrive:
            row("Reach level 51 in Endless Flow.",
                "Sınırsız Akış’ta 51. seviyeye ulaş.",
                "Llega al nivel 51 en Flujo infinito.",
                "Erreiche Level 51 im Endlosmodus.",
                "Atteins le niveau 51 en Flux infini.",
                "エンドレスでレベル51に到達しよう。",
                "Chegue ao nível 51 no Fluxo infinito.")
        case .speedDemon:
            row("Score 40,000 in a Blitz round.",
                "Bir Blitz turunda 40.000 puan al.",
                "Logra 40 000 puntos en una ronda de Blitz.",
                "Hole 40.000 Punkte in einer Blitz-Runde.",
                "Marque 40 000 points en une partie de Blitz.",
                "ブリッツの1回のプレイで4万点を獲得しよう。",
                "Faça 40.000 pontos em uma rodada de Blitz.")
        case .extraTime:
            row("Play for 140 seconds in one Blitz round.",
                "Tek bir Blitz turunda 140 saniye oyna.",
                "Juega 140 segundos en una ronda de Blitz.",
                "Spiele eine Blitz-Runde lang 140 Sekunden.",
                "Joue 140 secondes en une seule partie de Blitz.",
                "ブリッツで1回のプレイを140秒続けよう。",
                "Jogue por 140 segundos em uma rodada de Blitz.")
        case .perfectDay:
            row("Finish all 100 drops in Daily Seed.",
                "Günlük Meydan Okuma’da 100 bloğu da tamamla.",
                "Completa las 100 caídas de la Secuencia diaria.",
                "Schaffe alle 100 Blöcke der Tagesfolge.",
                "Termine les 100 chutes de la Séquence du jour.",
                "デイリーチャレンジで100個のブロックを最後まで乗り切ろう。",
                "Conclua as 100 quedas da Sequência diária.")
        case .dedicated:
            row("Complete Daily Seed 7 days in a row.",
                "Günlük Meydan Okuma’yı 7 gün üst üste tamamla.",
                "Completa la Secuencia diaria 7 días seguidos.",
                "Schaffe die Tagesfolge an 7 Tagen in Folge.",
                "Termine la Séquence du jour 7 jours de suite.",
                "デイリーチャレンジを7日連続でクリアしよう。",
                "Conclua a Sequência diária por 7 dias seguidos.")
        case .allRounder:
            row("Finish a scoring round in each main mode and the weekly event.",
                "Üç ana modda ve haftalık etkinlikte puan alarak birer tur bitir.",
                "Termina una ronda con puntos en cada modo y en el evento semanal.",
                "Beende in jedem Modus und im Wochenevent je eine Runde mit Punkten.",
                "Termine une partie avec des points dans chaque mode et lors de l’événement de la semaine.",
                "3つのモードと週間イベントですべて得点してプレイを終えよう。",
                "Termine uma rodada com pontos em cada modo e no evento semanal.")
        case .collector:
            row("Unlock 8 cosmetic items.",
                "8 kozmetik öğenin kilidini aç.",
                "Desbloquea 8 objetos cosméticos.",
                "Schalte 8 Designs frei.",
                "Débloque 8 éléments cosmétiques.",
                "カスタマイズアイテムを8個解放しよう。",
                "Desbloqueie 8 itens cosméticos.")
        case .trendsetter:
            row("Unlock 18 cosmetic items.",
                "18 kozmetik öğenin kilidini aç.",
                "Desbloquea 18 objetos cosméticos.",
                "Schalte 18 Designs frei.",
                "Débloque 18 éléments cosmétiques.",
                "カスタマイズアイテムを18個解放しよう。",
                "Desbloqueie 18 itens cosméticos.")
        case .regular:
            row("Build a 14-day login streak.",
                "14 günlük giriş serisi yap.",
                "Consigue una racha de acceso de 14 días.",
                "Erreiche eine Anmeldeserie von 14 Tagen.",
                "Atteins une série de 14 jours de connexion.",
                "ログイン記録を14日まで伸ばそう。",
                "Alcance uma sequência de 14 dias de acesso.")
        case .taskmaster:
            row("Complete 30 daily missions.",
                "30 günlük görev tamamla.",
                "Completa 30 misiones diarias.",
                "Schließe 30 Tagesaufgaben ab.",
                "Termine 30 missions quotidiennes.",
                "デイリーミッションを30個達成しよう。",
                "Conclua 30 missões diárias.")
        case .sevenStars:
            row("Finish all three missions on 7 different days.",
                "7 farklı günde üç görevi de tamamla.",
                "Completa las tres misiones en 7 días distintos.",
                "Löse an 7 verschiedenen Tagen alle drei Aufgaben.",
                "Termine les trois missions sur 7 jours différents.",
                "7日分のミッションを毎日3つずつ達成しよう。",
                "Conclua as três missões em 7 dias diferentes.")
        case .personalBest:
            row("Set 10 personal bests in finished rounds.",
                "10 turu kişisel rekorla bitir.",
                "Termina 10 rondas con un récord personal.",
                "Beende 10 Runden mit persönlichem Rekord.",
                "Termine 10 parties avec un record personnel.",
                "自己ベストを出して10回プレイを終えよう。",
                "Termine 10 rodadas com um recorde pessoal.")
        case .chainTen:
            row("Solve 10 different Chain Rush levels.",
                "Zincir’de 10 farklı bölüm bitir.",
                "Resuelve 10 niveles distintos en Cadena.",
                "Löse 10 verschiedene Kettenrausch-Level.",
                "Termine 10 niveaux différents dans Cascade.",
                "チェインラッシュで異なる10ステージをクリアしよう。",
                "Conclua 10 fases diferentes em Corrente.")
        case .chainMaster:
            row("Solve 60 different Chain Rush levels.",
                "Zincir’de 60 farklı bölüm bitir.",
                "Resuelve 60 niveles distintos en Cadena.",
                "Löse 60 verschiedene Kettenrausch-Level.",
                "Termine 60 niveaux différents dans Cascade.",
                "チェインラッシュで異なる60ステージをクリアしよう。",
                "Conclua 60 fases diferentes em Corrente.")
        case .beatThousand:
            row("Score 1000 points in one Block Beat game.",
                "Blok Ritmi modunda tek oyunda 1000 puana ulaş.",
                "Consigue 1000 puntos en una partida de Ritmo de bloques.",
                "Hole 1000 Punkte in einer Runde Blocktakt.",
                "Marque 1000 points en une partie de Rythme de blocs.",
                "ブロックビートで1回のプレイで1000点を獲得しよう。",
                "Faça 1000 pontos em uma partida de Ritmo de blocos.")
        case .beatMaster:
            row("Score 5000 points in one Block Beat game.",
                "Blok Ritmi modunda tek oyunda 5000 puana ulaş.",
                "Consigue 5000 puntos en una partida de Ritmo de bloques.",
                "Hole 5000 Punkte in einer Runde Blocktakt.",
                "Marque 5000 points en une partie de Rythme de blocs.",
                "ブロックビートで1回のプレイで5000点を獲得しよう。",
                "Faça 5000 pontos em uma partida de Ritmo de blocos.")
        case .mergeRank:
            row("Score 2048 points in one 2048 game.",
                "2048 modunda tek oyunda 2048 puana ulaş.",
                "Consigue 2048 puntos en una partida de 2048.",
                "Hole 2048 Punkte in einer Runde 2048.",
                "Marque 2048 points en une partie de 2048.",
                "2048で1回のプレイで2048点を獲得しよう。",
                "Faça 2048 pontos em uma partida de 2048.")
        case .mergeCrown:
            row("Make a 2048 tile.",
                "2048 taşını oluştur.",
                "Crea una ficha de 2048.",
                "Bilde einen 2048-Stein.",
                "Crée une tuile 2048.",
                "2048のタイルを作ろう。",
                "Crie uma peça 2048.")
        case .rushLegend:
            row("Reach career level 100.",
                "Kariyerinde 100. seviyeye ulaş.",
                "Alcanza el nivel 100 de carrera.",
                "Erreiche Karrierestufe 100.",
                "Atteins le niveau de carrière 100.",
                "キャリアレベル100に到達しよう。",
                "Chegue ao nível 100 da carreira.")
        }
    }
}

extension GameLanguage {
    // A completed streak is a duration. The next login reward uses an ordinal.
    func streakLength(_ days: Int) -> String {
        let count = number(Int64(days))
        return switch self {
        case .en: count + (days == 1 ? " day" : " days")
        case .tr: count + " gün"
        case .es: count + (days == 1 ? " día" : " días")
        case .de: count + (days == 1 ? " Tag" : " Tage")
        case .fr: count + (days <= 1 ? " jour" : " jours")
        case .ja: count + "日"
        case .pt: count + (days <= 1 ? " dia" : " dias")
        }
    }
}
