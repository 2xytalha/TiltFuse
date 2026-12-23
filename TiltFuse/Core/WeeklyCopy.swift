/// Compile-time arity keeps every new label in step with the seven app locales.
enum WeeklyCopy: CaseIterable {
    case title, short, play, countdown, days, conditions, reward, unlocked, target, ended
    case zeroGravity, rainbowRush, comboMadness, oneLife, speedStorm, bombFestival
    case gravityRule, rainbowRule, comboRule, lifeRule, stormRule, bombRule
    case gravityShort, rainbowShort, comboShort, lifeShort, stormShort, bombShort

    case bronze, silver, gold, earned, preview, tiers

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
        case .bronze:
            return row("Bronze", "Bronz", "Bronce", "Bronze", "Bronze", "ブロンズ", "Bronze")
        case .silver:
            return row("Silver", "Gümüş", "Plata", "Silber", "Argent", "シルバー", "Prata")
        case .gold:
            return row("Gold", "Altın", "Oro", "Gold", "Or", "ゴールド", "Ouro")
        case .earned:
            return row("Earned", "Kazanıldı", "Conseguido", "Verdient", "Obtenu", "獲得済み", "Conquistado")
        case .preview:
            return row("Preview • Rankings start 28 December (UTC)", "Ön etkinlik • Sıralama 28 Aralık'ta başlıyor (UTC)",
                       "Avance • Clasificación desde el 28 de diciembre (UTC)", "Vorschau • Rangliste ab 28. Dezember (UTC)",
                       "Aperçu • Classement dès le 28 décembre (UTC)", "プレビュー・ランキングは12月28日（UTC）開始",
                       "Prévia • Ranking a partir de 28 de dezembro (UTC)")
        case .tiers:
            return row("Reward tiers", "Ödül kademeleri", "Niveles de recompensa", "Belohnungsstufen",
                       "Paliers de récompense", "報酬ランク", "Níveis de recompensa")
        case .title: return language(.weekly)
        case .short:
            return row("Weekly", "Haftalık", "Semanal", "Woche", "Semaine", "週間", "Semanal")
        case .play:
            return row("Play event", "Etkinliğe katıl", "Jugar al evento", "Event starten",
                       "Participer", "イベントに参加", "Jogar evento")
        case .countdown:
            return row("Ends in", "Kalan süre", "Termina en", "Verbleibend",
                       "Temps restant", "残り時間", "Tempo restante")
        case .days:
            return row("d", "g", "d", "T", "j", "日", "d")
        case .conditions:
            return row("Score as much as you can in 2 minutes. Overflow ends the round.",
                       "2 dakikada en yüksek puanı topla. Tahta taşarsa tur biter.",
                       "Suma tantos puntos como puedas en 2 minutos. Si el tablero se desborda, la partida termina.",
                       "Sammle in 2 Minuten möglichst viele Punkte. Läuft das Feld über, endet die Runde.",
                       "Marque un maximum de points en 2 minutes. Si le plateau déborde, la partie se termine.",
                       "2分間でハイスコアを狙おう。ブロックがあふれると終了。",
                       "Faça o máximo de pontos em 2 minutos. Se o tabuleiro transbordar, a partida termina.")
        case .reward:
            return row("Event reward", "Etkinlik ödülü", "Premio del evento", "Eventbelohnung",
                       "Récompense", "イベント報酬", "Recompensa do evento")
        case .unlocked:
            return row("In your collection", "Koleksiyonunda", "En tu colección", "In deiner Sammlung",
                       "Dans ta collection", "入手済み", "Na sua coleção")
        case .target:
            return row("Single-round goal", "Tek tur hedefi", "Meta en una partida", "Ziel pro Runde",
                       "Objectif en une partie", "1プレイの目標", "Meta em uma partida")
        case .ended:
            return row("This event has ended. The new week has its own ranking.",
                       "Bu etkinlik sona erdi. Yeni haftanın sıralaması ayrı.",
                       "Este evento ha terminado. La nueva semana tiene su propia clasificación.",
                       "Das Event ist vorbei. Für die neue Woche gibt es eine eigene Rangliste.",
                       "L’événement est terminé. La nouvelle semaine a son propre classement.",
                       "イベントは終了しました。新しい週のランキングは別に集計されます。",
                       "O evento terminou. A nova semana tem seu próprio ranking.")
        case .zeroGravity:
            return row("Zero Gravity", "Sıfır Yerçekimi", "Gravedad cero", "Schwerelos",
                       "En apesanteur", "無重力", "Gravidade zero")
        case .rainbowRush:
            return row("Rainbow Rush", "Gökkuşağı Yarışı", "Fiebre arcoíris", "Regenbogen-Rallye",
                       "Ruée arc-en-ciel", "レインボーラッシュ", "Corrida do arco-íris")
        case .comboMadness:
            return row("Combo Madness", "Kombo Çılgınlığı", "Locura de combos", "Kombo-Fieber",
                       "Folie des combos", "コンボフィーバー", "Loucura de combos")
        case .oneLife:
            return row("One Life", "Tek Can", "Una vida", "Ein Leben",
                       "Une seule vie", "一発勝負", "Uma vida")
        case .speedStorm:
            return row("Speed Storm", "Hız Fırtınası", "Tormenta de velocidad", "Temporausch",
                       "Tempête de vitesse", "スピードストーム", "Tempestade de velocidade")
        case .bombFestival:
            return row("Bomb Festival", "Patlama Şenliği", "Festival explosivo", "Explosionsfest",
                       "Festival explosif", "爆発フェス", "Festival de explosões")
        case .gravityShort:
            return row("Zero G", "Sıfır G", "Cero G", "Null G", "Zéro G", "無重力", "Zero G")
        case .rainbowShort:
            return row("Rainbow", "Gökkuşağı", "Arcoíris", "Regenbogen", "Arc-en-ciel", "虹", "Arco-íris")
        case .comboShort:
            return row("Combo", "Kombo", "Combo", "Kombo", "Combo", "コンボ", "Combo")
        case .lifeShort:
            return row("One Life", "Tek Can", "Una vida", "Ein Leben", "Une vie", "一発勝負", "Uma vida")
        case .stormShort:
            return row("Speed", "Hız", "Velocidad", "Tempo", "Vitesse", "スピード", "Velocidade")
        case .bombShort:
            return row("Blasts", "Patlama", "Explosión", "Explosion", "Explosion", "爆発", "Explosão")
        case .gravityRule:
            return row("Gravity switches off for the last 3 seconds of every 12. Guide the floating blocks with a throw.",
                       "Her 12 saniyenin son 3 saniyesinde yerçekimi kaybolur. Havada süzülen blokları fırlatarak yönlendir.",
                       "La gravedad se apaga los últimos 3 segundos de cada 12. Lanza los bloques flotantes para guiarlos.",
                       "Alle 12 Sekunden fällt die Schwerkraft für die letzten 3 Sekunden aus. Lenke die schwebenden Blöcke mit Würfen.",
                       "La gravité disparaît pendant les 3 dernières secondes de chaque cycle de 12 secondes. Lance les blocs pour les guider.",
                       "12秒ごとに最後の3秒間は無重力。浮かぶブロックを投げて動かそう。",
                       "A gravidade desaparece nos últimos 3 segundos de cada ciclo de 12. Arremesse os blocos flutuantes para guiá-los.")
        case .rainbowRule:
            return row("Six colors from the first drop. A gentler pace gives you time to plan.",
                       "İlk düşüşten itibaren altı renk var. Daha sakin tempo sana plan yapmak için zaman kazandırır.",
                       "Seis colores desde el primer bloque. El ritmo más lento te da tiempo para planear.",
                       "Gleich zu Beginn gibt es sechs Farben. Das ruhigere Tempo gibt dir Zeit zum Planen.",
                       "Six couleurs dès le premier bloc. Un rythme plus lent te laisse le temps de réfléchir.",
                       "最初から6色のブロックが登場。ゆっくり落ちるので、じっくり考えよう。",
                       "Seis cores desde o primeiro bloco. O ritmo mais lento dá tempo de planejar.")
        case .comboRule:
            return row("You have 4 seconds between matches to keep your combo going.",
                       "Komboyu sürdürmek için her eşleşmeden sonra 4 saniyen var.",
                       "Tienes 4 segundos entre grupos para mantener el combo.",
                       "Für die nächste Gruppe hast du 4 Sekunden, bevor deine Kombo endet.",
                       "Tu as 4 secondes entre deux groupes pour garder ton combo.",
                       "次のマッチまで4秒以内ならコンボが続くよ。",
                       "Você tem 4 segundos entre combinações para manter o combo.")
        case .lifeRule:
            return row("No rescue countdown. If a block settles above the line, the round ends immediately.",
                       "Kurtarma sayacı yok. Bir blok çizginin üzerinde durursa tur hemen biter.",
                       "Sin cuenta atrás de rescate. Si un bloque queda sobre la línea, la partida termina al instante.",
                       "Kein Rettungs-Countdown. Bleibt ein Block über der Linie liegen, endet die Runde sofort.",
                       "Aucun délai de secours. Si un bloc se pose au-dessus de la ligne, la partie s’arrête aussitôt.",
                       "カウントダウンなし。ラインを越えたブロックが止まると即終了。",
                       "Sem contagem de resgate. Se um bloco parar acima da linha, a partida termina na hora.")
        case .stormRule:
            return row("Start fast and reach top speed after just 60 seconds.",
                       "Hızlı başlarsın ve yalnızca 60 saniyede en yüksek hıza ulaşırsın.",
                       "Empiezas a toda marcha y alcanzas la velocidad máxima en solo 60 segundos.",
                       "Du startest schnell und erreichst schon nach 60 Sekunden das Höchsttempo.",
                       "Le rythme est rapide dès le départ et atteint son maximum en 60 secondes.",
                       "最初からハイスピード。60秒で最高速度に達するよ。",
                       "Você já começa rápido e atinge a velocidade máxima em apenas 60 segundos.")
        case .bombRule:
            return row("Even a group of three triggers a cross blast. Clear a row and a column with one throw.",
                       "Üçlü eşleşmeler de artı şeklinde patlar. Tek atışla bir satır ve bir sütun temizle.",
                       "Incluso un trío explota en cruz. Despeja una fila y una columna de un lanzamiento.",
                       "Schon drei Blöcke lösen eine Kreuzexplosion aus. Räume mit einem Wurf eine Reihe und eine Spalte ab.",
                       "Même un trio explose en croix. Efface une ligne et une colonne en un seul lancer.",
                       "3個でも十字に爆発。一投で縦と横を一気に消そう。",
                       "Até um trio explode em cruz. Limpe uma linha e uma coluna com um só lançamento.")
        }
    }
}

extension WeeklyEvent {
    func title(in language: GameLanguage) -> String {
        let key: WeeklyCopy = switch self {
        case .zeroGravity: .zeroGravity
        case .rainbowRush: .rainbowRush
        case .comboMadness: .comboMadness
        case .oneLife: .oneLife
        case .speedStorm: .speedStorm
        case .bombFestival: .bombFestival
        }
        return key.text(language)
    }

    func compactTitle(in language: GameLanguage) -> String {
        let key: WeeklyCopy = switch self {
        case .zeroGravity: .gravityShort
        case .rainbowRush: .rainbowShort
        case .comboMadness: .comboShort
        case .oneLife: .lifeShort
        case .speedStorm: .stormShort
        case .bombFestival: .bombShort
        }
        return key.text(language)
    }

    func rules(in language: GameLanguage) -> String {
        let key: WeeklyCopy = switch self {
        case .zeroGravity: .gravityRule
        case .rainbowRush: .rainbowRule
        case .comboMadness: .comboRule
        case .oneLife: .lifeRule
        case .speedStorm: .stormRule
        case .bombFestival: .bombRule
        }
        return key.text(language)
    }
}

extension WeeklyTier {
    var copy: WeeklyCopy {
        switch self {
        case .bronze: .bronze
        case .silver: .silver
        case .gold: .gold
        }
    }

    var symbol: String {
        switch self {
        case .bronze: "medal"
        case .silver: "medal.fill"
        case .gold: "trophy.fill"
        }
    }
}
