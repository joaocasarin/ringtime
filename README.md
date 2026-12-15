# Ringtime

A minimal timer aggregator for items that expire, like rings and amulets in Tibia.
Each timer is a small click-through overlay on top of the game. When it hits zero you hear a sound,
its border blinks and a notification offers **Restart** or **Stop**.

Ringtime is only a stopwatch: it never reads the game client and never sends keys to the game.
It can also **mirror** a small part of the game window, like the ring slot, next to your timers
(see [Mirrors](#mirrors)). The system draws or captures the mirror straight to the screen; Ringtime never reads its pixels.

Made by [casarin.dev](https://casarin.dev).

| | |
|---|---|
| Platforms | macOS 14 Sonoma or later. Windows 11, on x64 or Arm64. Linux is planned; [SPEC.md](SPEC.md) has the shared behavior and the status of each version. |
| Built with | Mac: Xcode 27.2, Swift 6.4 (Swift 6 language mode), SwiftUI + AppKit. Windows: .NET 10, C# 14, WPF with the Fluent theme. |
| Languages | English (US), Português (Brasil) |
| License | [MIT](LICENSE) |

## Install on a Mac

1. Download `Ringtime-<version>.dmg` from the newest Mac release on the [releases page](https://github.com/joaocasarin/ringtime/releases) and open it.
2. In the window that opens, drag **Ringtime** onto **Applications**. Then open Ringtime from your Applications folder.
3. macOS blocks it the first time, because the app isn't notarized by Apple. Open
   **System Settings › Privacy & Security**, scroll down and click **Open Anyway** next to Ringtime.
   This is needed once for each version you download.
4. When macOS asks whether Ringtime may send notifications, click **Allow**.

Requires macOS 14 Sonoma or later, on Apple silicon or Intel.
The steps below use the English names; on a Mac set to Portuguese, Ringtime shows them in Portuguese.

## Install on Windows

1. Download `Ringtime-Setup-<version>.exe` from the newest Windows release on the [releases page](https://github.com/joaocasarin/ringtime/releases) and open it.
2. Windows may show "Windows protected your PC", because the installer isn't signed yet (see [Code signing policy](#code-signing-policy)).
   Click **More info**, then **Run anyway**.
3. Follow the installer. Tick **Open when Windows starts** to have Ringtime ready in the tray after every sign-in.

Requires Windows 11, on x64 or Arm64: the same installer picks the right build. It installs for your user only and
doesn't ask for an administrator. Uninstall it from **Settings › Apps › Installed apps**.

Run the game in a window or a borderless window: overlays can't show over a game in exclusive full screen.

## Getting started

1. Click **+** (or **Add timer**) and fill in:
   - **Item duration**: how long the ring or amulet lasts, for example 10 min.
   - **Hit zero before it ends**: how many seconds early you want the alert, to have time to swap it.
   - A name, an icon and a sound. **Opacity** sets how see-through the overlay is.
2. Click **Edit overlays**. Drag each timer's overlay to where you want it over the game,
   and resize it from its bottom-right corner. Press **Esc** when you're done.
3. In the game, press **⇧⌘1** on a Mac or **Ctrl+Shift+1** on Windows to start the first timer in the list
   (2 for the second, and so on). Press it again to restart it from the full time; press **⌃⌘1** or **Ctrl+Shift+Alt+1** to stop it.
4. When it hits zero, a sound plays, the overlay's border blinks red and a notification offers **Restart** or **Stop**.

You can close the main window: Ringtime keeps running in the menu bar (Mac) or the tray (Windows), where its icon gives
you every timer, **Edit overlays**, **Settings…** and **Quit**. To have it ready every time, turn on **Open at login**
(Mac) or **Open when Windows starts** at the bottom of the main window.

## Shortcuts

| Mac | Windows | What it does |
|---|---|---|
| ⇧⌘1 … ⇧⌘9 | Ctrl+Shift+1 … 9 | Restart timer 1…9 from the full time |
| ⌃⌘1 … ⌃⌘9 | Ctrl+Shift+Alt+1 … 9 | Stop timer 1…9, or start it again if it is stopped |
| Esc (edit mode) | Esc (edit mode) | Keep the overlay changes and leave edit mode, even with the game in front |

Other modifier keys can be picked in Settings. On a Mac, ⇧⌘3, ⇧⌘4 and ⇧⌘5 are also the screenshot shortcuts,
which macOS handles first: to use them for timers 3–5, turn them off in
System Settings › Keyboard › Keyboard Shortcuts › Screenshots.
On Windows, a shortcut another app already holds can't reach Ringtime: the main window lists those, and Settings explains each one.

Overlays can't be resized past limits that keep the time readable and the overlay off most of the screen.
Changing the language restarts Ringtime; timers keep running.

## Mirrors

A mirror shows a part of another window, like the ring or amulet slot, live and on top of everything, wherever you
place it. It works like a timer overlay: click-through, moved and resized in edit mode.

1. Click the mirror button next to **+** at the top of the main window. The screen dims.
2. Drag over the part you want to mirror. The mirror appears at twice that size, centered on that screen, in edit mode.
3. Drag it into place and resize it from its bottom-right corner; it keeps the shape of the area. Press **Esc** when you're done.

In edit mode, the **Mirrors** tab has an opacity slider for each mirror (the mouse wheel over the mirror does the same),
and **Show only while … is in front**, which hides the mirror while another program is in front or its window is minimized.
Remove a mirror with the trash button in the list or the ✕ on its strip.

On a Mac, mirrors need the **Screen Recording** permission, since macOS lets an app show another app's window only
by capturing it. The first mirror asks for it; turn Ringtime on, then quit and reopen Ringtime. macOS asks you again
from time to time to confirm it (macOS 15 Sequoia and later). Ringtime isn't signed by Apple, so **after each update**
macOS stops honoring the permission even though System Settings still shows it on: the main window then shows a notice.
Open **System Settings › Privacy & Security › Screen Recording**, remove Ringtime with **−**, add it again with **+**,
and reopen Ringtime.

A mirror belongs to a window, not to a spot on the screen, so it keeps showing the same part when the window moves or
something covers it. When that program closes, the mirror waits, and it comes back by itself when the program opens a
window again: the one with the same title first (so with two game clients each mirror finds its own character), or else
the program's top window.

Limits:

- On Windows, like the overlays, mirrors can't show a game in exclusive full screen; use a window or a borderless window.
- A minimized window has no picture: the mirror freezes on its last frame, or hides with **Show only while … is in front**.
- If the program reopens with another size or layout, the mirrored part may be off. Remove the mirror and make it again.
- The mouse pointer isn't part of the window's picture, so it doesn't show in the mirror.
- With **Show only while … is in front** and two screens, clicking a window on the other screen hides the mirror, even
  though the game is still visible.

## Code

```
ringtime/
├── SPEC.md               behavior shared by every platform, and what is done or planned
├── .github/workflows/    Tests and releases for each platform (see Publishing a release)
├── assets/icons/         icon sources and ready-made icons for every platform (see its README)
├── shared/
│   ├── localization/     one JSON file per language: all user-facing text, for every platform
│   └── test-cases/       cases every app runs, so they behave the same
├── mac/
│   ├── Sources/Ringtime/
│   │   ├── App/          startup, windows, relaunch, Esc in edit mode
│   │   ├── Models/       timer data, overlay frame, shortcut modifiers, icon and sound choices
│   │   ├── Store/        TimerStore (state and actions), the timers file, settings, overlay placement
│   │   ├── Overlay/      overlay windows, dragging and resizing, size limits, mirror sizes
│   │   ├── Mirror/       area picker, mirror windows, screen capture, finding and reconnecting windows
│   │   ├── Alerts/       notifications and global shortcuts
│   │   ├── Localization/ text keys, language files, tr()
│   │   ├── Views/        main window, editor, menu bar, settings
│   │   └── Support/      formatting, sounds, logging
│   ├── RingtimeTests/
│   ├── Resources/
│   │   └── en.lproj, pt-BR.lproj  needed for macOS to draw its own menus (Hide, Quit…) in that language
│   ├── scripts/
│   │   ├── check-l10n.py       build step that fails if a language file misses a key
│   │   └── test-summary.py     results and coverage shown on each GitHub Actions run
│   └── build.sh          universal Release build; with a version, also the release .dmg
└── windows/
    ├── src/
    │   ├── Ringtime.Core/      everything that doesn't need Windows: TimerStore, the timers, mirrors and
    │   │                       settings files, overlay and mirror sizes, text keys. Builds and tests on any system.
    │   └── Ringtime.Windows/   the WPF app
    │       ├── App/            single instance, relaunch, open at sign-in, Esc in edit mode
    │       ├── Overlay/        overlay windows, dragging and resizing
    │       ├── Mirror/         area picker, mirror windows (DWM thumbnails), finding and reconnecting windows
    │       ├── Alerts/         notifications, the Start menu shortcut they need, global shortcuts
    │       ├── Tray/           tray icon and menu
    │       ├── Views/          main window, editor, settings, about, hover colors
    │       └── Support/        icons, sounds, logging, Win32 calls
    ├── tests/
    │   ├── Ringtime.Core.Tests/     also runs the cases in shared/test-cases/
    │   └── Ringtime.Windows.Tests/  only runs on Windows
    ├── installer/Ringtime.iss       Inno Setup script for the installer
    ├── scripts/test-summary.py      results and coverage shown on each GitHub Actions run
    └── build.ps1         Release build for x64 and Arm64; with a version, also the installer
```

On both, views call `TimerStore` directly; there are no other layers.

Your timers live outside the project, so every build uses the same timers:
`~/Library/Application Support/Ringtime/timers.json` on a Mac, `%APPDATA%\Ringtime\timers.json` on Windows.
Mirrors are in `mirrors.json`, next to them.

## Running from Xcode

Open `mac/Ringtime.xcodeproj` and press ⌘R. No Apple developer account is needed.

- Quit any other running Ringtime first: two copies show double overlays and fight over the shortcuts.
- Changing the language restarts the app, and the new instance is no longer attached to Xcode. Press ⌘R again to debug it.
- Logs are under the subsystem `dev.casarin.ringtime`, in Xcode's console or in Console.app.
- Each build is signed ad hoc, so macOS ties the Screen Recording permission to that exact build. When mirrors stay
  on "Waiting for…" after a rebuild, quit Ringtime, run `tccutil reset ScreenCapture dev.casarin.ringtime`, and give
  the permission again. Other copies of the app (like `mac/build/Ringtime.app`) can take the permission instead; delete them.

## Running on Windows

Needs the .NET 10 SDK. In `windows/`:
```powershell
dotnet run --project src/Ringtime.Windows
```

- Only one Ringtime runs at a time: with an installed one open, the new one only brings it forward. Quit it from the tray first.
- The log is `%LOCALAPPDATA%\Ringtime\ringtime.log`. A crash while the app is still loading happens before the log starts:
  find it in Event Viewer › Windows Logs › Application, as a ".NET Runtime" error.

The app also builds on a Mac (`dotnet build` in `windows/`), to check that it compiles; it only runs on Windows.

## Tests

**Mac**: ⌘U in Xcode, or:
```bash
cd mac && xcodebuild test -project Ringtime.xcodeproj -scheme Ringtime -destination "platform=macOS"
```

The tests run inside the app, which then skips its overlays, alerts and shortcuts. They never touch your real
timers or settings: each test gets a temporary folder and in-memory preferences.
Coverage is on for the app target: after ⌘U, see Report navigator (⌘9) › Coverage.

Some tests register real global shortcuts (⌃⌥⌘1…9, ⌥⇧⌘1…9 and Esc) for a moment. If another app holds one of
those, the matching test fails.

Not covered on purpose: the parts that only hand work to macOS (startup, relaunch, playing sounds,
posting notifications, opening windows, a real key press, capturing a mirror, finding the window under an area).
They are checked by hand. The mirror's sizes, its reconnect choice and its file are covered.

With Xcode open on the same project, `xcodebuild` has occasionally kept running after the tests passed.
Stop it with ⌃C; the results printed above are valid.

**Windows**: in `windows/`, on Windows:
```powershell
dotnet test --solution Ringtime.slnx
```

On a Mac or Linux only the core tests can run, and the project has to be named:
```bash
cd windows && dotnet test --project tests/Ringtime.Core.Tests
```

The tests never touch your real timers, mirrors or settings: they use temporary folders, and the open-at-sign-in tests
write under a test name in the registry and remove it afterwards. Some register real global shortcuts for a moment;
if another app holds one of those, the matching test fails.

Not covered on purpose: the parts that only hand work to Windows (loading the windows' XAML, startup, relaunch,
playing sounds, posting notifications, a real key press, dragging with a real mouse, drawing a mirror, finding the
window under an area). They are checked by hand. The mirror's sizes, its reconnect choice and its file are covered.

## Publishing a release

Mac and Windows are released apart, each with its own version and tags (`mac-v0.3.0`, `windows-v0.1.0`; the older
`v0.1.0` and `v0.2.0` are Mac releases). In GitHub, open **Actions › Mac release** or **Actions › Windows release ›
Run workflow** and type the version as `x.y.z`.
- **Mac release** runs the Mac tests, builds the app for Apple Silicon and Intel, and publishes the .dmg.
- **Windows release** runs the Windows tests and publishes one installer for x64 and Arm64.

Each release also carries the file's SHA-256 and the install steps. The version is stamped into the app only;
the projects keep `0.1.0`.

**Mac tests** runs by itself on every push to `main` and every pull request that touches `mac/`.
When tests fail, the run keeps the `.xcresult` for 7 days; open it in Xcode to see what failed.
**Windows tests** does the same for `windows/` and `shared/`, on an x64 and an Arm64 Windows machine, plus the core
tests on Linux.

Both Mac workflows run on GitHub's `xcode-27` machines with Xcode 27.2. Only the Apple Silicon half of the app is ever tested there:
no GitHub-hosted Intel machine has Xcode 27.

`cd mac && ./build.sh 0.2.0` builds the same .dmg locally, in `mac/build/`. Without a version it only builds the app.
On Windows, `.\build.ps1 0.2.0` in `windows/` builds the installer in `windows/artifacts/`; it needs
[Inno Setup 7](https://jrsoftware.org/isinfo.php). Without a version it only builds the app, in `windows/artifacts/publish/`.

The Mac app isn't notarized (that needs a paid Apple Developer membership), so anyone who downloads it has to allow it once:
open it, then System Settings › Privacy & Security › **Open Anyway**. The Hardened Runtime that notarization needs is already on.
The Windows installer isn't signed either, so SmartScreen warns about it until it is clicked through with **More info › Run anyway**.

## Code signing policy

The Windows installer is unsigned for now. Once the releases are signed:

- Only files built by the **Windows release** workflow in this repository, from `main`, are signed: Ringtime's own
  programs and the installer. Nothing built on a personal computer is signed.
- Committers and reviewers: [joaocasarin](https://github.com/joaocasarin)
- Approvers: [joaocasarin](https://github.com/joaocasarin). Every signed release is approved by hand.

**Privacy**: This program will not transfer any information to other networked systems unless specifically requested
by the user or the person installing or operating it.

## Troubleshooting

**Sound and blinking work, but no notification appears.** Notifications are off for Ringtime, and the main
window shows an orange notice with a button to turn them on. After "Don't Allow" macOS never asks again, so
System Settings › Notifications › Ringtime is the only way back. A Focus mode can also hide them.
On Windows, turn them on in **Settings › System › Notifications**; Do not disturb can also hide them.

**On Windows, the overlays don't show over the game.** The game is in exclusive full screen. Switch it to a window or a borderless window.

**The build fails with "missing key" or "add it to … xcfilelist".** A language file is missing a text,
or a new language file isn't listed. See below.

## Adding a text or a language

All user-facing text is in `shared/localization/<language>.json`; code only uses keys, as in `tr(.mainTitle)`.

**New text**
1. Add a case to `enum L10n` (`mac/Sources/Ringtime/Localization/L10n.swift`) and to `enum L10n`
   (`windows/src/Ringtime.Core/Localization/L10n.cs`).
2. Add the key to **every** JSON file. `{name}` in a text is filled by `tr(.key, ["name": value])`.

A text only one platform shows still goes in both enums and every JSON file, so the files stay the same for all.

**New language** (example: Spanish)
1. Copy `en-US.json` to `es-ES.json`, set `"code": "es-ES"` and `"name": "Español (España)"`, and translate it.
2. Add `case esES = "es-ES"` to `enum AppLanguage`.
3. List the file in `scripts/localization-files.xcfilelist`: the build step can only read listed files.
4. Add `<string>es</string>` to `CFBundleLocalizations` in `Resources/Info.plist`, and create
   `Resources/es.lproj/InfoPlist.strings`, ticking Spanish in its File inspector › Localization.
5. On Windows, add the language to `AppLanguage.All` (`windows/src/Ringtime.Core/Localization/AppLanguage.cs`).
   The JSON files are built into the app, so nothing else needs listing. For the installer's own pages, add the
   language to `[Languages]` and `[CustomMessages]` in `windows/installer/Ringtime.iss`.

## License

Ringtime is free software under the [MIT License](LICENSE): anyone may use, copy, change and share it.

## Project settings worth knowing

**Mac**

| Setting | Value | Why |
|---|---|---|
| Default actor isolation | MainActor | Code runs on the main thread unless marked otherwise. Swift 6 mode checks data races at compile time. |
| Deployment target | macOS 14 | The app needs nothing newer, so players on Sonoma can run it. |
| App Sandbox | Off | Not needed outside the Mac App Store, and it would block the relaunch after a language change. |
| Info.plist | Generated | Xcode builds it from build settings; `Resources/Info.plist` only adds `CFBundleLocalizations`. |
| User script sandboxing | On | The localization build step may only read files listed in `scripts/localization-files.xcfilelist`. |
| Signing | Sign to Run Locally | Builds and runs without a developer account. |

**Windows** (`windows/Directory.Build.props` and the app's `.csproj`)

| Setting | Value | Why |
|---|---|---|
| Warnings | Errors | A warning fails the build, here and in CI. |
| `EnableWindowsTargeting` | On | Lets the WPF app build on a Mac or Linux, to check that it compiles. |
| Target | `net10.0-windows10.0.19041.0` | The Windows notification API needs a Windows 10 SDK target. |
| Publishing | Self-contained | Players don't have to install .NET. |
| Installer | Per user | Installs without an administrator, under the user's own Programs folder. |
