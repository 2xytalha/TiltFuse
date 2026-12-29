@main
enum CoreChecks {
    private static func id(_ value: UInt64) -> BlockID { BlockID(rawValue: value) }

    private static func check(
        _ name: String, _ palette: [BlockColor], _ edges: [(UInt64, UInt64)],
        _ expected: [[UInt64]], minimum: Int = 3
    ) {
        let colors = Dictionary(uniqueKeysWithValues: palette.enumerated().map {
            (id(UInt64($0.offset) + 1), $0.element)
        })
        let contacts = Set(edges.map { ContactEdge(id($0.0), id($0.1)) })
        let board = BoardSnapshot(colors: colors, contacts: contacts)
        let result = MatchFinder.components(in: board, minimum: minimum)
            .map { $0.map(\.rawValue) }
        precondition(result == expected, "\(name) expected \(expected), got \(result)")
        print("PASS \(name)")
    }

    static func main() {
        WindowChecks.run()
        PuzzleChecks.run()
        FitChecks.run()
        precondition(Relay.kind(id(14), mode: .endless) == .pulse && Relay.kind(id(20), mode: .blitz) == .beam)
        precondition(Relay.kind(id(14), mode: .daily) == nil && Relay.kind(id(28), mode: .weekly) == nil)
        RelayChecks.run()
        let line: [BlockID: BlastPose] = [id(20): BlastPose(center: .zero, angle: 0), id(21): BlastPose(center: PlayVector(x: 240, y: 32), angle: 0), id(22): BlastPose(center: PlayVector(x: 0, y: 33), angle: 0)]
        precondition(Relay.wave([id(20)], poses: line, mode: .blitz, excluding: [id(20)]) == [id(21)])
        let relayBoard = Dictionary(uniqueKeysWithValues: [14, 15, 16, 17, 18].map { (id(UInt64($0)), BlastPose(center: PlayVector(x: Double($0-14)*30, y: 0), angle: 0)) })
        precondition(Relay.wave([id(14)], poses: relayBoard, mode: .endless, excluding: [id(14)]) == [id(15),id(16),id(17)])
        check("empty", [], [], [])
        check("pair", [.mint, .mint], [(2, 1)], [])
        check("triple", [.mint, .mint, .mint], [(3, 2), (2, 1)], [[1, 2, 3]])
        check("color barrier", [.mint, .honey, .mint], [(1, 2), (2, 3)], [])
        check("stale ID", [.mint, .mint, .mint], [(1, 2), (2, 7), (7, 3)], [])
        check("cycle and repeats", [.mint, .mint, .mint], [(1, 1), (1, 2), (2, 1), (2, 3), (3, 1)], [[1, 2, 3]])
        check("T shape", [.mint, .mint, .mint, .mint], [(1, 3), (2, 3), (3, 4)], [[1, 2, 3, 4]])
        check("disjoint groups", [.mint, .mint, .mint, .coral, .coral, .coral],
              [(5, 6), (4, 5), (2, 1), (3, 2), (3, 4)], [[1, 2, 3], [4, 5, 6]])
        check("DDA pairs", [.mint, .mint, .coral, .coral], [(4, 3), (2, 1)], [[1, 2], [3, 4]], minimum: 2)
        check("five", Array(repeating: .violet, count: 5),
              [(5, 4), (2, 3), (2, 1), (3, 4)], [[1, 2, 3, 4, 5]])
        check("unlimited twelve", Array(repeating: .mint, count: 12),
              (1...11).map { (UInt64($0), UInt64($0 + 1)) }, [(1...12).map { UInt64($0) }])
        ClusterFuseChecks.run()
        GameplayChecks.run()
        ModeChecks.run()
        LanguageChecks.run()
        TutorialChecks.run()
        BonusChecks.run()
        EndlessSaveChecks.run()
        JuiceChecks.run()
        RestingMatchChecks.run()
        ProgressionChecks.run()
        AudioChecks.run()
        TiltChecks.run()
        PhaseOneChecks.run()
        CeilingChecks.run()
        LeaderboardChecks.run()
        CollectionChecks.run()
        CareerChecks.run()
        WeeklyChecks.run()
        LocalStatsChecks.run()
        CloudChecks.run()
        MenuUXChecks.run()
        ReminderChecks.run()
        PerformanceChecks.run()
        GlossyAssetChecks.run()
    }
}
