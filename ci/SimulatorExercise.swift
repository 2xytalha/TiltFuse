
// Appended only in a disposable simulator source copy. The normal target never
// compiles the harness or exposes a route for setting scores or issuing rewards.
#if targetEnvironment(simulator) && DEBUG
extension GameRoot {
    @MainActor
    func exerciseSimulator() async {
        let destination = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        var steps: [String] = []
        func checkpoint(_ title: String) {
            steps.append(title)
            try! steps.joined(separator: "\n").write(to: destination.appendingPathComponent("checks.txt"),
                                                     atomically: true, encoding: .utf8)
        }
        func settle(_ delay: Int = 300) async {
            try? await Task.sleep(for: .milliseconds(delay))
        }
        func capture(_ name: String) {
            let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows)
            guard let window = windows.first(where: \.isKeyWindow) else { preconditionFailure("No window") }
            let size = window.bounds.size
            precondition(size.width > 300 && size.height > 300)
            let format = UIGraphicsImageRendererFormat()
            format.scale = 1
            format.opaque = true
            let image = UIGraphicsImageRenderer(size: size, format: format).image { context in
                window.layer.render(in: context.cgContext)
            }
            let data = image.pngData()!
            precondition(data.count > 4000)
            try! data.write(to: destination.appendingPathComponent(name + ".png"))
            checkpoint("Rendered " + name + " " + String(Int(size.width)) + "×" + String(Int(size.height)))
        }

        await settle(4500)
        explained = true
        tutorialSeen = true
        tiltEnabled = false
        hapticsEnabled = false
        musicVolume = 0
        effectsVolume = 0
        checkpoint("Launch")
        guard let stack = UIImage(named: "ModeStack") else { preconditionFailure("Missing ModeStack") }
        precondition(stack.size.width == stack.size.height && stack.size.width >= 1000)
        precondition(LobbyDock.Destination.allCases == [.collection, .games, .play, .rankings, .career])
        for destination in LobbyDock.Destination.allCases {
            guard let icon = UIImage(named: destination.asset) else { preconditionFailure("Missing " + destination.asset) }
            precondition(icon.size.width == icon.size.height && icon.size.width >= 128)
        }
        for color in BlockColor.allCases {
            let plain = ArcadeTextures.tileImage(color, theme: .classic).pngData()
            let marked = ArcadeTextures.tileImage(color, theme: .classic, symbols: true).pngData()
            precondition(plain != nil && marked != nil && plain != marked)
        }
        checkpoint("PASS color symbol textures")
        precondition(menuUX.isUnlocked(.career) && !menuUX.isUnlocked(.weekly))
        precondition(firstRound && manager.collection.progress.stars == 0)
        switchTab(.games)
        precondition(currentTab == .play)
        selectMode(.daily)
        selectMode(.blitz)
        precondition(!showingGame)
        precondition(introFinished && lobbyVisible && !dockVisible)
        capture("first-play")
        finishedRounds = 1
        await settle(300)
        precondition(!firstRound && dockVisible)
        checkpoint("PASS dock hidden before first finish and visible after")
        switchTab(.career)
        precondition(currentTab == .career)
        if !menuUX.isUnlocked(.collection) {
            switchTab(.collection)
            precondition(currentTab == .collection && collectionPage == .missions)
        }
        switchTab(.play)
        openWeeklyPopup()
        precondition(!showingWeeklyPopup)
        menuUX.evaluateUnlocks(completedRounds: 1, collection: manager.collection.progress)
        precondition(menuUX.isUnlocked(.career) && !menuUX.isUnlocked(.weekly))
        menuUX.evaluateUnlocks(completedRounds: 2, collection: manager.collection.progress)
        precondition(menuUX.isUnlocked(.career) && !menuUX.isUnlocked(.weekly))
        capture("menu-locked")
        if !menuUX.isUnlocked(.collection) {
            _ = manager.collection.collectStar()
            menuUX.evaluateUnlocks(completedRounds: 2, collection: manager.collection.progress)
        }
        precondition(menuUX.isUnlocked(.collection))
        menuUX.evaluateUnlocks(completedRounds: 3, collection: manager.collection.progress)
        precondition(menuUX.isUnlocked(.career) && menuUX.isUnlocked(.weekly))
        finishedRounds = 3
        precondition(!menuUX.hasNewPill(.career) && menuUX.hasNewPill(.weekly))
        await settle(400)
        capture("menu-new")
        menuUX.markAnnounced(MenuFeature.allCases)
        checkpoint("PASS menu progression gates")
        for locale in GameLanguage.allCases {
            language = locale
            await settle(320)
            capture("menu-" + locale.rawValue)
        }
        language = .tr
        showingSettings = true
        symbolBinding.wrappedValue = true
        await settle(520)
        precondition(colorSymbols && UserDefaults.standard.integer(forKey: "droprush.colorSymbols") == 1)
        capture("symbols")
        symbolBinding.wrappedValue = false
        await settle(120)
        precondition(!colorSymbols && UserDefaults.standard.integer(forKey: "droprush.colorSymbols") == 0)
        dialog = .language
        switchTab(.collection)
        collectionPage = .missions
        precondition(currentTab == .collection && collectionPage == .missions && dialog == nil && !showingSettings)
        await settle(520)
        capture("missions")
        switchTab(.collection)
        precondition(currentTab == .collection && collectionPage == .themes)
        await settle()
        switchTab(.career)
        precondition(currentTab == .career && collectionPage == nil)
        selectProgressPage(statistics: true)
        precondition(currentTab == .career && section == .stats)
        selectProgressPage(statistics: false)
        precondition(currentTab == .career && section == .profile)
        switchTab(.rankings)
        precondition(currentTab == .rankings && section == nil)
        await settle(600)
        capture("podium")
        switchTab(.play)
        precondition(currentTab == .play && !showingLeaderboards && collectionPage == nil && section == nil)
        openWeeklyPopup()
        precondition(showingWeeklyPopup && currentTab == .play && !weeklyPopupRankings)
        await settle(650)
        capture("weekly-popup")
        capture("event")
        showingWeeklyPopup = false
        await settle(650)
        precondition(currentTab == .play && !showingGame)
        checkpoint("PASS lobby dock navigation, artwork and weekly popup")
        switchTab(.games)
        await settle(600)
        capture("games")
        sideGame = .puzzle
        await settle(750)
        precondition(sideGame == .puzzle && !lobbyVisible && !showingGame)
        capture("puzzles")
        UserDefaults.standard.set(true, forKey: "qa.board")
        await settle(650)
        capture("puzzle-board")
        sidePaused = true
        await settle(550)
        capture("chain-pause")
        sidePaused = false
        await settle(280)
        func chainStep(_ number: Int) async {
            UserDefaults.standard.set(number, forKey: "qa.play")
            for _ in 0..<160 {
                if UserDefaults.standard.integer(forKey: "qa.chainSettled") == number {
                    await settle(850)
                    return
                }
                await settle(100)
            }
            preconditionFailure("Chain action did not finish: " + String(number))
        }
        await chainStep(1)
        capture("chain-retry")
        await chainStep(2)
        precondition(manager.collection.progress.solvedPuzzles.contains(0))
        capture("chain-win")
        await chainStep(3)
        capture("chain-map")
        await chainStep(4)
        await chainStep(7)
        await chainStep(5)
        precondition(manager.collection.progress.solvedPuzzles.contains(8))
        capture("chain-warning")
        await chainStep(6)
        capture("chain-hard")
        checkpoint("PASS Chain Rush stage 9 win and upcoming hard stage 10")
        checkpoint("PASS symbol toggle, pause, retry, cascade, unlock and persistent puzzle progress")
        sideGame = .fit
        await settle(800)
        precondition(sideGame == .fit && !lobbyVisible)
        let savedFit = BlockFit.restore(UserDefaults.standard.data(forKey: BlockFit.saveKey))
        precondition(savedFit?.score == 3 && savedFit?.board[9] == .orange)
        capture("fit")
        sidePaused = true
        await settle(550)
        capture("beat-pause")
        sidePaused = false
        await settle(360)
        precondition(BlockFit.restore(UserDefaults.standard.data(forKey: BlockFit.saveKey)) == savedFit)
        sideGame = .merge
        await settle(800)
        precondition(sideGame == .merge && !dockVisible)
        let savedMerge = NumberMerge.restore(UserDefaults.standard.data(forKey: NumberMerge.saveKey))
        precondition(savedMerge?.score == 8 && savedMerge?.board[0] == 4 && savedMerge?.board[1] == 4)
        precondition(manager.collection.progress.arcadeCount(.merge) == 2)
        precondition(manager.collection.progress.arcadeCount(.chain) == ArcadeMission.chain.target(manager.collection.progress.day))
        capture("merge")
        sidePaused = true
        await settle(550)
        capture("merge-pause")
        sidePaused = false
        await settle(350)
        precondition(NumberMerge.restore(UserDefaults.standard.data(forKey: NumberMerge.saveKey)) == savedMerge)
        sideGame = nil
        await settle(450)
        precondition(dockVisible && currentTab == .games)
        UserDefaults.standard.set(true, forKey: "qa.reopenMerge")
        sideGame = .merge
        await settle(500)
        precondition(UserDefaults.standard.bool(forKey: "qa.mergeRestored"))
        precondition(NumberMerge.restore(UserDefaults.standard.data(forKey: NumberMerge.saveKey)) == savedMerge)
        precondition(BlockFit.restore(UserDefaults.standard.data(forKey: BlockFit.saveKey)) == savedFit)
        checkpoint("PASS 2048 merge, pause, save, reopen and independent Block Beat state")
        sideGame = nil
        await settle(550)
        for file in ["orbit.m4a", "marimba.m4a", "bubble.wav", "wood.wav"] {
            precondition(Bundle.main.url(forResource: file, withExtension: nil) == nil)
        }
        checkpoint("PASS full screen games and retired audio")
        await settle()
        switchTab(.collection)
        await settle(550)
        for (index, label) in ["collection", "trails", "bursts", "fields"].enumerated() {
            UserDefaults.standard.set(index, forKey: "qa.preview")
            await settle(800)
            precondition(currentTab == .collection && UserDefaults.standard.object(forKey: "qa.visible") as? Int == index)
            capture(label)
            if index == 0 {
                for locale in [GameLanguage.es, .de] {
                    language = locale
                    await settle(400)
                    capture("collection-" + locale.rawValue)
                }
                language = .tr
            }
            await settle()
        }
        switchTab(.play)
        checkpoint("PASS four distinct catalog category selections")
        for (page, label) in [(Section.profile, "career"), (.stats, "stats"), (.cloud, "icloud")] {
            section = page
            await settle(550)
            capture(label)
        }
        section = nil
        await settle()
        startGame(.endless)
        await settle(1100)
        precondition(scene?.view != nil && !manager.isGameOver)
        manager.resolve(sizes: [4], cleared: 2, at: 1.0, elapsed: 1.0)
        let initialScore = manager.score
        precondition(initialScore > 0)
        capture("playing")
        checkpoint("READY background")
        let marker = destination.appendingPathComponent("background.flag")
        for _ in 0..<3000 {
            if FileManager.default.fileExists(atPath: marker.path),
               UIApplication.shared.applicationState == .active, manuallyPaused { break }
            await settle(100)
        }
        precondition(FileManager.default.fileExists(atPath: marker.path))
        precondition(UIApplication.shared.applicationState == .active && manuallyPaused)
        await settle(450)
        checkpoint("PASS background, foreground and automatic pause")
        // simctl can take several seconds to capture SpriteKit and switch apps.
        // New falling blocks can legitimately score in that interval.
        let score = manager.score
        precondition(score >= initialScore)
        let before = scene?.elapsed
        capture("paused")
        await settle(350)
        precondition(scene?.elapsed == before && manager.score == score)
        guard let paused = EndlessSaveStore.device?.read() else { preconditionFailure("Missing paused round") }
        precondition(paused.progress.scoring.score == score && paused.progress.health.remaining == manager.lives)
        precondition(paused.clock.elapsed == before)
        returnToMainMenu()
        await settle(400)
        precondition(savedEndless != nil)
        capture("menu-saved")
        resumeSavedEndless()
        precondition(manager.score == score && manager.mode == .endless)
        checkpoint("Endless pause, persistence and resume")
        await settle(450)
        precondition(scene?.view != nil && scene?.isPaused == false)
        manuallyPaused = true
        await settle(350)
        precondition(manager.score >= score && !manager.isGameOver && scene?.isPaused == true)
        precondition(EndlessSaveStore.device?.read()?.progress.scoring.score == manager.score)
        manuallyPaused = false
        await settle(450)
        for _ in 0..<RoundLives.maximum { manager.damage() }
        await settle(600)
        precondition(manager.isGameOver && EndlessSaveStore.device?.read() == nil)
        capture("result")
        restart()
        precondition(!manager.isGameOver && manager.score == 0)
        await settle(600)
        precondition(scene?.view != nil && scene?.isPaused == false && scene?.view?.isPaused == false)
        checkpoint("PASS restarted scene resumes after game over")
        returnToMainMenu()
        await settle(400)
        for mode in [GameMode.blitz, .weekly, .daily] {
            startGame(mode)
            await settle(500)
            precondition(scene?.view != nil && manager.mode == mode)
            manager.resolve(sizes: [3], cleared: 0, at: 1.0, elapsed: 1.0)
            if mode.timed {
                precondition(manager.expireTimedRound(at: 120))
            } else {
                manager.updateOverflow(0, at: 1.0)
                precondition(manager.dailyResult?.outcome == .overflow)
            }
            precondition(manager.isGameOver)
            await settle(420)
            capture("result-" + mode.leaderboardID)
            returnToMainMenu()
            await settle(300)
        }
        weak var retired: GameScene?
        autoreleasepool {
            for _ in 0..<8 {
                manager.reset(mode: .endless)
                let probe = GameScene.makeDemo(manager: manager, language: .en)
                retired = probe
                probe.dispose()
                precondition(probe.children.isEmpty && probe.physicsWorld.contactDelegate == nil && probe.physicsBody == nil)
            }
        }
        await settle(350)
        precondition(retired == nil)
        checkpoint("PASS simulated navigation, four round lifecycles and scene disposal")
    }
}
#endif
