import SwiftUI

final class Model: ObservableObject {
    @Published var session = load("session", Session()) {
        didSet { save("session", session) }
    }
    @Published var todos = load("todos", [Todo]()) {
        didSet { save("todos", todos) }
    }
    @Published var now = Date()
    @Published var expanded = false
    @Published var music = false
    @Published var settings = false
    var resize: () -> Void = {}
    let spotify = Spotify()
    var seconds: Int { session.seconds(now) }
    var active: Bool { session.deadline != nil }
    var label: String { session.onBreak ? "Break" : "Focus" }
    var action: String { active ? "Pause" : (seconds == session.duration ? "Start" : "Resume") }
    var color: Color { session.onBreak ? .mint : .white }

    func tick() {
        now = Date()
        if let end = session.deadline, end <= now, session.advance(now) {
            if UserDefaults.standard.object(forKey: "chime") as? Bool ?? true {
                NSSound(named: "Glass")?.play()
            }
        }
    }

    func toggle() {
        tick()
        session.toggle(now)
    }

    func expand(_ show: Bool) {
        settings = false
        expanded = show
        resize()
    }
}

private func load<T: Codable>(_ key: String, _ fallback: T) -> T {
    guard let data = UserDefaults.standard.data(forKey: key) else { return fallback }
    return (try? JSONDecoder().decode(T.self, from: data)) ?? fallback
}

private func save<T: Codable>(_ key: String, _ value: T) {
    UserDefaults.standard.set(try? JSONEncoder().encode(value), forKey: key)
}
