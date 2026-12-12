# Ringtime — specification (same behavior on macOS, Windows and Linux)

Ringtime, by casarin.dev (https://casarin.dev).
A timer aggregator for items that expire (rings, amulets, etc.).
It is only a stopwatch: it never reads the Tibia client, never looks at the screen and never sends keys to the game.

## Status (December 2026)

| Part | State |
|---|---|
| macOS app (`mac/`) | **Done**: everything in this file, except where marked otherwise. Tested on every push to `main` and every pull request that changes `mac/`; see "Tests" in `README.md`. |
| Windows app | **Not started.** Icons are ready in `assets/icons/windows/`. |
| Linux app | **Not started.** Icons are ready in `assets/icons/linux/`. |
| Website | **Not started.** Icons, favicons and manifest are ready in `assets/icons/web/`. |
| Distribution | **Mac: in use.** Through GitHub releases: a .dmg with a universal app (Apple silicon and Intel), not notarized. Published from GitHub Actions; see "Publishing a release" in `README.md`. |

Open decisions:

- The Windows and Linux shortcuts (marked TBD below).
- How Windows and Linux map the SF Symbol names in `symbol` to their own icons.

Decided on purpose. These are not bugs or missing features:

- While edit mode is on, Esc ends it, so the game doesn't get Esc until editing ends.
- Leaving edit mode in the middle of a drag drops that drag; every finished move and resize is already saved.
- `fireDate` is saved in whole seconds, so after a relaunch a running timer may hit zero up to 1 second early.
- A stopped timer's overlay is hidden; it only shows, dimmed, in edit mode.
- Only the first nine timers have shortcuts.
- Overlay sizes are limited (see Overlay), even if a larger or smaller size was saved before.
- Changing the language restarts the app.
- The parts of the Mac app that only hand work to macOS (app startup, relaunch, playing sounds, posting notifications,
  opening windows, receiving a real key press) have no automated tests; they are checked by hand.

## Concepts

| Field | Meaning |
|---|---|
| `duration` | How long the item lasts, in seconds. |
| `warnBefore` | How many seconds before the item runs out the timer should **hit zero** (time to swap and sell the item). |
| countdown | The overlay counts `duration − warnBefore` down to zero, and never less than 1 second. |

Timer states:

- **Stopped** (`fireDate = null`): the overlay is hidden. In edit mode it shows, dimmed, with the full countdown.
- **Running** (`fireDate` in the future): the overlay shows the countdown.
- **Time's up** (`fireDate` in the past): sound + notification + **blinking red border** on the overlay until it is restarted or stopped.
  The alert happens once per run. The border always blinks, so the alert stays visible even with Do Not Disturb / Focus on.

Time is shown as `m:ss`, or `h:mm:ss` from one hour up, rounding partial seconds up (so `0:00` only once it really hit zero).

Actions:

- **Restart / Start**: `fireDate = now + countdown`; removes its notification.
- **Stop**: `fireDate = null`; the overlay disappears; removes its notification.
- **On/off** (shortcut only): Stop if running; otherwise Restart. The overlay reappears where it was.
- **Edit**: changes name, icon, duration, warning, sound and opacity. A running countdown and the overlay position are kept.
  Saving an edit of a timer removed in the meantime doesn't bring it back.
- **Remove**: also removes its notification and overlay.

Editor values: minutes 0–99 999, seconds 0–59; opacity 15–100 % (default 80 %); new timers are named "New timer".

## Overlay

- One window per timer: borderless, transparent background, always on top, on every Space / full screen.
  It never takes focus from the game and can be placed anywhere, even over the menu bar.
- Click-through (clicks reach the game), except in **edit mode**.
- New overlays (170 × 56) stack down the top-left corner of the main screen; after eight they start again from the top.
- In edit mode: drag to move; bottom-right corner resizes; opacity is set per timer.
  The pointer is a hand over the overlay (closed while dragging) and a diagonal resize arrow over that corner.
  A strip above each overlay shows its shortcuts (e.g. `⇧⌘1 restart`, `⌃⌘1 on/off`), in a shorter form when the overlay is narrow.
  The strip is not part of the saved frame.
- **Size limits**, so the time stays readable and the overlay doesn't cover the game:
  height 28–120 (the text is half the height), width 2.5–5 × the height (room for the icon and `59:59`).
  Resizing stops at the limits, keeping the top-left corner in place. A frame saved outside them is shown within them, from the same corner.
- **Esc** ends edit mode, keeping every move and resize (each one is saved when the mouse is released).
  With another app in front, Esc is a global shortcut held only while editing, so it works everywhere else again afterwards.
  A Ringtime menu, the timer editor or any other sheet that is open gets Esc first.
- Overlays are independent and can sit on top of each other.

## Notification

- One notification per timer (identifier = `id`), with **Restart** and **Stop** buttons that act only on that timer.
- If notifications are turned off for Ringtime, the main window shows a warning with a button to the system settings.

## Global shortcuts

N is the timer's position in the list (1–9). The user picks the modifier keys for each action in Settings
(two or three of ⌃ ⌥ ⇧ ⌘; defaults below); picking the other action's modifiers swaps the two, so they never clash.

| System | Restart / start timer N | On/off: stop timer N (hides it), or restart it from full time if stopped |
|---|---|---|
| macOS | ⇧⌘N (default) | ⌃⌘N (default) |
| Windows / Linux | Ctrl+Shift+N (TBD) | Ctrl+Alt+N (TBD) |

A shortcut the OS or another app already takes can't reach Ringtime. For timers that exist, the main window
shows a warning listing those shortcuts, with a button to Settings, where each one is explained.
Plus **Esc** while in edit mode (see Overlay).

## Branding

- App name: **Ringtime**. Bundle / app id: `dev.casarin.ringtime`.
- About panel: "Made by casarin.dev" linking to https://casarin.dev. Reachable from the app menu and the tray menu.
- Icons for every platform are in `assets/icons/` (see its README), made from the SVGs in `assets/icons/svg/`.
  Colors: background `#0A2239`, ring `#32E0D1`.

| Where | macOS | Windows | Linux |
|---|---|---|---|
| App icon | `mac/Resources/AppIcon.icon` (Icon Composer) | `windows/Ringtime.ico` | `linux/hicolor/` (`Icon=ringtime`) |
| Menu bar / tray | Template image, painted by macOS | `windows/tray/`: `white` on dark taskbars, `black` on light ones, or `color` | `linux/tray/`: same three |

## Main window and tray

- Window: timer list, add, edit, remove, reorder, toggle edit mode, open at login, warnings (notifications off, shortcuts taken).
- Closing the last app window (main or Settings) does not quit the app: it stays in the menu bar / tray and edit mode turns off.
  Closing a menu, an overlay or the About panel doesn't count.
- Tray menu: Open, each timer (titled like `⇧⌘1  Ring — 6:00`: Start/Restart, Stop, Edit, Remove), Add timer, Edit overlays,
  Settings, About, Quit.

## Languages

- English (US) and Brazilian Portuguese. Picked in Settings (app menu → Settings…, or the tray menu); default follows the system language
  (Portuguese if the first preferred language is any Portuguese, otherwise English).
- One JSON file per language, shared by all platforms: `mac/Resources/Localization/<code>.json`
  (`{ "language": { "code", "name" }, "strings": { "<key>": "<text>" } }`).
- Keys are English camelCase names (e.g. `mainTitle` → "Timers" / "Temporizadores"); `{name}` marks a placeholder.
  Every language has every key, with the same placeholders as English (the build and the tests check this).
- Code never contains user-facing text, only keys. A missing key falls back to English.
- Changing the language restarts the app (timers keep running and Settings reopens), so menus drawn by the OS switch too.

## Saved file

macOS: `~/Library/Application Support/Ringtime/timers.json`
Windows: `%APPDATA%\Ringtime\timers.json` · Linux: `~/.config/Ringtime/timers.json`

```json
[
  {
    "id": "5E0F…-UUID",
    "name": "Ring",
    "symbol": "circle.circle",
    "duration": 600,
    "warnBefore": 10,
    "sound": "Glass",
    "opacity": 0.8,
    "frame": { "x": 40, "y": 900, "width": 170, "height": 56 },
    "fireDate": "2026-12-08T20:15:00Z"
  }
]
```

`symbol` is an SF Symbol name on the Mac; Windows and Linux map it to an equivalent icon.
`frame` is in the system's screen coordinates (on the Mac the origin is the bottom-left corner), in whole points.
`fireDate` is stored in whole seconds.

- Changes are written shortly after they happen (one write for a burst of changes), and right away when the app quits.
- Fields missing from an older file get their default value. A timer without `frame` gets the default spot for its place in the list.
- A file that can't be read is kept as `timers-unreadable-<date>.json` before anything can overwrite it, and the app starts with no timers.
- On the Mac, timers saved under the app's previous name (`TibiaTimers/timers.json`) are copied over once.
