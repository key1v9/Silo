import SwiftUI

final class Spotify: ObservableObject {
    @Published var running = false
    @Published var enabled = UserDefaults.standard.bool(forKey: "spotify") {
        didSet { UserDefaults.standard.set(enabled, forKey: "spotify") }
    }
    @Published var error = ""
    @Published var title = ""
    @Published var artist = ""
    @Published var playing = false
    @Published var cover: URL?
    var connected: Bool { running && enabled && error.isEmpty }
    private var busy = false

    func refresh(_ command: String = "") {
        guard !busy else { return }
        let open = !NSRunningApplication.runningApplications(withBundleIdentifier: "com.spotify.client").isEmpty
        if running != open { running = open }
        guard open, enabled, error.isEmpty else { return }
        busy = true
        defer { busy = false }
        let script = """
        if application id "com.spotify.client" is running then
            with timeout of 2 seconds
                tell application id "com.spotify.client"
                    \(command)
                    set activePlayer to (player state is playing)
                    try
                        set song to current track
                        return {activePlayer, name of song, artist of song, artwork url of song}
                    on error
                        return {activePlayer, "", "", ""}
                    end try
                end tell
            end timeout
        end if
        """
        var failure: NSDictionary?
        let result = NSAppleScript(source: script)?.executeAndReturnError(&failure)
        if failure != nil {
            error = failure?[NSAppleScript.errorNumber] as? Int == -1743
                ? "Allow Silo in System Settings → Privacy & Security → Automation."
                : "Spotify didn’t respond."
        } else if let result, result.numberOfItems == 4 {
            playing = result.atIndex(1)?.booleanValue ?? false
            title = result.atIndex(2)?.stringValue ?? ""
            artist = result.atIndex(3)?.stringValue ?? ""
            cover = URL(string: result.atIndex(4)?.stringValue ?? "")
        }
    }
}
