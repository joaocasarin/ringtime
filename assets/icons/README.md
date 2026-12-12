# Ringtime icons

Colors: background `#0A2239`, ring `#32E0D1`.

Export new sizes from the SVGs in `svg/` rather than scaling a PNG: the small sizes are drawn with a thicker
ring so they stay legible. `ringtime-symbol.svg` is the ring alone; the `mono` files are one color.

| Folder | Notes |
|---|---|
| `macos/` | Reference only: the Mac app uses its own copies in `mac/Resources/` (below). |
| `windows/` | `Ringtime.ico` for the executable and windows. Tray icons: `white` for dark taskbars, `black` for light ones. |
| `linux/` | Install `hicolor/` into the icon theme and set `Icon=ringtime` in the `.desktop` file. Tray: same `white` and `black` choice. |
| `web/` | Publish at the site root (or adjust the paths) and paste the tags from `head-example.html`. The maskable icons keep the ring in the safe area. |

## In the Mac app

- `mac/Resources/AppIcon.icon` is an Icon Composer file: the ring from `svg/ringtime-symbol.svg` on the background color.
  Xcode builds both the current and the older macOS look from it. Edit it in Icon Composer.
- `mac/Resources/Assets.xcassets/MenuBarIcon` comes from `macos/menu-bar/`. It's a template image,
  so macOS colors it to match the menu bar.
