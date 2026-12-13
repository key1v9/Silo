<p align="center">
  <img src="assets/icon.svg" width="88" height="88" alt="">
</p>

<h1 align="center">Silo</h1>

<p align="center">
  A floating Pomodoro timer for macOS.<br>
  Keep an eye on the clock without leaving the app you’re working in.
</p>

<p align="center">
  <a href="#install">Install</a> ·
  <a href="#your-first-session">Your first session</a> ·
  <a href="#spotify">Spotify</a> ·
  <a href="https://github.com/key1v9/silo/issues">Report an issue</a>
</p>

![Silo’s floating countdown above the expanded panel, showing the third focus round, the next break, and two tasks](assets/silo.png)

Silo sits above your windows as a small countdown. Drag it out of the way, click the time to open your tasks, or hide it from the menu bar while the clock keeps running. There’s no Dock icon, account, or subscription.

## Install

You’ll need **macOS 14 or later**, the Xcode Command Line Tools, and access to this repository. If you don’t have the tools yet, run `xcode-select --install` and finish the installer first.

```sh
git clone https://github.com/key1v9/silo.git
cd silo
./build.sh
open .build/Silo.app
```

The script runs the session tests, builds the app for your Mac, and signs it locally. To keep Silo in Applications, quit it from the menu bar, run `open .build`, and drag **Silo.app** into **Applications**.

## Your first session

Press **Play** to start 25 minutes of focus. A five-minute break starts automatically when the timer ends. Press **Play** when you’re ready for the next round. The four dots track your progress and reset after the fourth break.

| Action | How |
| --- | --- |
| Move the timer | Drag the countdown. |
| Open or close the panel | Click the time or chevron. Clicking another app also closes it. |
| Add a task | Type in **Tasks** and press **Return**. Tasks stay until you remove them. |
| Change the rhythm | Click the gear for 25/5, 50/10, custom durations, or the chime setting. Applying durations resets the cycle. |
| Reset the cycle | Click **Stop**, then **Reset?** to confirm. |
| Find a hidden timer | Click the timer icon in the menu bar and choose **Center timer**. |

Silo saves the end time of a running session. Time still counts while your Mac sleeps or Silo is closed. Pause first if you want to pick up exactly where you left off.

## Spotify

Open the Spotify desktop app to reveal **Music**. Click **Connect Spotify** and allow Silo to control Spotify when macOS asks. You can see the current track, pause playback, or skip a song without leaving your work.

Spotify handles playback independently of the timer. To stop Silo from checking the current track, open the gear menu and select **Disconnect Spotify**.

## Privacy

Session state, tasks, and preferences stay on your Mac. Silo doesn’t track which apps you use or score your focus. The timer works offline. When Spotify is connected, Silo loads album artwork from the URL Spotify provides.

---

Built with SwiftUI and AppKit. No third-party dependencies.
