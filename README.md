# Silo

A floating Pomodoro timer for macOS 14 or newer. Built with SwiftUI and AppKit, with no third-party dependencies.

## Build and launch

Install the Xcode Command Line Tools, then run these commands from the project root.

```sh
./build.sh
open .build/Silo.app
```

The build runs the session tests and produces a locally signed app for the current Mac. To install it, quit any running copy and copy the app into your Applications folder.

## Using Silo

- Drag the countdown to move it. Click the time or chevron to toggle the panel. Escape or clicking another app collapses it.
- Press play to start. A break starts automatically after each focus round. Start the next round manually. After four rounds and the last break, the cycle resets.
- Use the gear for 25/5, 50/10, custom durations and sound. Applying durations resets the cycle. Press Stop twice to reset without changing durations.
- Enter a task and press Return. Tasks persist across rounds until removed.
- Use the timer in the menu bar to hide, restore, center or quit Silo. Hiding keeps the timer running. Quitting silences chimes. Running sessions use a saved deadline, so elapsed time still counts when you reopen Silo.

## Spotify

Open the Spotify desktop app to reveal Music. Select Connect Spotify and allow macOS Automation access for Silo. Silo can display track details and artwork, skip tracks and toggle playback. Spotify handles streaming. Disconnect in Silo settings to stop polling. Timer controls are independent of music playback.

Sessions, preferences and tasks stay in local macOS defaults. Silo does not track app usage or calculate focus scores. When connected, cover art loads from the URL supplied by Spotify.
