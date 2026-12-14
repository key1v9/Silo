import Foundation

struct Playback {
    var playing = false
    var position: Double = 0
    var duration: Double = 0
    var sampledAt = Date()

    func elapsed(at now: Date) -> Double {
        let advance = playing ? max(0, now.timeIntervalSince(sampledAt)) : 0
        return max(0, min(duration, position + advance))
    }

    mutating func toggle(at now: Date) {
        position = elapsed(at: now)
        sampledAt = now
        playing.toggle()
    }

    static func timestamp(_ seconds: Double) -> String {
        String(format: "%d:%02d", Int(seconds) / 60, Int(seconds) % 60)
    }
}
