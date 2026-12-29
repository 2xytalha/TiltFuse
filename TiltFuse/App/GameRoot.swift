import SpriteKit
import SwiftUI
import Combine
import StoreKit
import UIKit

@MainActor
struct GameRoot: View {
    let introFinished: Bool
    @Environment(\.requestReview) private var requestReview
    @AppStorage("droprush.contextualGuides") private var contextualGuides = -1
    @AppStorage("droprush.colorSymbols") private var symbolPreference = -1
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiate
    @ScaledMetric(relativeTo: .caption2) private var hudLabelSize = 10.0
    private var symbolBinding: Binding<Bool> {
        Binding(get: { colorSymbols }, set: { symbolPreference = $0 ? 1 : 0 })
    }
    private var colorSymbols: Bool { symbolPreference == -1 ? differentiate : symbolPreference == 1 }
    @AppStorage("droprush.review.last") private var lastReview = 0.0
    @AppStorage("droprush.rounds") private var finishedRounds = 0
    @AppStorage("droprush.reminders.explained") private var explained = false
    @AppStorage("droprush.reminders.promptCount") private var reminderPromptCount = 0
    @AppStorage("droprush.reminders.accepted") private var reminderAccepted = false
    @State private var offerReminders = false
    @State private var reminderPromptStage = ReminderPromptPolicy.Stage.none
    @State private var arrival: CollectionReward?
    @State private var clockPop = false
    @State private var celebrating = false
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(GameLanguage.storageKey) private var language = GameLanguage.preferred(Locale.preferredLanguages)
    @StateObject private var manager = GameManager()
    @StateObject private var menuUX = MenuUXStore()
    @State private var scene: GameScene?
    @State private var renderBudget = RenderBudget.choose(
        lowPower: ProcessInfo.processInfo.isLowPowerModeEnabled, thermal: ProcessInfo.processInfo.thermalState)
    @State private var showingGame = false
    @State private var savedEndless: EndlessSave?
    @AppStorage("tiltfuse.tutorial.v1.seen") private var tutorialSeen = false
    private enum SettingsDialog { case language, about }
    @State private var dialog: SettingsDialog?
    @State private var showingTutorial = false
    @State private var pendingMode: GameMode?
    @State private var settingsCloud = false
    @State private var showingSettings = false
    @State private var showingWeeklyPopup = false
    @State private var gamesOpen = false
    @State private var sideGame: SideGame?
    @State private var sidePaused = false

    private var sidePreferences: SidePreferences {
        SidePreferences(music: $musicVolume, effects: $effectsVolume, haptics: $hapticsEnabled,
                        symbols: symbolBinding, checkpoint: { board, points, tile, flush in
            #if UNSIGNED_PREVIEW
            if menuUX.previewUnlocked { return }
            #endif
            manager.gameCenter.postArcade(board, score: points, flush: flush)
            if flush {
                manager.career.trackArcade(beat: board == .beat ? points : 0,
                                           merge: board == .merge ? points : 0, tile: tile)
            }
        }, home: {
            sidePaused = false
            sideGame = nil
            switchTab(.play)
        })
    }
    @State private var weeklyPopupRankings = false
    private enum Section { case profile, stats, cloud }
    @State private var section: Section?
    @State private var showingLeaderboards = false
    @State private var collectionPage: CollectionPage?
    @State private var manuallyPaused = false
    @State private var flashOpacity = 0.0
    @AppStorage("tiltfuse.musicVolume") private var musicVolume: Double =
        (UserDefaults.standard.object(forKey: "tiltfuse.musicEnabled") as? Bool) == false ? 0 : 0.32
    @AppStorage("tiltfuse.effectsVolume") private var effectsVolume: Double =
        (UserDefaults.standard.object(forKey: "tiltfuse.soundEffectsEnabled") as? Bool) == false ? 0 : 1
    @AppStorage("tiltfuse.hapticsEnabled") private var hapticsEnabled = true
    @AppStorage("tiltfuse.tiltEnabled") private var tiltEnabled = true
    @AppStorage("tiltfuse.tiltSensitivity") private var tiltSensitivity = 1
    @State private var recenterQueued = false

    private let ink = TiltFuseColors.ink
    private let danger = Color(red: 1, green: 0.27, blue: 0.32)
    private var isPlaying: Bool {
        showingGame && scene != nil && phase == .active && !manuallyPaused && !manager.isGameOver
    }

    private var playback: AudioPlayback {
        AudioPlayback(active: phase == .active, inGame: showingGame, paused: manuallyPaused,
                      gameOver: manager.isGameOver, musicEnabled: musicVolume > 0 && !(sideGame != nil && sidePaused),
                      effectsEnabled: effectsVolume > 0)
    }

    var body: some View {
        performanceContent
            .environment(\.gameLanguage, language)
            .environment(\.locale, language.locale)
            .preferredColorScheme(.light)
            .overlay(alignment: .top) {
                if let arrival, !showingWeeklyPopup, !showingGame, phase == .active, dialog == nil, !showingTutorial {
                    arrivalNotice(arrival)
                        .padding(.top, 6)
                        .transition(.opacity)
                        .allowsHitTesting(false)
                }
            }
            .task(id: !introFinished && phase == .active) {
                guard !introFinished, phase == .active, !reduceMotion else { return }
                do { try await Task.sleep(for: .milliseconds(460)) } catch { return }
                if phase == .active { manager.audio.interfaceCue(.assemble) }
            }
            .task(id: visitReady) {
                guard visitReady else { return }
                await watchVisits()
            }
            .task(id: arrival) {
                guard arrival != nil else { return }
                do { try await Task.sleep(for: .seconds(2.25)) } catch { return }
                withAnimation(.easeOut(duration: 0.18)) { arrival = nil }
                await checkSecondReminderPromptOnMenu()
            }
            .task(id: manager.damageSerial) {
                guard showingGame, manager.damageSerial > 0 else { return }
                flashOpacity = reduceMotion ? 0.20 : 0.43
                try? await Task.sleep(for: .milliseconds(80))
                guard !Task.isCancelled else { return }
                withAnimation(.easeOut(duration: 0.28)) { flashOpacity = 0 }
            }
    }

    private func watchVisits() async {
        while !Task.isCancelled, phase == .active {
            LocalStatsStore.shared.visit()
            if let reward = manager.collection.checkIn() {
                GameReminders.recordVisit(date: .now)
                if !manuallyPaused { manager.audio.reward(reward) }
                if !showingGame { arrival = reward }
            } else {
                GameReminders.recordVisit(date: .now)
                if !showingGame && arrival == nil {
                    await checkSecondReminderPromptOnMenu()
                }
            }
            if !showingGame {
                manager.cloud.refresh()
            }
            // Also handles uninterrupted play across the same UTC reset as missions.
            let tomorrow = LeaderboardRules.utcStart(of: .now).addingTimeInterval(86_400)
            do { try await Task.sleep(for: .seconds(max(1, tomorrow.timeIntervalSinceNow))) }
            catch { return }
        }
    }

    private func checkSecondReminderPromptOnMenu() async {
        guard !showingGame, phase == .active, introFinished, !showingTutorial, dialog == nil,
              !offerReminders else { return }
        let canRequest = await GameReminders.canRequest()
        guard !Task.isCancelled else { return }
        let stage = ReminderPromptPolicy.stage(
            explained: explained, promptCount: reminderPromptCount, accepted: reminderAccepted,
            canRequestSystemPermission: canRequest, milestone: false,
            loginStreak: manager.collection.progress.streak,
            dailyStreak: manager.career.progress.dailyStreak(at: .now)
        )
        if stage == .secondFinal {
            reminderPromptStage = stage
            offerReminders = true
        }
    }

    private func arrivalNotice(_ reward: CollectionReward) -> some View {
        HStack(spacing: 9) {
            if let item = reward.unlocked {
                GlossyArtImage(asset: item.category.glossyAsset, size: 22, fallbackSymbol: item.category.symbol)
                    .accessibilityHidden(true)
                Text(language(.themeWon, item.name(language))).lineLimit(2).minimumScaleFactor(0.8)
            } else {
                Text(language(.loginBonus))
                Text(language(.streakDays, language.number(Int64(reward.streak ?? 1))))
                    .foregroundStyle(TiltFuseColors.rushBlue)
            }
            GlossyLabel("+" + language.number(Int64(reward.stars)), icon: .star, iconSize: 18, spacing: 4)
                .foregroundStyle(TiltFuseColors.rushOrange)
        }
        .font(.system(.subheadline, design: .rounded, weight: .heavy))
        .foregroundStyle(TiltFuseColors.ink)
        .padding(.horizontal, 16).frame(minHeight: 46)
        .arcadeCard(23, fill: .white, accent: TiltFuseColors.gold)
        .padding(.horizontal, 12)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var currentPage: some View {
        if let sideGame {
            switch sideGame {
            case .puzzle:
                PuzzleView(collection: manager.collection, audio: manager.audio, language: language, symbols: colorSymbols,
                           paused: $sidePaused, preferences: sidePreferences) { self.sideGame = nil }
            case .merge:
                MergeView(store: manager.collection, audio: manager.audio, paused: $sidePaused,
                          preferences: sidePreferences) { self.sideGame = nil }
            case .fit:
                FitView(store: manager.collection, audio: manager.audio, paused: $sidePaused,
                        preferences: sidePreferences) { self.sideGame = nil }
            }
        } else if showingGame {
            gameplay
        } else if showingSettings && settingsCloud {
            CloudSettings(cloud: manager.cloud) { settingsCloud = false }
        } else if showingSettings {
            settingsScreen
        } else if section == .cloud {
            CloudSettings(cloud: manager.cloud) { section = .profile }
        } else if !introFinished {
            home
        } else {
            lobbyPager
        }
    }

    private var firstRound: Bool {
        #if UNSIGNED_PREVIEW
        if menuUX.previewUnlocked { return false }
        #endif
        return completedRoundsCount == 0
    }

    private var visitReady: Bool {
        introFinished && phase == .active && !showingGame && completedRoundsCount > 0
    }

    private var home: some View {
        MainMenu(firstRound: firstRound, announce: arrival == nil, introFinished: introFinished, savedEndless: savedEndless, start: selectMode,
                 resumeEndless: resumeSavedEndless, openWeekly: openWeeklyPopup,
                 openSettings: { showingSettings = true }, menuUX: menuUX)
    }

    // Native horizontal paging cooperates with the vertical scroll views inside each tab.
    private var lobbyPager: some View {
        let pages: [LobbyDock.Destination] = firstRound ? [.play] : LobbyDock.Destination.allCases
        let selection = Binding<LobbyDock.Destination>(
            get: { currentTab },
            set: { next in
                guard next != currentTab, primaryLobbyPage, !showingWeeklyPopup,
                      pages.contains(next) else { return }
                ArcadeFeedback.click()
                switchTab(next)
            }
        )
        return TabView(selection: selection) {
            ForEach(pages, id: \.self) { tab in
                lobbyPage(tab)
                    .environment(\.lobbyPageActive, tab == currentTab)
                    .accessibilityHidden(tab != currentTab)
                    .tag(tab)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .onChange(of: currentTab, initial: true) { _, tab in
            if tab == .career && section == .profile {
                menuUX.markCareerSeen(career: manager.career.summary)
            }
        }
    }

    @ViewBuilder
    private func lobbyPage(_ tab: LobbyDock.Destination) -> some View {
        switch tab {
        case .play:
            home
        case .games:
            GamesHub(store: manager.collection, home: { switchTab(.play) }) { selection in sidePaused = false; sideGame = selection }
        case .collection:
            CollectionView(store: manager.collection, menuUX: menuUX, page: Binding(
                get: { collectionPage ?? (menuUX.isUnlocked(.collection) ? .themes : .missions) },
                set: { collectionPage = $0 }
            )) { switchTab(.play) }
        case .rankings:
            LeaderboardView(service: manager.gameCenter) { switchTab(.play) }
        case .career:
            if section == .stats {
                LocalStatsView(hubTabs: progressionTabs(statistics: true), close: { section = .profile })
            } else {
                CareerView(store: manager.career, hubTabs: progressionTabs(statistics: false),
                           cloud: { section = .cloud }, settings: { showingSettings = true },
                           close: { switchTab(.play) })
                    .onReceive(manager.career.$summary) { summary in
                        if section == .profile { menuUX.markCareerSeen(career: summary) }
                    }
            }
        }
    }

    private func selectMode(_ mode: GameMode) {
        guard !firstRound || mode == .endless else { return }
        if tutorialSeen {
            startGame(mode)
        } else {
            if contextualGuides < 0 { contextualGuides = 0 }
            pendingMode = mode
            showingTutorial = true
        }
    }

    @ViewBuilder
    private var pageBackdrop: some View {
        if showingGame {
            GeometryReader { geometry in
                Image(uiImage: CosmeticArt.fieldPreview(manager.collection.field))
                    .resizable().scaledToFill()
                    .frame(width: geometry.size.width, height: geometry.size.height)
                    .clipped()
                    .overlay(Color.white.opacity(0.12))
            }
            .ignoresSafeArea().allowsHitTesting(false).accessibilityHidden(true)
        } else {
            TiltFuseColors.canvas.ignoresSafeArea()
        }
    }

    private var showingReminderPrompt: Bool {
        offerReminders && (!showingGame || manager.isGameOver)
    }

    @ViewBuilder
    private var activeDialog: some View {
        if dialog == .language {
            LanguageDialog(language: $language) { dialog = nil }
        } else if dialog == .about {
            AboutDialog { dialog = nil }
        } else if showingTutorial {
            TutorialView(tiltEnabled: tiltEnabled, startingRound: pendingMode != nil, theme: manager.collection.theme) {
                tutorialSeen = true
                showingTutorial = false
                if let mode = pendingMode {
                    pendingMode = nil
                    startGame(mode)
                }
            }
        } else if showingReminderPrompt {
            reminderPromptOverlay
        }
    }

    private var reminderPromptOverlay: some View {
        ZStack {
            TiltFuseColors.sky.ignoresSafeArea()
            RushPage {
                VStack(spacing: 18) {
                    RushHeader(title: language(.notifyTitle), symbol: "bell.badge.fill", accent: TiltFuseColors.rushBlue)
                    Text(language(reminderPromptStage == .secondFinal ? .notifyStreakBody : .notifyBody))
                        .multilineTextAlignment(.center)
                        .padding()
                        .arcadeCard()
                    MenuAction(language(.continueStep), symbol: "bell.fill") {
                        explained = true
                        reminderPromptCount = 2
                        reminderAccepted = true
                        reminderPromptStage = .none
                        offerReminders = false
                        Task { await GameReminders.requestIfNeeded() }
                    }
                    MenuAction(language(.skip), symbol: "xmark", primary: false) {
                        explained = true
                        reminderPromptCount = reminderPromptStage == .secondFinal ? 2 : 1
                        reminderPromptStage = .none
                        offerReminders = false
                    }
                }
            }
            .accessibilityAddTraits(.isModal)
        }
    }

    private var currentTab: LobbyDock.Destination {
        if showingLeaderboards { return .rankings }
        if section != nil { return .career }
        if gamesOpen { return .games }
        if collectionPage != nil { return .collection }
        return .play
    }

    private func switchTab(_ tab: LobbyDock.Destination) {
        // Also protect non-visual routes while only Endless is available.
        guard !firstRound || tab == .play else { return }
        if tab == .career && !menuUX.isUnlocked(.career) { return }
        gamesOpen = tab == .games
        dialog = nil
        showingSettings = false
        settingsCloud = false
        section = nil
        collectionPage = nil
        showingLeaderboards = false
        switch tab {
        case .play: break
        case .games: break
        case .collection: collectionPage = menuUX.isUnlocked(.collection) ? .themes : .missions
        case .career:
            section = .profile
        case .rankings: showingLeaderboards = true
        }
    }

    private func selectProgressPage(statistics: Bool) {
        guard menuUX.isUnlocked(.career) else { return }
        section = statistics ? .stats : .profile
    }

    private func progressionTabs(statistics: Bool) -> ProgressHubTabs {
        let badges = menuUX.badges(collection: manager.collection.progress, career: manager.career.summary)
        return ProgressHubTabs(statistics: statistics,
                               careerBadge: badges.career || menuUX.hasNewPill(.career),
                               selectCareer: { selectProgressPage(statistics: false) },
                               selectStats: { selectProgressPage(statistics: true) })
    }

    private var lobbyVisible: Bool {
        sideGame == nil && introFinished && !showingGame && !showingTutorial && !showingReminderPrompt
    }

    private var primaryLobbyPage: Bool {
        lobbyVisible && sideGame == nil && !showingSettings && dialog == nil &&
        (section == nil || section == .profile || section == .stats)
    }

    private var dockVisible: Bool { lobbyVisible && !firstRound && dialog != .about }

    private var decoratedPage: some View {
        VStack(spacing: 0) {
            if showingGame || !introFinished { menuContent } else { menuContent.clipped() }
            if dockVisible {
                LobbyDock(collection: manager.collection, career: manager.career, menuUX: menuUX,
                          selected: currentTab, select: switchTab)
            }
        }
        .allowsHitTesting(!showingWeeklyPopup)
        .accessibilityHidden(showingWeeklyPopup)
        .overlay {
            if showingWeeklyPopup {
                ZStack {
                    Color.clear.ignoresSafeArea().contentShape(Rectangle())
                        .onTapGesture { showingWeeklyPopup = false }
                        .accessibilityHidden(true)
                    weeklyPopup
                        .environment(\.lobbyAccent, TiltFuseColors.rushOrange)
                        .environment(\.lobbyPrimaryPage, false)
                        .environment(\.lobbyBackdropVisible, false)
                        .frame(maxWidth: 550, maxHeight: weeklyPopupRankings ? 760 : nil)
                        .clipShape(RoundedRectangle(cornerRadius: 28))
                        .overlay(RoundedRectangle(cornerRadius: 28).strokeBorder(.white, lineWidth: 4))
                        .overlay(RoundedRectangle(cornerRadius: 28).strokeBorder(TiltFuseColors.goldRamp, lineWidth: 2))
                        .shadow(color: TiltFuseColors.ink.opacity(0.45), radius: 14, y: 9)
                        .padding(14)
                        .accessibilityAddTraits(.isModal)
                        .accessibilityAction(.escape) { showingWeeklyPopup = false }
                }
                .transition(reduceMotion ? .opacity : .scale(scale: 0.94).combined(with: .opacity))
            }
        }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.19), value: showingWeeklyPopup)
        .background {
            if !introFinished {
                Color("LaunchSky").ignoresSafeArea()
            } else if !showingGame {
                ArcadeSky(active: introFinished && sideGame == nil && dialog == nil && !showingTutorial && !showingReminderPrompt && !showingWeeklyPopup,
                          interval: renderBudget.backdropInterval).ignoresSafeArea()
            }
        }
    }

    private func openWeeklyPopup() {
        guard !firstRound, menuUX.isUnlocked(.weekly), currentTab == .play, !showingSettings, !showingGame else { return }
        weeklyPopupRankings = false
        menuUX.markWeeklySeen()
        showingWeeklyPopup = true
    }

    @ViewBuilder
    private var weeklyPopup: some View {
        if weeklyPopupRankings {
            LeaderboardView(service: manager.gameCenter, mode: .weekly,
                            presented: true, backTitle: .back) { weeklyPopupRankings = false }
        } else {
            WeeklyView(collection: manager.collection, start: {
                showingWeeklyPopup = false
                selectMode(.weekly)
            }, rankings: { weeklyPopupRankings = true }, close: { showingWeeklyPopup = false })
        }
    }

    private var menuAccent: Color {
        if showingSettings { return TiltFuseColors.rushBlue }
        if showingLeaderboards { return TiltFuseColors.rushOrange }
        if section == .profile { return TiltFuseColors.mint }
        if collectionPage == .themes { return TiltFuseColors.dailyInk }
        if collectionPage == .missions { return TiltFuseColors.rushOrange }
        return TiltFuseColors.rushBlue
    }

    private var menuContent: some View {
        currentPage
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .foregroundStyle(ink)
            .environment(\.lobbyBackdropVisible, !showingGame && introFinished)
            .environment(\.lobbyPrimaryPage, primaryLobbyPage)
            .environment(\.lobbyAccent, menuAccent)
            .background { if showingGame { pageBackdrop } }
            .disabled(dialog != nil || showingTutorial || showingReminderPrompt)
            .accessibilityHidden(dialog != nil || showingTutorial || showingReminderPrompt)
            .overlay {
                activeDialog
                    .environment(\.lobbyBackdropVisible, false)
                    .environment(\.lobbyPrimaryPage, false)
            }
    }

    private var preferencesContent: some View {
        decoratedPage
            .onOpenURL { url in
                guard !showingGame, !showingWeeklyPopup, !showingTutorial, dialog == nil, !showingSettings,
                      section == nil, !gamesOpen, sideGame == nil, !showingLeaderboards, collectionPage == nil,
                      DailyInvite.accepts(url, now: .now) else { return }
                selectMode(.daily)
            }
            .onChange(of: sideGame) { old, new in
                if old != nil && new == nil { manager.cloud.refresh() }
            }
            .onChange(of: language) { _, value in scene?.language = value }
            .onChange(of: musicVolume) { _, volume in manager.audio.musicVolume = Float(volume) }
            .onChange(of: effectsVolume) { _, volume in manager.audio.effectsVolume = Float(volume) }
            .onChange(of: hapticsEnabled) { _, enabled in
                manager.haptics.enabled = enabled
                if enabled && isPlaying { manager.haptics.resume() }
            }
            .onChange(of: reduceMotion) { _, value in scene?.reduceMotion = value }
    }

    private var performanceContent: some View {
        lifecycleContent
            .onReceive(NotificationCenter.default.publisher(for: ProcessInfo.thermalStateDidChangeNotification)
                .receive(on: RunLoop.main)) { _ in refreshRenderBudget() }
            .onReceive(NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange)
                .receive(on: RunLoop.main)) { _ in refreshRenderBudget() }
            .onReceive(NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange)
                .receive(on: RunLoop.main)) { _ in GameReminders.clear() }
    }

    private func refreshRenderBudget() {
        let info = ProcessInfo.processInfo
        let next = RenderBudget.choose(lowPower: info.isLowPowerModeEnabled, thermal: info.thermalState)
        if next != renderBudget { renderBudget = next }
        scene?.renderBudget = next
    }

    private var completedRoundsCount: Int {
        max(max(finishedRounds, LocalStatsStore.shared.summary.rounds),
            manager.career.summary.completedRounds)
    }

    private var lifecycleContent: some View {
        preferencesContent
            .onAppear {
                let migratedPromptCount = ReminderPromptPolicy.effectivePromptCount(
                    explained: explained, storedPromptCount: reminderPromptCount
                )
                if migratedPromptCount != reminderPromptCount {
                    reminderPromptCount = migratedPromptCount
                }
                savedEndless = EndlessSaveStore.device?.read()
                manager.cloud.attach(collection: manager.collection, career: manager.career)
                manager.career.attach(to: manager.gameCenter, collection: manager.collection)
                manager.gameCenter.start()
                manager.collection.refresh()
                let totalRounds = completedRoundsCount
                let existingPlayer = tutorialSeen ||
                    totalRounds > 0 ||
                    manager.career.summary.xp > 0 ||
                    !manager.career.summary.earned.isEmpty ||
                    manager.collection.progress.stars > 0 ||
                    manager.collection.progress.bestStreak > 0 ||
                    manager.collection.progress.ownedCount > 0 ||
                    ModeRecord(.endless).best() > 0 ||
                    ModeRecord(.blitz).best() > 0 ||
                    savedEndless != nil
                menuUX.bootstrap(existingPlayer: existingPlayer, completedRounds: totalRounds,
                                 collection: manager.collection.progress, career: manager.career.summary)
                refreshRenderBudget()
                manager.haptics.enabled = hapticsEnabled
                MenuTap.prepare()
                manager.audio.musicVolume = Float(musicVolume)
                manager.audio.effectsVolume = Float(effectsVolume)
                if isPlaying {
                    scene?.resumeRound()
                    resumeServices()
                }
                manager.audio.apply(playback)
            }
            .onDisappear {
                scene?.suspend()
                suspendServices()
            }
            .onChange(of: isPlaying, initial: true) { _, value in
                if value {
                    scene?.resumeRound()
                    resumeServices()
                } else {
                    scene?.suspend()
                    manager.tilt.suspend()
                    if !manager.isGameOver { manager.haptics.suspend() }
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.didReceiveMemoryWarningNotification)) { _ in
                ArcadeTextures.clearCache(keeping: manager.collection.theme, symbols: colorSymbols)
                CosmeticArt.clearCache(keeping: manager.collection.trail, burst: manager.collection.burst, field: manager.collection.field)
            }
            .onChange(of: colorSymbols) { _, enabled in scene?.setSymbols(enabled) }
            .onChange(of: playback) { _, newValue in
                manager.audio.apply(newValue)
            }
            .onReceive(manager.collection.$progress) { progress in
                menuUX.evaluateUnlocks(completedRounds: completedRoundsCount,
                                       collection: progress)
            }
            .onReceive(manager.career.$summary) { summary in
                let localRounds = max(finishedRounds, LocalStatsStore.shared.summary.rounds)
                menuUX.evaluateUnlocks(completedRounds: max(localRounds, summary.completedRounds),
                                       collection: manager.collection.progress)
            }
            .onReceive(manager.cloud.$status) { status in
                if status == .synced {
                    menuUX.unlockFromCloud(completedRounds: completedRoundsCount,
                                           collection: manager.collection.progress)
                }
            }
            .onChange(of: manager.isGameOver) { _, finished in
                if finished {
                    finishedRounds += 1
                    menuUX.evaluateUnlocks(completedRounds: completedRoundsCount,
                                           collection: manager.collection.progress)
                    manager.cloud.setPlaying(false)
                }
                offerReminders = false
                reminderPromptStage = .none
            }
            .task(id: showingGame && manager.isGameOver && phase == .active) {
                guard showingGame, manager.isGameOver, phase == .active else { return }
                let loginStreak = manager.collection.progress.streak
                let dailyStreak = manager.career.progress.dailyStreak(at: .now)
                let effectivePrompts = ReminderPromptPolicy.effectivePromptCount(
                    explained: explained, storedPromptCount: reminderPromptCount
                )
                let streakEligible = effectivePrompts == 1 &&
                    (loginStreak >= ReminderPromptPolicy.secondPromptStreak ||
                     dailyStreak >= ReminderPromptPolicy.secondPromptStreak)
                guard manager.reminderMilestone || streakEligible else { return }
                do { try await Task.sleep(for: .seconds(1.25)) } catch { return }
                let canRequest = await GameReminders.canRequest()
                guard !Task.isCancelled else { return }
                let stage = ReminderPromptPolicy.stage(
                    explained: explained, promptCount: reminderPromptCount, accepted: reminderAccepted,
                    canRequestSystemPermission: canRequest, milestone: manager.reminderMilestone,
                    loginStreak: loginStreak, dailyStreak: dailyStreak
                )
                if stage != .none {
                    reminderPromptStage = stage
                    offerReminders = true
                } else if manager.newRecord, finishedRounds >= 8,
                          Date.now.timeIntervalSince1970 - lastReview > 120 * 86_400 {
                    lastReview = Date.now.timeIntervalSince1970
                    requestReview()
                }
            }
            .onChange(of: phase, initial: true) { _, next in
                if next == .active { GameReminders.clear() }
                if next == .active {
                    manager.gameCenter.refresh()
                    manager.collection.refresh()
                    refreshRenderBudget()
                }
                if next != .active {
                    scene?.suspend()
                    suspendServices()
                    if showingGame && !manager.isGameOver { manuallyPaused = true }
                    if next == .background {
                        GameReminders.schedule(language: language, progress: manager.collection.progress)
                    }
                }
            }
    }

    private var gameplay: some View {
        ZStack {
            GeometryReader { geometry in
                let layout = RoundLayout(size: geometry.size)
                ZStack(alignment: .topLeading) {
                    // Preserve SpriteView identity across rotation and window resizing.
                    playfield
                        .frame(width: layout.board.width, height: layout.board.height)
                        .position(x: layout.board.midX, y: layout.board.midY)
                        .onChange(of: geometry.size) { _, _ in scene?.viewportChanged() }
                    header(stacked: layout.sidePanels)
                        .roundPanel(layout.header, scale: layout.scale)
                    RoundFooter(manager: manager, theme: manager.collection.theme, stacked: layout.sidePanels)
                        .roundPanel(layout.footer, scale: layout.scale)
                }
                .frame(width: geometry.size.width, height: geometry.size.height)
            }
            .accessibilityHidden(!isPlaying)
            .allowsHitTesting(isPlaying)
            // Keep the SpriteView mounted; menus are separate input and
            // accessibility regions and never restart a paused round.
            if manager.isGameOver {
                if let result = manager.dailyResult {
                    DailyResultsView(manager: manager, result: result, highScore: manager.highScore,
                                     newRecord: manager.dailyRecordBeaten,
                                     restart: { restart() }, home: returnToMainMenu)
                        .disabled(phase != .active)
                } else {
                    gameOverOverlay
                }
            } else if manuallyPaused || phase != .active { pauseOverlay }
        }
        .task(id: manager.isGameOver) {
            guard manager.isGameOver else { return }
            // Let the last damage haptic finish before shutting the engine down.
            try? await Task.sleep(for: .milliseconds(180))
            guard !Task.isCancelled, manager.isGameOver else { return }
            manager.haptics.suspend()
        }
    }

    private var playfield: some View {
        let frame = RoundedRectangle(cornerRadius: 23, style: .continuous)
        return ZStack {
            if let scene {
                SpriteView(scene: scene, isPaused: !isPlaying, preferredFramesPerSecond: isPlaying ? renderBudget.framesPerSecond : 30,
                           options: [.allowsTransparency])
                    .id(ObjectIdentifier(scene))
                    .allowsHitTesting(isPlaying)
            }
            if isPlaying, celebrating, manager.dangerSeconds == nil {
                RecordCelebration(title: language(.newRecord))
                    .frame(maxHeight: .infinity, alignment: .top)
                    .padding(.top, 10)
                    .allowsHitTesting(false)
                    .transition(.opacity)
            }
            if isPlaying, let remaining = manager.dangerSeconds {
                Label(language(.overflow, String(remaining)), systemImage: "exclamationmark.triangle.fill")
                    .font(.system(.subheadline, design: .rounded, weight: .heavy))
                    .monospacedDigit().foregroundStyle(.white)
                    .padding(.horizontal, 14).padding(.vertical, 6)
                    .background(Color(red: 0.81, green: 0.08, blue: 0.19), in: Capsule())
                    .padding(.top, 10)
                    .frame(maxHeight: .infinity, alignment: .top)
                    .allowsHitTesting(false)
            }
            frame.fill(danger.opacity(flashOpacity))
                .overlay(frame.strokeBorder(danger.opacity(min(1, flashOpacity * 2)), lineWidth: 5))
                .allowsHitTesting(false)
        }
        .onChange(of: manager.newRecord) { _, reached in
            celebrating = reached && isPlaying && manager.recordAtStart > 0 &&
                (manager.mode == .endless || manager.mode == .blitz)
        }
        .task(id: celebrating) {
            guard celebrating else { return }
            do { try await Task.sleep(for: .seconds(1.05)) } catch { return }
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.16)) { celebrating = false }
        }
        .background(.white.opacity(0.24), in: frame)
        .clipShape(frame)
        .overlay(frame.strokeBorder(TiltFuseColors.rushBlue.opacity(0.56), lineWidth: 2).allowsHitTesting(false))
        .overlay(frame.inset(by: 2).strokeBorder(.white.opacity(0.84), lineWidth: 1.5).allowsHitTesting(false))

    }

    private func header(stacked: Bool) -> some View {
        let timed = manager.mode.timed
        let expiring = timed && manager.timeLeft <= 10
        let layout = stacked ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(spacing: 5))
        return layout {
            VStack(spacing: 1) {
                if manager.mode != .daily && manager.recordAtStart > 0 {
                    GlossyLabel(manager.newRecord ? language(.newRecord) : language.number(manager.recordAtStart),
                                icon: .trophy, iconSize: 13, spacing: 3)
                        .foregroundStyle(manager.recordFraction >= 0.85 ? TiltFuseColors.rushOrange : TiltFuseColors.rushBlue)
                } else {
                    GlossyLabel(language.caps(.score), icon: .trophy, iconSize: 13, spacing: 3)
                        .foregroundStyle(TiltFuseColors.rushBlue)
                }
                Text(language.number(manager.score))
                    .font(.system(size: 19, weight: .black, design: .rounded))
                    .monospacedDigit()
                    .minimumScaleFactor(0.50)
            }
            .padding(.horizontal, 6)
            .hudCard(manager.recordFraction >= 0.85 ? TiltFuseColors.cream : .white,
                     accent: manager.recordFraction >= 0.85 ? TiltFuseColors.gold : TiltFuseColors.electric)
            .overlay(alignment: .bottom) {
                if manager.recordFraction > 0 {
                    GeometryReader { geo in
                        Capsule().fill(TiltFuseColors.gold).frame(width: geo.size.width * manager.recordFraction)
                    }.frame(height: 3).padding(.horizontal, 16).padding(.bottom, 2)
                }
            }
            .frame(height: stacked ? 72 : nil)
            .layoutPriority(1)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(language(.score) + " " + language.number(manager.score))

            modeIndicator
                .frame(width: stacked ? nil : 78)

            VStack(spacing: 1) {
                GlossyLabel(timed ? language.caps(.left) : language.caps(.time),
                            icon: timed ? .blitz : .clock, iconSize: 13, spacing: 3)
                    .foregroundStyle(expiring ? TiltFuseColors.pink : TiltFuseColors.mutedInk)
                Text(manager.durationText)
                    .font(.system(size: 17, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                    .minimumScaleFactor(0.70)
            }
            .padding(.horizontal, 5)
            .foregroundStyle(expiring ? TiltFuseColors.pink : ink)
            .hudCard(expiring ? TiltFuseColors.rose : .white,
                     accent: expiring ? TiltFuseColors.pink : TiltFuseColors.rim)
            .frame(width: stacked ? nil : 72)
            .scaleEffect(clockPop ? 1.12 : 1.0)
            .task(id: manager.timeBonusSerial) {
                guard timed, manager.timeBonusSerial > 0, !reduceMotion else { clockPop = false; return }
                do { try await Task.sleep(for: .milliseconds(380)) } catch { return }
                withAnimation(.easeOut(duration: 0.1)) { clockPop = true }
                do { try await Task.sleep(for: .milliseconds(120)) } catch { return }
                withAnimation(.spring(duration: 0.24)) { clockPop = false }
            }
            .accessibilityElement(children: .combine)

            Button {
                ArcadeFeedback.click()
                manager.audio.interfaceCue(.pause)
                scene?.suspend()
                manuallyPaused = true
            } label: {
                GlossyArtImage(.pause, size: 28, fallbackSymbol: "pause.fill")
                    .frame(width: 46, height: 46)
                    .arcadeCard(17, fill: .white, accent: TiltFuseColors.rim)
            }
            .buttonStyle(ArcadePressStyle(cornerRadius: 17))
            .accessibilityLabel(language(.pause))
            .disabled(!isPlaying)
        }
        .font(.system(size: min(14, hudLabelSize), weight: .bold, design: .rounded))
        .lineLimit(1).minimumScaleFactor(0.66)
    }

    private var modeIndicator: some View {
        let title: String
        let accent: Color
        let fill: Color
        let border: Color
        switch manager.mode {
        case .weekly:
            title = WeeklyCopy.short.text(language)
            accent = TiltFuseColors.dailyInk
            fill = TiltFuseColors.iris
            border = TiltFuseColors.dailyInk
        case .daily:
            title = language.caps(.dailyShort)
            accent = TiltFuseColors.dailyInk
            fill = TiltFuseColors.iris
            border = TiltFuseColors.dailyInk
        case .blitz:
            title = language.caps(.blitzShort)
            accent = TiltFuseColors.rushOrange
            fill = TiltFuseColors.cream
            border = TiltFuseColors.gold
        case .endless:
            title = language(.levelShort, String(manager.difficulty.level))
            accent = TiltFuseColors.rushBlue
            fill = TiltFuseColors.sky
            border = TiltFuseColors.rim
        }
        let spoken = manager.mode == .endless ? language(.level, String(manager.difficulty.level)) : language(manager.mode.title)
        return VStack(spacing: 3) {
            Text(title)
                .font(.system(size: 13, weight: .black, design: .rounded))
                .foregroundStyle(accent).monospacedDigit()
            paletteDots
        }
        .padding(.horizontal, 6)
        .hudCard(fill, accent: border)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken + ", " + language(.colors, String(manager.palette.count)))
    }

    private var paletteDots: some View {
        let palette = manager.palette
        return VStack(spacing: 2) {
            HStack(spacing: 2) {
                ForEach(Array(palette.prefix(6)), id: \.self) { color in
                    colorDot(Color(uiColor: BlockNode.tint(color)))
                }
            }
            if palette.count > 6 {
                HStack(spacing: 2) {
                    ForEach(Array(palette.dropFirst(6)), id: \.self) { color in
                        colorDot(Color(uiColor: BlockNode.tint(color)))
                    }
                }
            }
        }
    }

    private func colorDot(_ tint: Color) -> some View {
        Circle().fill(tint)
            .overlay(Circle().strokeBorder(.white.opacity(0.85), lineWidth: 0.8))
            .frame(width: 7.5, height: 7.5)
    }

    private var settingsScreen: some View {
        RushPage(tapBackground: true, backTitle: language(currentTab == .play ? .home : .back), onBack: { showingSettings = false }) {
            VStack(spacing: 10) {
                RushHeader(title: language(.settings), symbol: "gearshape.fill", accent: TiltFuseColors.rushBlue)
                #if UNSIGNED_PREVIEW
                PreviewControls(menu: menuUX, collection: manager.collection, career: manager.career)
                #endif
                MenuAction(CloudCopy.title.text(language), symbol: "icloud.fill", primary: false) {
                    settingsCloud = true
                }
                SettingsRow(item: .language) { dialog = .language }
                MenuAction(language(.tutorial), symbol: "graduationcap.fill", primary: false) {
                    showingTutorial = true
                }
                AudioLevels(music: $musicVolume, effects: $effectsVolume)
                PlayOptions(haptics: $hapticsEnabled, symbols: symbolBinding)
                tiltOptions
                SettingsRow(item: .about) { dialog = .about }
            }
        }
    }

    private var tiltOptions: some View {
        TiltOptions(enabled: $tiltEnabled, sensitivity: $tiltSensitivity, queued: recenterQueued) {
            manager.tilt.recenter()
            recenterQueued = true
        }
    }

    private var pauseOverlay: some View {
        RushPage {
            VStack(spacing: 13) {
                RushHeader(title: language(.paused), symbol: "pause.fill", accent: TiltFuseColors.rushBlue,
                           subtitle: manager.weekly?.title(in: language) ?? language(manager.mode.title))
                if let daily = manager.daily { DailyPauseDetails(round: daily) }
                if manager.mode == .blitz {
                    HStack(alignment: .top, spacing: 10) {
                        GlossyArtImage(.blitz, size: 22, fallbackSymbol: "bolt.fill")
                            .accessibilityHidden(true)
                        Text(language(.blitzRules))
                            .font(.system(.caption, design: .rounded, weight: .semibold))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(13)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .arcadeCard(18, fill: TiltFuseColors.cream, accent: TiltFuseColors.gold)
                }
                if let week = manager.weekly {
                    let event = week.event
                    GlossyLabel(week.rules(in: language), asset: event.glossyAsset,
                                fallbackSymbol: event.symbol, iconSize: 22)
                        .font(.system(.subheadline, design: .rounded, weight: .semibold))
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(13).arcadeCard(18, fill: TiltFuseColors.iris, accent: TiltFuseColors.dailyInk)
                }
                if manager.mode == .endless || manager.mode == .blitz {
                    HStack(alignment: .top, spacing: 10) {
                        GlossyArtImage(.sparkles, size: 22, fallbackSymbol: "sparkles")
                            .accessibilityHidden(true)
                        Text(language(manager.mode == .blitz ? .blitzBonusRules : .endlessBonusRules))
                            .font(.system(.caption, design: .rounded, weight: .semibold))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(13)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .arcadeCard(18, fill: TiltFuseColors.iris, accent: TiltFuseColors.rushBlue)
                }
                MenuAction(language(.resume), symbol: "play.fill") {
                    manuallyPaused = false
                    manager.audio.interfaceCue(.resume)
                }
                HStack(spacing: 8) {
                    resultMetric(language(.score), value: language.number(manager.score), symbol: "trophy.fill",
                                 accent: TiltFuseColors.rushBlue, fill: .white)
                    resultMetric(manager.mode.timed ? language(.timeLeft) : language(.time), value: manager.durationText,
                                 symbol: "clock", accent: TiltFuseColors.rushOrange, fill: TiltFuseColors.cream)
                }
                AudioLevels(music: $musicVolume, effects: $effectsVolume)
                PlayOptions(haptics: $hapticsEnabled)
                tiltOptions
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) { pauseNavigation }
                    VStack(spacing: 8) { pauseNavigation }
                }
            }
        }
        .disabled(phase != .active)
    }

    @ViewBuilder
    private var pauseNavigation: some View {
        MenuAction(language(.restart), symbol: "arrow.clockwise", primary: false) { restart() }
        MenuAction(language(.home), symbol: "house.fill", primary: false) { returnToMainMenu() }
    }

    private var gameOverOverlay: some View {
        let timed = manager.mode.timed
        let title = timed ? (manager.dangerSeconds == 0 ? language(.boardFull) : language(.timeUp)) : language(.gameOver)
        return RushPage {
            VStack(spacing: 15) {
                RushHeader(title: title, symbol: timed ? "flag.checkered" : "heart.slash.fill",
                           accent: timed ? TiltFuseColors.rushOrange : TiltFuseColors.pink,
                           subtitle: manager.weekly?.title(in: language) ?? language(manager.mode.title))
                scorePanel
                if manager.newRecord {
                    RecordCelebration(title: language(.newRecord))
                }
                HStack(spacing: 8) {
                    resultMetric(language(manager.mode.recordLabel), value: language.number(manager.highScore), symbol: "trophy.fill",
                                 accent: TiltFuseColors.rushBlue, fill: .white)
                    resultMetric(language(.bestCombo), value: "×\(manager.bestCombo)", symbol: "bolt.fill",
                                 accent: TiltFuseColors.rushOrange, fill: TiltFuseColors.cream)
                }
                if manager.mode == .blitz {
                    resultMetric(language(.timeEarned), value: language.bonus(manager.blitz.bonusSeconds),
                                 symbol: "flame.fill", accent: TiltFuseColors.pink, fill: TiltFuseColors.rose)
                }
                MenuAction(language(.replay), symbol: "arrow.clockwise") { restart() }
                if let weekly = manager.weekly {
                    WeeklyResultView(challenge: weekly, score: manager.score)
                }
                if manager.newRecord && (manager.mode == .endless || manager.mode == .blitz) {
                    RecordShareButton(mode: manager.mode, score: manager.score, combo: manager.bestCombo)
                }
                FirstVisitGuide(lesson: .stars)
                CareerRewards(store: manager.career)
                RoundRewards(manager: manager)
                MenuAction(language(.home), symbol: "house.fill", primary: false) { returnToMainMenu() }
            }
        }
        .disabled(phase != .active)
    }

    private var scorePanel: some View {
        VStack(spacing: 9) {
            Text(language.caps(.finalScore))
                .font(.system(.caption, design: .rounded, weight: .heavy))
            Text(language.number(manager.score))
                .font(.system(size: 48, weight: .black, design: .rounded))
                .monospacedDigit().lineLimit(1).minimumScaleFactor(0.45)
                .accessibilityLabel(language(.finalScore) + " " + language.number(manager.score))

        }
        .foregroundStyle(.white)
        .padding(17)
        .frame(maxWidth: .infinity)
        .background(TiltFuseColors.blueRamp, in: RoundedRectangle(cornerRadius: 26))
        .overlay(RoundedRectangle(cornerRadius: 26).strokeBorder(.white, lineWidth: 2))
    }

    private func resultMetric(_ title: String, value: String, symbol: String,
                              accent: Color, fill: Color) -> some View {
        VStack(spacing: 6) {
            GlossyLabel(title, symbol: symbol, iconSize: 16, spacing: 5)
                .font(.system(.caption, design: .rounded, weight: .bold))
                .foregroundStyle(accent)
            Text(value)
                .font(.system(.title2, design: .rounded, weight: .black))
                .monospacedDigit().lineLimit(1).minimumScaleFactor(0.55)
        }
        .padding(12)
        .frame(maxWidth: .infinity)
        .arcadeCard(20, fill: fill, accent: accent)
        .accessibilityElement(children: .combine)
    }

    private func startGame(_ mode: GameMode) {
        restart(mode: mode)
        showingGame = true
    }

    private func returnToMainMenu() {
        scene?.dispose()
        manager.haptics.suspend()
        manager.tilt.suspend()
        if !manager.isGameOver { manager.career.abandon() }
        manager.cloud.setPlaying(false)
        showingGame = false
        scene = nil
        savedEndless = EndlessSaveStore.device?.read()
        manuallyPaused = false
        flashOpacity = 0
    }

    private func resumeSavedEndless() {
        guard let saved = EndlessSaveStore.device?.read() else {
            savedEndless = nil
            startGame(.endless)
            return
        }
        manager.cloud.setPlaying(true)
        manager.restoreEndless(saved)
        let replacement = GameScene.makeDemo(manager: manager, language: language,
                                             saved: saved, theme: manager.collection.theme, symbols: colorSymbols)
        replacement.reduceMotion = reduceMotion
        replacement.renderBudget = renderBudget
        scene = replacement
        flashOpacity = 0
        manuallyPaused = false
        showingGame = true
    }

    private func restart(mode: GameMode? = nil) {
        celebrating = false
        scene?.dispose()
        if mode == nil, manager.isGameOver { LocalStatsStore.shared.replay() }
        let selected = mode ?? manager.mode
        manager.cloud.setPlaying(true)
        if selected == .endless {
            EndlessSaveStore.device?.clear()
            savedEndless = nil
        }
        manager.reset(mode: selected)
        if let challenge = manager.daily?.challenge {
            UserDefaults.standard.set(String(challenge.dayUTC), forKey: GameReminders.prefix + "played")
        }
        let replacement = GameScene.makeDemo(manager: manager, language: language, theme: manager.collection.theme, symbols: colorSymbols)
        replacement.reduceMotion = reduceMotion
        replacement.renderBudget = renderBudget
        scene = replacement
        replacement.saveEndless()
        flashOpacity = 0
        manuallyPaused = false
    }

    private func resumeServices() {
        manager.haptics.enabled = hapticsEnabled
        if hapticsEnabled { manager.haptics.resume() }
        manager.tilt.sensitivity = [0.7, 1.0, 1.35][min(2, max(0, tiltSensitivity))]
        if tiltEnabled { manager.tilt.resume() }
        recenterQueued = false
    }

    private func suspendServices() {
        manager.haptics.suspend()
        manager.audio.suspend()
        manager.tilt.suspend()
    }
}

private extension View {
    func roundPanel(_ rect: CGRect, scale: CGFloat) -> some View {
        frame(width: rect.width / scale, height: rect.height / scale)
            .scaleEffect(scale)
            .position(x: rect.midX, y: rect.midY)
    }

    func hudCard(_ fill: Color, accent: Color = TiltFuseColors.rim) -> some View {
        frame(maxWidth: .infinity, maxHeight: .infinity)
            .arcadeCard(18, fill: fill, accent: accent)
    }
}

@MainActor
private struct RoundFooter: View {
    @ScaledMetric(relativeTo: .caption2) private var hudLabelSize = 10.0
    @Environment(\.gameLanguage) private var language
    @ObservedObject var manager: GameManager
    let theme: BlockTheme
    let stacked: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { geometry in
            let gap: CGFloat = stacked ? 12 : 6
            let side: CGFloat = stacked ? 92 : min(76, geometry.size.height - 4)
            let wing = stacked ? geometry.size.width : max(0, (geometry.size.width - side) / 2 - gap)
            let layout = stacked ? AnyLayout(VStackLayout(spacing: gap)) : AnyLayout(HStackLayout(spacing: gap))
            layout {
                VStack(spacing: 4) {
                    if let daily = manager.daily {
                        dailyProgress(daily)
                        targetCard(language(.dailyBest), value: language.number(manager.highScore), fill: TiltFuseColors.iris)
                    } else if let week = manager.weekly {
                        let event = week.event
                        targetCard(WeeklyCopy.short.text(language), value: week.remix == nil ? event.compactTitle(in: language) : week.title(in: language), fill: TiltFuseColors.iris)
                        targetCard(WeeklyCopy.target.text(language), value: language.number(week.target), fill: TiltFuseColors.cream)
                    } else if manager.mode == .blitz {
                        fever
                        targetCard(language(.timeEarned), value: language.bonus(manager.blitz.bonusSeconds), fill: TiltFuseColors.sky)
                    } else {
                        lives
                        levelGoal
                    }
                }
                .frame(width: wing, height: stacked ? 92 : nil)
                preview
                    .frame(width: side, height: side)
                VStack(spacing: 4) {
                    combo
                    if manager.mode != .endless {
                        targetCard(language(.bestCombo), value: "×\(manager.bestCombo)",
                                   fill: TiltFuseColors.iris)
                    } else {
                        factorGoal
                    }
                }
                .frame(width: wing, height: stacked ? 92 : nil)
            }
            .font(.system(size: 11, weight: .bold, design: .rounded))
            .lineLimit(1)
            .minimumScaleFactor(0.65)
        }
    }

    private func dailyProgress(_ round: DailyRound) -> some View {
        VStack(spacing: 1) {
            Text(language.caps(.blocks)).font(.system(size: min(14, hudLabelSize), weight: .bold, design: .rounded))
            Text("\(round.drops) / \(DailyRound.limit)")
                .font(.system(size: 18, weight: .black, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(TiltFuseColors.dailyInk)
        }
        .hudCard(.white, accent: TiltFuseColors.dailyInk)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(language(.drops, String(round.drops), String(DailyRound.limit)))
    }

    private var fever: some View {
        VStack(spacing: 3) {
            Text(language.caps(.fever) + "  " + language.bonus(Double(BlitzRound.rewardSeconds)))
            HStack(spacing: 4) {
                ForEach(0..<BlitzRound.feverTarget, id: \.self) { index in
                    RoundedRectangle(cornerRadius: 3)
                        .fill(index < manager.blitz.fever ? TiltFuseColors.pink.gradient : TiltFuseColors.rose.gradient)
                        .overlay(RoundedRectangle(cornerRadius: 3).strokeBorder(TiltFuseColors.pink.opacity(0.34), lineWidth: 1))
                        .frame(maxWidth: 13, maxHeight: 10)
                }
            }
            .padding(.horizontal, 10)
        }
        .hudCard(TiltFuseColors.rose, accent: TiltFuseColors.pink)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(language(.fever) + " \(manager.blitz.fever) / \(BlitzRound.feverTarget)")
    }

    private var levelGoal: some View {
        Group {
            if let goal = manager.difficulty.nextGoal {
                targetCard(language(.untilLevel, String(goal.level)), value: GameManager.timeText(goal.remaining(at: manager.seconds)),
                           fill: TiltFuseColors.sky)
            } else {
                targetCard(language(.maxLevel), value: language(.levelShort, String(manager.difficulty.level)), fill: TiltFuseColors.sky)
            }
        }
    }

    private var factorGoal: some View {
        let fill = TiltFuseColors.iris
        return Group {
            if let goal = manager.difficulty.nextGoal {
                targetCard(language(.nextFactor), value: goal.factor.caption(in: language), fill: fill)
            } else {
                let base = ScoreFactor(level: manager.difficulty.level, chain: 1)
                targetCard(language(.maxBase), value: base.caption(in: language), fill: fill)
            }
        }
    }

    private func targetCard(_ title: String, value: String, fill: Color) -> some View {
        VStack(spacing: 0) {
            Text(title).font(.system(size: min(14, hudLabelSize), weight: .semibold, design: .rounded))
            Text(value).font(.system(size: 14, weight: .heavy, design: .rounded)).monospacedDigit()
        }
        .padding(.horizontal, 8)
        .hudCard(fill)
        .frame(height: 37)
        .accessibilityElement(children: .combine)
    }

    private var lives: some View {
        VStack(spacing: 4) {
            Text(language.caps(.lives))
            HStack(spacing: 2) {
                ForEach(0..<RoundLives.maximum, id: \.self) { index in
                    GlossyArtImage(.heart, size: 17, fallbackSymbol: index < manager.lives ? "heart.fill" : "heart")
                        .opacity(index < manager.lives ? 1 : 0.28)
                }
            }
            .padding(.horizontal, 9)
        }
        .hudCard(TiltFuseColors.rose, accent: TiltFuseColors.pink)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(language(.lives) + " \(manager.lives) / \(RoundLives.maximum)")
    }

    @ViewBuilder
    private var preview: some View {
        if let color = manager.nextColor {
            let tint = Color(uiColor: BlockNode.tint(color))
            VStack(spacing: 3) {
                Text(language.caps(.next))
                    .font(.system(size: min(14, hudLabelSize), weight: .heavy, design: .rounded))
                    .foregroundStyle(TiltFuseColors.rushBlue)
                ThemedBlockFace(color: color, theme: theme)
                    .frame(width: stacked ? 54 : 39, height: stacked ? 54 : 39)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .arcadeCard(24, fill: .white, accent: tint)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(language(.nextBlock, language(color.title)))
        } else if let remaining = manager.finalSeconds {
            VStack(spacing: 3) {
                GlossyArtImage(.trophy, size: 22, fallbackSymbol: "flag.checkered")
                    .accessibilityHidden(true)
                Text(language(.seconds, String(remaining)))
                    .font(.system(size: 18, weight: .black, design: .rounded))
                    .monospacedDigit()
            }
            .foregroundStyle(TiltFuseColors.dailyInk)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .arcadeCard(24, fill: TiltFuseColors.iris, accent: TiltFuseColors.dailyInk)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(language(.lastMatches, String(remaining)))
        }
    }

    private var combo: some View {
        let animate = !reduceMotion && manager.score > 0
        return VStack(spacing: 2) {
            Text(language.caps(.combo)).font(.system(size: min(14, hudLabelSize), weight: .bold, design: .rounded))
            Text(manager.factor.caption(in: language))
                .font(.system(size: 20, weight: .black, design: .rounded))
                .foregroundStyle(manager.multiplier > 1 ? Color(red: 0.83, green: 0.26, blue: 0.03) : TiltFuseColors.ink)
                .monospacedDigit()
                .minimumScaleFactor(0.6)
                .padding(.horizontal, 8)
                .keyframeAnimator(initialValue: CGFloat(1), trigger: manager.score) { content, scale in
                    let factor = animate ? scale : 1
                    content.scaleEffect(factor).offset(y: -14 * (factor - 1))
                } keyframes: { _ in
                    CubicKeyframe(CGFloat(1.24), duration: 0.10)
                    CubicKeyframe(CGFloat(0.96), duration: 0.12)
                    CubicKeyframe(CGFloat(1), duration: 0.09)
                }
        }
        .hudCard(TiltFuseColors.cream, accent: TiltFuseColors.gold)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(language(.comboFactor, manager.factor.caption(in: language)))
    }
}
