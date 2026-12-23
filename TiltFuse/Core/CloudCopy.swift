enum CloudCopy: CaseIterable {
    case title, detail, spend, local, paused, working, synced, account, invalid, offline
    case sync, export, exportFailure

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
            return row("iCloud sync", "iCloud eşzamanlama", "Sincronización con iCloud", "iCloud-Sync",
                       "Synchronisation iCloud", "iCloud同期", "Sincronização do iCloud")
        case .detail:
            return row("Merge stars, unlocks, career, achievements, streaks and records in your private iCloud. Saved runs and statistics stay here.",
                       "Yıldızlarını, koleksiyonunu, kariyerini, başarımlarını, serilerini ve rekorlarını özel iCloud alanında birleştir. Kayıtlı tur ve istatistikler bu cihazda kalır.",
                       "Combina estrellas, colección, carrera, logros, rachas y récords en tu iCloud privado. Las partidas guardadas y estadísticas se quedan aquí.",
                       "Deine Sterne, Sammlung, Karriere, Erfolge, Serien und Rekorde werden in deiner privaten iCloud zusammengeführt. Spielstände und Statistiken bleiben hier.",
                       "Regroupe étoiles, collection, carrière, succès, séries et records dans ton iCloud privé. Les parties sauvegardées et les statistiques restent ici.",
                       "星、コレクション、キャリア、実績、連続記録、ベストスコアを個人用iCloudで統合します。中断データと統計はこの端末に残ります。",
                       "Una estrelas, coleção, carreira, conquistas, sequências e recordes no seu iCloud privado. Partidas salvas e estatísticas ficam aqui.")
        case .spend:
            return row("Once linked, spending stars requires this iCloud account, sync and internet. You can always play and earn offline.",
                       "Hesabını bağladıktan sonra yıldız harcamak için aynı iCloud hesabı, açık eşzamanlama ve internet gerekir. Çevrimdışı oynayıp yıldız kazanabilirsin.",
                       "Tras vincular, gastar estrellas requiere esta cuenta de iCloud, sincronización e internet. Puedes jugar y ganar sin conexión.",
                       "Nach der Verknüpfung brauchst du zum Einlösen von Sternen diesen iCloud-Account, Sync und Internet. Spielen und Sammeln geht auch offline.",
                       "Après association, il faut ce compte iCloud, la synchronisation et Internet pour dépenser tes étoiles. Tu peux jouer et gagner hors ligne.",
                       "連携後に星を使うには、このiCloudアカウントと同期、ネット接続が必要です。オフラインでもプレイして星を獲得できます。",
                       "Após vincular, gastar estrelas exige esta conta do iCloud, sincronização e internet. Você pode jogar e ganhar offline.")
        case .local:
            return row("Saved on this device", "Bu cihazda kayıtlı", "Guardado en este dispositivo", "Auf diesem Gerät gespeichert",
                       "Sauvegardé sur cet appareil", "この端末に保存済み", "Salvo neste dispositivo")
        case .paused:
            return row("Sync paused", "Eşzamanlama duraklatıldı", "Sincronización en pausa", "Sync pausiert",
                       "Synchronisation en pause", "同期を一時停止中", "Sincronização pausada")
        case .working:
            return row("Syncing…", "Eşzamanlanıyor…", "Sincronizando…", "Synchronisierung läuft…",
                       "Synchronisation…", "同期中…", "Sincronizando…")
        case .synced:
            return row("Last sync", "Son eşzamanlama", "Última sincronización", "Letzter Abgleich",
                       "Dernière synchronisation", "前回の同期", "Última sincronização")
        case .account:
            return row("Use the iCloud account you linked first.", "İlk bağladığın iCloud hesabıyla giriş yap.",
                       "Usa tu cuenta de iCloud original.", "Melde dich mit dem zuerst verknüpften iCloud-Account an.",
                       "Utilise le compte iCloud associé au départ.", "最初に連携したiCloudアカウントを使ってください。", "Use a conta do iCloud vinculada primeiro.")
        case .invalid:
            return row("Incompatible save. Both copies are safe.", "Kayıt uyumsuz. İki kopya da korundu.",
                       "Datos incompatibles. Se conservan ambas copias.", "Inkompatibler Spielstand. Beide Kopien bleiben erhalten.",
                       "Sauvegarde incompatible. Les deux copies sont intactes.", "互換性がありません。両方のデータを保持しました。", "Dados incompatíveis. As duas cópias foram mantidas.")
        case .offline:
            return row("Saved here. Check iCloud and your connection.", "Cihazına kaydedildi. iCloud ve internet bağlantını kontrol et.",
                       "Guardado aquí. Revisa iCloud y tu conexión.", "Lokal gespeichert. Prüfe iCloud und deine Verbindung.",
                       "Sauvegardé ici. Vérifie iCloud et ta connexion.", "端末に保存しました。iCloudと接続を確認してください。", "Salvo aqui. Confira o iCloud e a conexão.")
        case .sync:
            return row("Sync now", "Şimdi eşzamanla", "Sincronizar ahora", "Jetzt abgleichen", "Synchroniser", "今すぐ同期", "Sincronizar agora")
        case .export:
            return row("Export progress", "İlerlemeyi dışa aktar", "Exportar progreso", "Fortschritt exportieren",
                       "Exporter ma progression", "進行状況を書き出す", "Exportar progresso")
        case .exportFailure:
            return row("Couldn’t export progress.", "İlerleme dışa aktarılamadı.", "No se pudo exportar el progreso.",
                       "Export fehlgeschlagen.", "Échec de l’exportation.", "書き出せませんでした。", "Não foi possível exportar o progresso.")
        }
    }
}
