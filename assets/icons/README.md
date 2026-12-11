# Ringtime icons

The source artwork and ready-made icons for every platform. Colors: background `#0A2239`, ring `#32E0D1`.

| Folder | What it holds | Used for |
|---|---|---|
| `svg/` | `ringtime.svg` (full icon), `ringtime-symbol.svg` (ring only), `ringtime-mono-black.svg` and `ringtime-mono-white.svg` (one color, thicker ring) | The source. Export any new size from these instead of scaling a PNG. |
| `png/` | The full icon, 16 to 1024 px | Anywhere a plain image is needed. |
| `macos/` | `Ringtime.icns`, `Ringtime.iconset/` (16–1024 px, 1× and 2×), `menu-bar/` template images (18 and 36 px) | Reference only. The Mac app builds its icons from `mac/Resources/` (see below). |
| `windows/` | `Ringtime.ico` (16–256 px) for the executable and windows; `tray/` icons, 16–64 px: `white` for dark taskbars, `black` for light ones, `color` | The Windows version. |
| `linux/` | `hicolor/` theme icons (16–512 px and scalable SVG) to install as `Icon=ringtime`; `tray/` PNGs, 16–64 px, in `white`, `black` and `color` | The Linux version. |
| `web/` | Favicons (`.svg`, `.ico`, PNGs), `apple-touch-icon.png`, 192/512 px and maskable icons, `site.webmanifest`, and `head-example.html` with the tags to paste in `<head>` | A website. Publish the folder at the site root, or adjust the paths. |

The small sizes are drawn with a thicker ring so they stay legible; the maskable web icons keep the ring inside the safe center area.

## In the Mac app

- `mac/Resources/AppIcon.icon` — the app icon (Dock, Finder, ⌘Tab), an Icon Composer file made from `svg/ringtime-symbol.svg` on the `#0A2239` background. Xcode builds the current macOS look and the older one from it. Open it in Icon Composer to change it.
- `mac/Resources/Assets.xcassets/MenuBarIcon` — the menu bar icon, from `macos/menu-bar/`. It's a template image: macOS paints it to match the menu bar.
