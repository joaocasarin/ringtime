# Ringtime

A minimal timer aggregator for items that expire, like rings and amulets in Tibia.
Each timer is a small click-through overlay on top of the game. When it hits zero you hear a sound,
its border blinks and a notification offers **Restart** or **Stop**.

Ringtime is only a stopwatch: it never reads the game client, never looks at the screen and never sends keys to the game.

Made by [casarin.dev](https://casarin.dev).

| | |
|---|---|
| Platforms | macOS 14 Sonoma or later. Windows and Linux are planned; [SPEC.md](SPEC.md) has the shared behavior and the status of each version. |
| Built with | Xcode 27.2, Swift 6.4 (Swift 6 language mode), SwiftUI + AppKit |
| Languages | English (US), Português (Brasil) |

## Install

1. Download `Ringtime-<version>.dmg` from the newest Mac release on the [releases page](https://github.com/joaocasarin/ringtime/releases) and open it.
2. In the window that opens, drag **Ringtime** onto **Applications**. Then open Ringtime from your Applications folder.
3. macOS blocks it the first time, because the app isn't notarized by Apple. Open
   **System Settings › Privacy & Security**, scroll down and click **Open Anyway** next to Ringtime.
   This is needed once for each version you download.
4. When macOS asks whether Ringtime may send notifications, click **Allow**.

Requires macOS 14 Sonoma or later, on Apple silicon or Intel.
The steps below use the English names; on a Mac set to Portuguese, Ringtime shows them in Portuguese.

## Getting started

1. Click **+** (or **Add timer**) and fill in:
   - **Item duration**: how long the ring or amulet lasts, for example 10 min.
   - **Hit zero before it ends**: how many seconds early you want the alert, to have time to swap it.
   - A name, an icon and a sound. **Opacity** sets how see-through the overlay is.
2. Click **Edit overlays**. Drag each timer's overlay to where you want it over the game,
   and resize it from its bottom-right corner. Press **Esc** when you're done.
3. In the game, press **⇧⌘1** to start the first timer in the list (⇧⌘2 for the second, and so on).
   Press it again to restart it from the full time; press **⌃⌘1** to stop it.
4. When it hits zero, a sound plays, the overlay's border blinks red and a notification offers **Restart** or **Stop**.

You can close the main window: Ringtime keeps running in the menu bar, where its icon gives you every timer,
**Edit overlays**, **Settings…** and **Quit**. To have it ready every time, turn on **Open at login** at the bottom of the main window.

## Shortcuts

| Shortcut | What it does |
|---|---|
| ⇧⌘1 … ⇧⌘9 | Restart timer 1…9 from the full time |
| ⌃⌘1 … ⌃⌘9 | Stop timer 1…9, or start it again if it is stopped |
| Esc (edit mode) | Keep the overlay changes and leave edit mode, even with the game in front |

Other modifier keys can be picked in Settings. ⇧⌘3, ⇧⌘4 and ⇧⌘5 are also the macOS screenshot shortcuts,
which macOS handles first: to use them for timers 3–5, turn them off in
System Settings › Keyboard › Keyboard Shortcuts › Screenshots.

Overlays can't be resized past limits that keep the time readable and the overlay off most of the screen.
Changing the language restarts Ringtime; timers keep running.

## Code

```
ringtime/
├── SPEC.md               behavior shared by every platform, and what is done or planned
├── .github/workflows/    Tests and releases for each platform (see Publishing a release)
├── assets/icons/         icon sources and ready-made icons for every platform (see its README)
├── shared/localization/  one JSON file per language: all user-facing text, for every platform
└── mac/
    ├── Sources/Ringtime/
    │   ├── App/          startup, windows, relaunch, Esc in edit mode
    │   ├── Models/       timer data, overlay frame, shortcut modifiers, icon and sound choices
    │   ├── Store/        TimerStore (state and actions), the timers file, settings, overlay placement
    │   ├── Overlay/      overlay windows, dragging and resizing, size limits
    │   ├── Alerts/       notifications and global shortcuts
    │   ├── Localization/ text keys, language files, tr()
    │   ├── Views/        main window, editor, menu bar, settings
    │   └── Support/      formatting, sounds, logging
    ├── RingtimeTests/
    ├── Resources/
    │   └── en.lproj, pt-BR.lproj  needed for macOS to draw its own menus (Hide, Quit…) in that language
    ├── scripts/
    │   ├── check-l10n.py       build step that fails if a language file misses a key
    │   └── test-summary.py     results and coverage shown on each GitHub Actions run
    └── build.sh          universal Release build; with a version, also the release .dmg
```

Views call `TimerStore` directly; there are no other layers.

Your timers live in `~/Library/Application Support/Ringtime/timers.json`, outside the project,
so every build uses the same timers.

## Running from Xcode

Open `mac/Ringtime.xcodeproj` and press ⌘R. No Apple developer account is needed.

- Quit any other running Ringtime first: two copies show double overlays and fight over the shortcuts.
- Changing the language restarts the app, and the new instance is no longer attached to Xcode. Press ⌘R again to debug it.
- Logs are under the subsystem `dev.casarin.ringtime`, in Xcode's console or in Console.app.

## Tests

⌘U in Xcode, or:
```bash
cd mac && xcodebuild test -project Ringtime.xcodeproj -scheme Ringtime -destination "platform=macOS"
```

The tests run inside the app, which then skips its overlays, alerts and shortcuts. They never touch your real
timers or settings: each test gets a temporary folder and in-memory preferences.
Coverage is on for the app target: after ⌘U, see Report navigator (⌘9) › Coverage.

Some tests register real global shortcuts (⌃⌥⌘1…9, ⌥⇧⌘1…9 and Esc) for a moment. If another app holds one of
those, the matching test fails.

Not covered on purpose: the parts that only hand work to macOS (startup, relaunch, playing sounds,
posting notifications, opening windows, a real key press). They are checked by hand.

With Xcode open on the same project, `xcodebuild` has occasionally kept running after the tests passed.
Stop it with ⌃C; the results printed above are valid.

## Publishing a release

Mac and Windows are released apart, each with its own version and tags (`mac-v0.3.0`, `windows-v0.1.0`; the older
`v0.1.0` and `v0.2.0` are Mac releases). In GitHub, open **Actions › Mac release** or **Actions › Windows release ›
Run workflow** and type the version (like `0.2.0`).
- **Mac release** runs the Mac tests, builds the app for Apple Silicon and Intel, and publishes the .dmg.
- **Windows release** runs the Windows tests and publishes one installer for x64 and Arm64.

Each release also carries the file's SHA-256 and the install steps. The version is stamped into the app only;
the projects keep `0.1.0`.

**Mac tests** runs by itself on every push to `main` and every pull request that touches `mac/`.
When tests fail, the run keeps the `.xcresult` for 7 days; open it in Xcode to see what failed.

Both run on GitHub's `xcode-27` machines with Xcode 27.2. Only the Apple Silicon half of the app is ever tested there:
no GitHub-hosted Intel machine has Xcode 27.

`cd mac && ./build.sh 0.2.0` builds the same .dmg locally, in `mac/build/`. Without a version it only builds the app.

The app isn't notarized (that needs a paid Apple Developer membership), so anyone who downloads it has to allow it once:
open it, then System Settings › Privacy & Security › **Open Anyway**. The Hardened Runtime that notarization needs is already on.

## Troubleshooting

**Sound and blinking work, but no notification appears.** Notifications are off for Ringtime, and the main
window shows an orange notice with a button to turn them on. After "Don't Allow" macOS never asks again, so
System Settings › Notifications › Ringtime is the only way back. A Focus mode can also hide them.

**The build fails with "missing key" or "add it to … xcfilelist".** A language file is missing a text,
or a new language file isn't listed. See below.

## Adding a text or a language

All user-facing text is in `shared/localization/<language>.json`; code only uses keys, as in `tr(.mainTitle)`.

**New text**
1. Add a case to `enum L10n` (`Localization/L10n.swift`).
2. Add the key to **every** JSON file. `{name}` in a text is filled by `tr(.key, ["name": value])`.

**New language** (example: Spanish)
1. Copy `en-US.json` to `es-ES.json`, set `"code": "es-ES"` and `"name": "Español (España)"`, and translate it.
2. Add `case esES = "es-ES"` to `enum AppLanguage`.
3. List the file in `scripts/localization-files.xcfilelist`: the build step can only read listed files.
4. Add `<string>es</string>` to `CFBundleLocalizations` in `Resources/Info.plist`, and create
   `Resources/es.lproj/InfoPlist.strings`, ticking Spanish in its File inspector › Localization.

## Project settings worth knowing

| Setting | Value | Why |
|---|---|---|
| Default actor isolation | MainActor | Code runs on the main thread unless marked otherwise. Swift 6 mode checks data races at compile time. |
| Deployment target | macOS 14 | The app needs nothing newer, so players on Sonoma can run it. |
| App Sandbox | Off | Not needed outside the Mac App Store, and it would block the relaunch after a language change. |
| Info.plist | Generated | Xcode builds it from build settings; `Resources/Info.plist` only adds `CFBundleLocalizations`. |
| User script sandboxing | On | The localization build step may only read files listed in `scripts/localization-files.xcfilelist`. |
| Signing | Sign to Run Locally | Builds and runs without a developer account. |
