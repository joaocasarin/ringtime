# Ringtime — specification (same behavior on macOS, Windows and Linux)

Ringtime, by casarin.dev (https://casarin.dev).
A timer aggregator for items that expire (rings, amulets, etc.).
It is only a stopwatch: it never reads the Tibia client and never sends keys to the game.
Mirrors (see Mirror) show part of a window, but the system draws or captures them; the app never reads their pixels.

## Status (December 2026)

| Part | State |
|---|---|
| macOS app (`mac/`) | **Done**: everything in this file, except where marked otherwise. Tested on every push to `main` and every pull request that changes `mac/`; see "Tests" in `README.md`. |
| Windows app (`windows/`) | **Done**: everything in this file, except where marked otherwise. Windows 11, x64 and Arm64. Tested on every push to `main` and every pull request that changes `windows/` or `shared/`; see "Tests" in `README.md`. Before its first full release it still gets a hand check on a PC with several screens at different scales, with the game in front. |
| Mirrors | **Windows and macOS: done.** On macOS they need the Screen Recording permission. **Linux: not planned yet.** |
| Linux app | **Not started.** Icons are ready in `assets/icons/linux/`. |
| Website | **Not started.** Icons, favicons and manifest are ready in `assets/icons/web/`. |
| Distribution | Through GitHub releases, published from GitHub Actions; see "Publishing a release" in `README.md`. **Mac: in use.** A .dmg with a universal app (Apple silicon and Intel), not notarized. **Windows: pre-releases.** One installer for x64 and Arm64, per user (no administrator needed), not signed. |

Every app runs the cases in `shared/test-cases/` (time text, countdown, overlay sizes and placement, the timers file,
sequences of timer actions, mirror sizes), so they behave the same.

Open decisions:

- The Linux shortcuts (marked TBD below).
- How Linux maps the SF Symbol names in `symbol` and the macOS sound names in `sound` to its own icons and sounds.

Decided on purpose. These are not bugs or missing features:

- While edit mode is on, Esc ends it, so the game doesn't get Esc until editing ends.
- Leaving edit mode in the middle of a drag drops that drag; every finished move and resize is already saved.
- `fireDate` is saved in whole seconds, so after a relaunch a running timer may hit zero up to 1 second early.
- A stopped timer's overlay is hidden; it only shows, dimmed, in edit mode.
- Only the first nine timers have shortcuts.
- Overlay sizes are limited (see Overlay), even if a larger or smaller size was saved before.
- Changing the language restarts the app.
- Windows: overlays don't show over a game in exclusive full screen. The game must run in a window or a borderless window.
- Windows: opening Ringtime while it is already running only brings the running one's window forward.
- The parts of each app that only hand work to the system (app startup, relaunch, playing sounds, posting notifications,
  opening windows, receiving a real key press) have no automated tests; they are checked by hand.
  On Windows that also covers loading the windows' XAML, dragging an overlay with a real mouse, drawing a mirror and
  finding the window under an area.
- A mirror belongs to a window, not to a spot on the screen. The system only mirrors windows; in return the mirror
  follows the window when it moves and keeps showing when something covers it.
- A new mirror is twice the size of the picked area: a ring slot is about 32 pixels, hard to read at its own size.
- Mirrors don't show the mouse pointer: it isn't part of the window's picture.
- **Show only while … is in front** compares programs, not windows, and is off by default. With two screens it hides the
  mirror while a window on the other screen is in front, even though the source is still visible: "in front" can be
  known for sure, "visible" can't.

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
  Over the overlay the pointer is a hand (closed while dragging) on macOS and the move pointer on Windows;
  over that corner it is a diagonal resize arrow.
  A strip above each overlay shows its shortcuts (e.g. `⇧⌘1 restart`, `⌃⌘1 on/off`; `Ctrl+Shift+1 restart` on Windows),
  in a shorter form when the overlay is narrow.
  The strip is not part of the saved frame.
- **Size limits**, so the time stays readable and the overlay doesn't cover the game:
  height 28–120 (the text is half the height), width 2.5–5 × the height (room for the icon and `59:59`).
  Resizing stops at the limits, keeping the top-left corner in place. A frame saved outside them is shown within them, from the same corner.
- Windows: an overlay whose saved frame isn't on any screen (for example, a monitor was unplugged) shows at the default spot
  for its place in the list. Its saved frame is kept until it is moved.
- **Esc** ends edit mode, keeping every move and resize (each one is saved when the mouse is released).
  With another app in front, Esc is a global shortcut held only while editing, so it works everywhere else again afterwards.
  A Ringtime menu, the timer editor or any other sheet that is open gets Esc first.
- Overlays are independent and can sit on top of each other.

## Mirror

A live copy of part of another window, on top of everything. Windows: a DWM thumbnail, so Windows draws it and Ringtime
never copies pixels. macOS: ScreenCaptureKit, 30 frames a second, each handed to the screen as a GPU surface that
Ringtime never reads; it needs the Screen Recording permission.

- **Making one**: the mirror button next to **+** dims every screen; dragging a rectangle picks the area (Esc or a right
  click cancels; a click without a drag does nothing). The area belongs to the top window under its center, skipping
  Ringtime's own windows, other apps' click-through windows (macOS: menus, the Dock and floating panels) and windows on
  another virtual desktop. With no window
  there, the picker stays open and says so. The new mirror is twice the area's size, centered on the usable area of the
  screen it was picked on, and edit mode turns on.
- Like an overlay: borderless, always on top, never takes focus, click-through except in edit mode.
- **Edit mode**: drag to move; the bottom-right corner resizes, keeping the area's shape (the width follows the mouse,
  never under 16); the mouse wheel steps opacity by 10 %. A strip above shows "Mirror 70%", or "Waiting for {program}"
  while disconnected, and a ✕ that removes it. The strip and the border are not part of the saved frame.
- **Opacity** 20–100 % (default 100 %): also a slider in the **Mirrors** tab, shown in edit mode.
- **Show only while {program} is in front** (off by default): the mirror shows only while a window of the source's program
  is in front and the source window isn't minimized. It always shows in edit mode and while Ringtime itself is in front.
  Windows: the system reports focus and minimize changes, so nothing is polled. macOS: it reports which app is in front,
  but not minimizing, so while the option is on the source window is checked once a second.
- **Reconnecting**: the source is saved as a program and a window title, since a window handle dies with its window.
  The program is the process name on Windows and the bundle identifier on macOS.
  While disconnected, the app looks for the program once a second (only a lookup by name while it isn't running).
  macOS: capture doesn't always report that its window closed, so each second the app also checks the window still exists.
  It picks the program's window with the same title, else its top window, so with two game clients each mirror finds its
  own character and with one it comes back even after logging in with another character.
- A mirror whose saved frame isn't on any screen comes back centered on the main screen.
- The area is measured from the source window's top-left corner: in physical pixels on Windows (the window rect, borders
  included), in points on macOS.
- macOS: without the Screen Recording permission, mirrors wait and the main window shows a notice with a button to
  System Settings. An app that isn't signed by Apple loses the permission with each update while System Settings
  still shows it on, so the notice says to remove Ringtime from the list and add it again.

## Notification

- One notification per timer (identifier = `id`), with **Restart** and **Stop** buttons that act only on that timer.
- If notifications are turned off for Ringtime, the main window shows a warning with a button to the system settings.
- Windows: the buttons work while Ringtime runs (it keeps running in the tray). Quitting removes its notifications,
  so no button is left that can't act.
- Windows: a notification only shows for an app with a Start menu shortcut that carries its app id (`dev.casarin.ringtime`).
  The installer makes it, and Ringtime makes or fixes it at startup too, so a copy run without installing works as well.
- Windows: the notification itself is silent. Ringtime plays the timer's sound, so it plays once, and also when notifications are off.

## Global shortcuts

N is the timer's position in the list (1–9). The user picks the modifier keys for each action in Settings
(two or three of ⌃ ⌥ ⇧ ⌘; defaults below); picking the other action's modifiers swaps the two, so they never clash.

| System | Restart / start timer N | On/off: stop timer N (hides it), or restart it from full time if stopped |
|---|---|---|
| macOS | ⇧⌘N (default) | ⌃⌘N (default) |
| Windows | Ctrl+Shift+N (default) | Ctrl+Shift+Alt+N (default) |
| Linux | Ctrl+Shift+N (TBD) | Ctrl+Shift+Alt+N (TBD) |

On Windows the choices are two or three of Ctrl, Alt and Shift: Windows itself uses Win + a number.
The defaults avoid Ctrl+Alt, which is AltGr on many keyboards (on a Brazilian ABNT2 keyboard, AltGr+1 types ¹).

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
  The list has two tabs, **Timers** and **Mirrors**. **+** adds a timer and the mirror button next to it adds a
  mirror; each opens its own tab.
- Closing the last app window (main or Settings) does not quit the app: it stays in the menu bar / tray and edit mode turns off.
  Closing a menu, an overlay or the About panel doesn't count.
- Windows: clicking the tray icon opens the main window.
- Open at login, Windows: Ringtime starts in the tray, without its window. When the entry was turned off in
  Startup apps (Task Manager or Settings), the box shows it off; turning it on in Ringtime turns that back on too.
- Tray menu: Open, each timer (titled like `⇧⌘1  Ring — 6:00`: Start/Restart, Stop, Edit, Remove), Add timer, Edit overlays,
  Settings, About, Quit.

## Languages

- English (US) and Brazilian Portuguese. Picked in Settings (app menu → Settings…, or the tray menu); default follows the system language
  (Portuguese if the first preferred language is any Portuguese, otherwise English).
- One JSON file per language, shared by all platforms: `shared/localization/<code>.json`
  (`{ "language": { "code", "name" }, "strings": { "<key>": "<text>" } }`).
- Keys are English camelCase names (e.g. `mainTitle` → "Timers" / "Temporizadores"); `{name}` marks a placeholder.
  Every language has every key, with the same placeholders as English (the build and the tests check this).
- Code never contains user-facing text, only keys. A missing key falls back to English.
- Changing the language restarts the app (timers keep running and Settings reopens), so menus drawn by the OS switch too.

## Saved file

macOS: `~/Library/Application Support/Ringtime/timers.json`
Windows: `%APPDATA%\Ringtime\timers.json` · Linux: `~/.config/Ringtime/timers.json`

Settings (language, shortcut modifiers) are kept apart from the timers: in the app's preferences on macOS, and in
`settings.json` next to `timers.json` on Windows. Mirrors are in `mirrors.json`, next to `timers.json` (see the end of this section).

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

`id` is written in upper case. `fireDate` is stored in whole seconds (the fraction is dropped).
`symbol` is an SF Symbol name and `sound` a macOS sound name on every system: Windows shows a matching glyph
from Segoe Fluent Icons (or Segoe UI Symbol, where Fluent has none) and plays a matching sound from `C:\Windows\Media`, so the file stays the same everywhere.
`frame` is in the system's screen coordinates, in whole numbers:

- macOS: points, origin at the bottom-left corner of the main screen.
- Windows: `x` and `y` are the top-left corner in physical pixels, origin at the top-left corner of the main screen;
  `width` and `height` are in device-independent pixels (1/96 inch at 100 % scale), so an overlay keeps its size on screens
  with different scales.

- Changes are written shortly after they happen (one write for a burst of changes), and right away when the app quits.
- Fields missing from an older file get their default value. A timer without `frame` gets the default spot for its place in the list.
- A file that can't be read is kept as `timers-unreadable-<date>.json` before anything can overwrite it, and the app starts with no timers.
- On the Mac, timers saved under the app's previous name (`TibiaTimers/timers.json`) are copied over once.

Mirrors, `mirrors.json`, written the same way as `timers.json` (shortly after a change, at quit, `id` in upper case,
an unreadable file kept as `mirrors-unreadable-<date>.json`). A file with no mirrors is never created.

```json
[
  {
    "id": "0A1B…-UUID",
    "program": "client",
    "title": "Tibia - Knight",
    "area": { "x": 1200, "y": 300, "width": 32, "height": 32 },
    "frame": { "x": 928, "y": 488, "width": 64, "height": 64 },
    "opacity": 1,
    "onlyWithSourceInFront": false
  }
]
```

- `program` is the process name on Windows (`client` for Tibia) and the bundle identifier on macOS (`com.tibia.client`);
  `title` is the window title when the area was picked.
- `area` is in the source window's physical pixels on Windows and points on macOS; `frame` follows the same rules as a
  timer's `frame`.
- `onlyWithSourceInFront` missing means `false`. A mirror without `program`, `title`, `area` or `frame`, or with an empty
  `area`, makes the whole file unreadable.
