# Ringtime

A minimal timer aggregator for items that expire, like rings and amulets in Tibia.
Each timer is a small click-through overlay on top of the game. When it hits zero you hear a sound,
its border blinks and a notification offers **Restart** or **Stop**.

Ringtime is only a stopwatch: it never reads the game client, never looks at the screen and never sends keys to the game.

Made by [casarin.dev](https://casarin.dev).

| | |
|---|---|
| Platforms | macOS 14 Sonoma or later (Windows and Linux planned, see [SPEC.md](SPEC.md)) |
| Built with | Xcode 27.2, Swift 6.4 (Swift 6 language mode), SwiftUI + AppKit |
| Languages | English (US), Português (Brasil) |

---

## Using Ringtime

| Shortcut | What it does |
|---|---|
| ⇧⌘1 … ⇧⌘9 | Restart timer 1…9 from the full time |
| ⌃⌘1 … ⌃⌘9 | On/off: stop timer 1…9 (it disappears), or start it again if it is stopped |

These are the defaults: pick other modifier keys in **Settings** (for example ⌥⌘ instead of ⇧⌘).
If a shortcut is taken by macOS or another app, the main window shows a warning.

> ⇧⌘3, ⇧⌘4 and ⇧⌘5 are also macOS screenshot shortcuts, and macOS gets them first.
> To use them for timers 3–5, turn the screenshot shortcuts off in
> System Settings › Keyboard › Keyboard Shortcuts › Screenshots.
> Ringtime logs a warning for every shortcut macOS has taken (see *Reading the logs* below).

- **Edit overlays** (main window or menu bar icon): drag overlays around, resize them from the bottom-right corner (within limits that keep the time readable and the overlay off most of the screen) and set each one's opacity. Press **Esc** to finish: it keeps the changes and leaves edit mode, even with the game in front.
- **Settings** (Ringtime › Settings…, ⌘,): pick the language. Ringtime restarts itself to apply it; timers keep running.
- Closing the main window keeps Ringtime running in the menu bar.

---

## Project layout

```
ringtime/
├── README.md                  ← this file
├── SPEC.md                    ← behavior shared by the Mac, Windows and Linux versions
├── assets/icons/              ← icon artwork (SVG) and ready-made icons for every platform; see its README
└── mac/
    ├── Ringtime.xcodeproj     ← open this in Xcode
    ├── Sources/Ringtime/      ← all Swift code, one type per file
    │   │                        (new files here join the project automatically)
    │   ├── App/                 entry point, app delegate, windows, About panel, relaunch
    │   ├── Models/              TimerItem, overlay frame, icons, sounds, shortcut labels
    │   ├── Store/               TimerStore (state and actions), saved file, overlay placement
    │   ├── Overlay/             overlay windows, edit-mode handle, overlay views
    │   ├── Alerts/              notifications and global shortcuts
    │   ├── Localization/        text keys (L10n), language files, Localizer and tr()
    │   ├── Views/               SwiftUI screens: Main/, Editor/, MenuBar/, Settings/
    │   └── Support/             time and percent formatting, sound player, logger
    ├── RingtimeTests/         ← tests (Swift Testing), one folder per area; new files join the test target
    ├── Resources/
    │   ├── AppIcon.icon         app icon (Icon Composer); Xcode builds the current and the older macOS look
    │   ├── Assets.xcassets      menu bar icon (a template image)
    │   ├── Localization/        one JSON file per language (en-US.json, pt-BR.json)
    │   ├── en.lproj, pt-BR.lproj  let macOS draw its own menus in each language
    │   └── Info.plist           only CFBundleLocalizations; Xcode generates the rest
    ├── scripts/
    │   ├── check-l10n.py        build step: every language must have every key
    │   └── localization-files.xcfilelist  files that build step may read
    └── build.sh                 Release build from the terminal
```

**How the code is split:** a type you would look for by name (a screen, a part of a screen, a model, the store)
has its own file. A small piece used in only one place (a chip, a toggle, a row's buttons) stays `private`
in the file that uses it. There are no extra layers: views call `TimerStore` directly.

Your timers and settings are not in the project folder. They live in
`~/Library/Application Support/Ringtime/timers.json` and the app's preferences,
so every build you run uses the same timers.

---

## Opening the project in Xcode

1. Install **Xcode** from the App Store and open it once so it finishes installing its components.
2. In Xcode choose **File › Open…** and select `mac/Ringtime.xcodeproj`.
   (Or double-click `Ringtime.xcodeproj` in Finder.)
3. At the top of the window, check that the scheme says **Ringtime** and the destination says **My Mac**.

No Apple developer account is needed: the project signs with **Sign to Run Locally**.

## Running the app from Xcode

1. Quit any other Ringtime that is already open (menu bar icon › Quit). Two copies running at once would
   both show overlays and fight over the keyboard shortcuts.
2. Press **⌘R** (Product › Run).
   Xcode builds a complete `Ringtime.app` (Debug configuration) and opens it with the debugger attached.
3. The first time, macOS asks whether Ringtime may send notifications: click **Allow**.
4. Press **⌘.** (Product › Stop) to quit it.

While it runs:
- `print` output and Ringtime's logs appear in Xcode's console (View › Debug Area › Activate Console, ⇧⌘C).
- Set a breakpoint by clicking a line number in the editor; the app pauses there.

> Changing the language in Settings restarts Ringtime. The new instance is no longer attached to Xcode
> (the app works normally, but breakpoints and the console stop following it). Press ⌘R again to reattach.

## Running the tests

The tests use Swift Testing (`@Test`, `#expect`) and run inside the app, so they can use its code
through `@testable import Ringtime`. While tests run, the app skips its overlays, alerts and global shortcuts,
and never reads or writes your real timers or settings: tests get a temporary folder and in-memory preferences.

- In Xcode: **⌘U** (Product › Test). Results show in the Test navigator (⌘6).
  To run one test, click the diamond next to it in the editor.
- Coverage: after ⌘U, open the Report navigator (⌘9), pick the test run and choose **Coverage**.
  In the editor, Editor › Code Coverage colors the lines no test reaches.
- From the terminal:
  ```bash
  cd mac && xcodebuild test -project Ringtime.xcodeproj -scheme Ringtime -destination "platform=macOS"
  ```
  With Xcode open on the same project, `xcodebuild` has occasionally stayed running after the tests
  had already passed. If that happens, stop it (⌃C); the results above it are valid.

### What is tested

| Folder in `RingtimeTests/` | Covers |
|---|---|
| `Models/` | Countdown math, time and percent formatting, reading old or corrupted timer files, icons and sounds that exist |
| `Store/` | `TimerStore` (start, stop, on/off, alerts once per run, editing, reordering, delayed and immediate saving) and `TimerStorage` (backup of unreadable files, migration from the old name) |
| `Shortcuts/` | Modifier choices, swapping, saved settings, detection of shortcuts taken by macOS or by another app, holding and releasing Esc |
| `Localization/` | Every language has every text with the same `{placeholders}`; switching languages |
| `Overlay/` | Overlay placement, edit-mode frames, showing and hiding, dragging and resizing within the size limits |
| `Alerts/` | Notification text, buttons and the timer they point to |
| `Editor/` | Minutes/seconds fields, including huge input |
| `Views/` | Every screen builds in each state (empty, running, time's up, edit mode, warnings) |
| `App/` | The app and menu bar icons; which windows count as app windows; Esc ending edit mode (with Ringtime or another app in front, with a menu or sheet open) |
| `Support/` | Shared helpers: temporary folder, in-memory preferences, sample timers |

Not covered on purpose: the parts that only hand work to macOS (app delegate, relaunch, playing sounds,
posting notifications, opening windows). Testing them would open real windows, play sounds or restart the app.

## Debug build

A Debug build is unoptimized and keeps full debug information. It is what ⌘R uses.

1. Press **⌘B** (Product › Build).
2. To find the app: **Product › Show Build Folder in Finder**, then `Products/Debug/Ringtime.app`.

## Release build

A Release build is optimized and is what you share with other people.

**Option A: Archive (recommended for sharing)**
1. Set the destination at the top of the window to **Any Mac** (this builds for Apple Silicon and Intel).
2. **Product › Archive**. When it finishes, the Organizer window opens with the new archive.
3. Click **Distribute App › Custom › Copy App**, choose a folder, and Xcode exports `Ringtime.app`.

**Option B: run a Release build directly**
1. **Product › Scheme › Edit Scheme…** (⌘<), choose **Run** on the left, and set **Build Configuration** to **Release**.
2. Press ⌘R. Set it back to **Debug** when you want to debug again.

**Option C: terminal**
```bash
cd mac && ./build.sh && open build/Ringtime.app
```

### Sharing builds (GitHub releases)

A Mac that downloads a "Sign to Run Locally" app will block it, because it has no Developer ID signature.
Users can still open it with right-click › Open (or System Settings › Privacy & Security › Open Anyway).
To make it open with no warning, you need an Apple Developer Program membership: sign with a
**Developer ID Application** certificate and notarize it (Distribute App › Direct Distribution).
The project already enables the Hardened Runtime, which notarization requires.

---

## Troubleshooting

### The sound plays and the border blinks, but no notification appears
macOS has notifications turned off for Ringtime. The main window then shows an orange notice:
click **Turn On…**, or open **System Settings › Notifications › Ringtime** and turn on **Allow notifications**
(choose the *Banners* or *Alerts* style).
Once you say "Don't Allow" to the first prompt, macOS never asks again, so this is the only way to turn them back on.
Also check that a Focus mode (Do Not Disturb, Gaming…) isn't hiding them.

### Reading the logs outside Xcode
Open **Console.app**, start streaming, and search for `subsystem:dev.casarin.ringtime`. Or in Terminal:
```bash
/usr/bin/log stream --predicate 'subsystem == "dev.casarin.ringtime"'
```

### The build fails with "missing key" or "add it to … xcfilelist"
A language file is missing a text. See *Adding a language or a text* below.

---

## Adding a language or a text

All user-facing text lives in `mac/Resources/Localization/<language>.json`. Code only uses keys: `tr(.mainTitle)`.

**New text**
1. Add a case to `enum L10n` in `Localization/L10n.swift` (for example `case exportButton`).
2. Add `"exportButton": "…"` to **every** JSON file.
3. Use it in code: `Text(tr(.exportButton))`. Use `{name}` in the text for a value, and fill it with `tr(.key, ["name": value])`.

**New language** (example: Spanish)
1. Copy `en-US.json` to `es-ES.json`, set `"code": "es-ES"` and `"name": "Español (España)"`, and translate the texts.
2. Add `case esES = "es-ES"` to `enum AppLanguage` in `Localization/AppLanguage.swift`.
3. Add `$(SRCROOT)/Resources/Localization/es-ES.json` to `scripts/localization-files.xcfilelist`.
4. Add `<string>es</string>` to `CFBundleLocalizations` in `Resources/Info.plist`, and create `Resources/es.lproj/InfoPlist.strings`
   (then in Xcode, select `InfoPlist.strings` and tick Spanish in the File inspector's Localization section).

The build checks every language file and stops with a clear error if a key is missing or unknown.

---

## Project settings (why they are what they are)

These follow the defaults of a new Xcode 27 macOS app, with a few deliberate choices:

| Setting | Value | Why |
|---|---|---|
| Swift language mode | Swift 6 | Full compile-time data-race checking (the newest language mode). |
| Default actor isolation | MainActor | Like new Xcode 27 apps: code runs on the main thread unless it says otherwise. |
| Approachable Concurrency | Yes | Xcode 27 default; simpler concurrency rules. |
| Deployment target | macOS 14 | Lets players on Sonoma and newer run it. The app needs nothing from newer macOS versions. |
| Hardened Runtime | On | Required for notarization. |
| App Sandbox | Off | Not required outside the Mac App Store. Ringtime relaunches itself after a language change, which a sandboxed app can't do this way. |
| Info.plist | Generated | Xcode builds it from the target's build settings; `Resources/Info.plist` only adds `CFBundleLocalizations`. |
| User script sandboxing | On | Xcode 27 default; the localization check may only read the files listed in its `.xcfilelist`. |
| Signing | Sign to Run Locally | No developer account needed to build and run. |
