import Combine
import Foundation

/// Separate from player progress and CloudKit. All disk writes are serial and
/// off the game thread. No published update occurs on a duplicate visit.
@MainActor
final class LocalStatsStore: ObservableObject {
    static let shared = LocalStatsStore()
    private let writer = DispatchQueue(label: "com.talhaates.droprush.localstats", qos: .utility)
    private let file: LocalStatsFile?
    @Published private(set) var summary: LocalStats

    private init() {
        let location = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
        let storage = location.map {
            LocalStatsFile(directory: $0.appendingPathComponent("DropRush/DeviceStats", isDirectory: true))
        }
        file = storage
        summary = storage?.read() ?? LocalStats()
    }

    func visit() { update { $0.visit(at: .now) } }
    func tutorialCompleted() { update { $0.tutorialCompleted() } }
    func replay() { update { $0.replay() } }

    func finish(mode: GameMode, seconds: Int, level: Int, lost: Bool) {
        update { $0.finish(mode: mode, seconds: seconds, level: level, lost: lost) }
    }

    private func update(_ body: (inout LocalStats) -> Void) {
        var next = summary
        body(&next)
        guard next != summary else { return }
        summary = next
        guard let file else { return }
        writer.async { [next] in try? file.write(next) }
    }
}
