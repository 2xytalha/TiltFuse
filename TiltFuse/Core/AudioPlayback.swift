/// A single decision for the two independent channels across SwiftUI transitions.
struct AudioPlayback: Equatable, Sendable {
    enum Music: Equatable, Sendable { case play, pause, stop }

    let music: Music
    let effects: Bool

    init(active: Bool, inGame: Bool, paused: Bool, gameOver: Bool,
         musicEnabled: Bool, effectsEnabled: Bool) {
        let ended = inGame && gameOver
        let audible = active && !(inGame && paused) && !ended
        effects = audible && inGame && effectsEnabled
        if ended {
            music = .stop
        } else {
            music = audible && musicEnabled ? .play : .pause
        }
    }
}
