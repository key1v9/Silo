import Foundation

struct Session: Codable {
    var focus = 25
    var rest = 5
    var finished = 0
    var onBreak = false
    var remaining = 1500
    var deadline: Date?
    var duration: Int { (onBreak ? rest : focus) * 60 }
    var round: Int { onBreak ? finished : finished + 1 }

    func seconds(_ now: Date) -> Int {
        guard let deadline else { return remaining }
        return max(0, min(duration, Int(ceil(deadline.timeIntervalSince(now)))))
    }

    mutating func toggle(_ now: Date) {
        if deadline == nil {
            deadline = now.addingTimeInterval(Double(remaining))
        } else {
            remaining = seconds(now)
            deadline = nil
        }
    }

    mutating func next() {
        if onBreak {
            finished %= 4
        } else {
            finished += 1
        }
        onBreak.toggle()
        remaining = duration
        deadline = nil
    }

    // Anchor the break to the real end time, including after sleep.
    mutating func advance(_ now: Date) -> Bool {
        guard let end = deadline, end <= now else { return false }
        next()
        if onBreak {
            deadline = end.addingTimeInterval(Double(duration))
            if deadline! <= now { next() }
        }
        return true
    }

    mutating func reset(focus minutes: Int, rest pause: Int) {
        self = Session(focus: minutes, rest: pause, remaining: minutes * 60)
    }
}

struct Todo: Identifiable, Codable {
    var id = UUID()
    var text: String
    var done = false
}
