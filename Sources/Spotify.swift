import SwiftUI

final class Spotify: ObservableObject {
    @Published var running = false
    @Published var enabled = UserDefaults.standard.bool(forKey: "spotify") {
        didSet { UserDefaults.standard.set(enabled, forKey: "spotify") }
    }
    @Published var error = ""
    @Published var title = ""
    @Published var artist = ""
    @Published private(set) var playback = Playback()
    @Published var cover: URL?
    var connected: Bool { running && enabled && error.isEmpty }
    private var busy = false

    private var pendingRefresh: DispatchWorkItem?

    enum Command: String {
        case previous = "previous track", next = "next track", play, pause
    }

    func toggle() {
        send(playback.playing ? .pause : .play)
    }

    func send(_ command: Command) {
        guard connected else { return }
        if command == .play || command == .pause {
            playback.toggle(at: Date())
        }
        // Do not let a periodic poll restore the old state while Spotify catches up.
        pendingRefresh?.cancel()
        let update = DispatchWorkItem { [weak self] in
            self?.pendingRefresh = nil
            self?.refresh()
        }
        pendingRefresh = update
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45, execute: update)
        execute("""
        if application id "com.spotify.client" is running then
            ignoring application responses
                tell application id "com.spotify.client" to \(command.rawValue)
            end ignoring
        end if
        """)
    }

    func refresh() {
        guard !busy, pendingRefresh == nil else { return }
        let open = !NSRunningApplication.runningApplications(withBundleIdentifier: "com.spotify.client").isEmpty
        if running != open { running = open }
        guard open, enabled, error.isEmpty else { return }
        busy = true
        defer { busy = false }
        let result = execute("""
        if application id "com.spotify.client" is running then
            with timeout of 2 seconds
                tell application id "com.spotify.client"
                    set activePlayer to (player state is playing)
                    try
                        set song to current track
                        set timing to {0, 0}
                        try
                            set timing to {player position, duration of song}
                        end try
                        return {activePlayer, name of song, artist of song, artwork url of song} & timing
                    on error
                        return {activePlayer, "", "", "", 0, 0}
                    end try
                end tell
            end timeout
        end if
        """)
        guard let result, result.numberOfItems == 6 else { return }
        title = result.atIndex(2)?.stringValue ?? ""
        artist = result.atIndex(3)?.stringValue ?? ""
        cover = URL(string: result.atIndex(4)?.stringValue ?? "")
        // Spotify returns duration in milliseconds and position in seconds.
        playback = Playback(playing: result.atIndex(1)?.booleanValue ?? false,
                            position: result.atIndex(5)?.doubleValue ?? 0,
                            duration: (result.atIndex(6)?.doubleValue ?? 0) / 1000)
    }

    @discardableResult
    private func execute(_ script: String) -> NSAppleEventDescriptor? {
        var failure: NSDictionary?
        let result = NSAppleScript(source: script)?.executeAndReturnError(&failure)
        if failure != nil {
            error = failure?[NSAppleScript.errorNumber] as? Int == -1743
                ? "Allow Silo in System Settings → Privacy & Security → Automation."
                : "Spotify didn’t respond."
        }
        return result
    }
}
