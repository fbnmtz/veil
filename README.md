# Veil (lock screen)

[Português](README.pt-BR.md)

![Veil (lock screen) — lock screen and settings panel](preview.png)

Veil is a clone of the `omarchy.lock` plugin with a customizable lock screen: choose your theme background (image or intro/loop/file video), define exactly which widgets appear, and style the password input box. No pre-configured layout "models". The bar settings panel is part of the same plugin: enabling `veil` gives you both. Nothing here touches `/usr/share/omarchy`; authentication (PAM / fingerprint / `WlSessionLock`) stays exactly as upstream.


- **Plugin ID:** `veil`
- **Kinds:** `service` (lock) and `bar-widget` (settings panel)
- **Config:** `~/.config/omarchy/lock.json` — the only file this plugin writes

## Requirements

- Omarchy with the Quickshell-based Quattro shell and Hyprland.
- `bash` and `python3`, plus the Omarchy helpers already on `PATH`: `omarchy`, `omarchy-shell`, `omarchy-weather-status`, `omarchy-system-stats` and `omarchy-system-wake`.
- Optional: `curl` and network access for the Frankfurter currency widget and wttr.in weather; QtMultimedia for theme intro/loop videos. The remaining widgets read local sources (`/proc`, `df`, UPower).
- No root and no sudo or pkexec is required; PAM, fingerprint setup and `WlSessionLock` are untouched. Nothing is installed outside this plugin folder and `lock.json`.

## Install

```bash
omarchy plugin add https://github.com/fbnmtz/veil.git --enable
```

Or manually:

```bash
git clone https://github.com/fbnmtz/veil.git ~/.config/omarchy/plugins/veil
omarchy-shell shell rescanPlugins
omarchy plugin enable veil --section right
```

Validate the folder at any time with `omarchy plugin validate ~/.config/omarchy/plugins/veil`. Because the manifest declares `omarchy.clonedFrom: "omarchy.lock"`, calls aimed at the stock lock are routed to Veil while it is enabled.

## Files

- `Service.qml` — session lock / preview service; injects `config` and `stats` into both `LockView`s and resolves active vendor backgrounds
- `Panel.qml`, `qml/panel/` — bar widget shell and per-tab panels (`TypeTab`, `WidgetsTab`, `AppearanceTab`, `DisplayTab`, `PasswordTab`, `UserTab`, `VendorsTab`, `PlainText`)
- `qml/lock/` — lock UI and components (`LockView`, `LockConfig`, `Stats`, `UserBadge`, `VideoLayer`, `Zone`, `WidgetHost`, `ValueWidget`)
- `qml/graphics/` — `Gauge`, `Bar`, `Pie`, `Sparkline`
- `js/` — shared JS modules (`Config.js`, `Presets.js`, `Widgets.js`, `StatsModel.js`, `FingerprintModel.js`)
- `scripts/python/` — `lockctl.py` (config writer/validator) and `vendors.py` (vendor discovery and resolver)
- `scripts/bash/` — helper scripts invoked by QML (`stats.sh`, `currency.sh`, `user-info.sh`, `video-path.sh`, `poster.sh`, `theme-images.sh`, `intro-videos.sh`, `background-info.sh`, `fingerprint-check.sh`, `stranded-lock-check.sh`, `wake.sh`, `blank.sh`)
- `i18n/` — translation catalogs (`en.json`, `pt-BR.json`)
- `vendors/` — external lockscreen customization projects (see [`vendors/dynamic-wallpaper/README.md`](vendors/dynamic-wallpaper/README.md) for the bundled `dynamic-wallpaper` vendor)
- `CREDITS.md` — credits for bundled assets and vendored projects

## User configuration

Edit:

```bash
nano ~/.config/omarchy/lock.json
```

Changes apply **without restarting the shell**: `LockConfig.qml` uses `Quickshell.Io.FileView`. If the JSON is invalid, the defaults are used and a warning goes to the journal. Changes to the plugin's QML require `omarchy restart shell` (the plugin is `keepLoaded`).

Full example:

```json
{
  "background": {
    "source": "theme",
    "imagePath": "",
    "videoKind": "intro",
    "videoIndex": 0,
    "videoPath": "",
    "blur": 0,
    "dim": 0.35,
    "scrim": true,
    "animation": "glint"
  },
  "password": {
    "style": "outline",
    "width": 381,
    "height": 67,
    "radius": -1,
    "borderWidth": 3,
    "padding": 18,
    "background": "",
    "borderColor": "",
    "textColor": "",
    "placeholderColor": "",
    "fontScale": 1.0
  },
  "animations": { "enabled": true, "glint": true, "fade": 220 },
  "clock": { "seconds": false },
  "display": { "blankAfterSeconds": 180 },
  "currency": { "from": "USD", "to": "BRL" },
  "vendor": {
    "enabled": false,
    "id": "dynamic-wallpaper",
    "style": "firewatch",
    "hourMode": "auto",
    "manualHour": 12
  },
  "user": {
    "enabled": false,
    "showAvatar": true,
    "showName": true,
    "nameMode": "auto",
    "customName": "",
    "avatarPath": "",
    "layout": "above",
    "avatarShape": "circle",
    "avatarSize": 88,
    "borderWidth": 2,
    "borderColor": "",
    "background": "",
    "textColor": "",
    "fontScale": 1.0,
    "spacing": 16
  }
}
```

If `widgets` is absent, a default set (clock, date, weather) is used. To customize it, add a `widgets` array (example below).

## Bar widget (`veil`)

Besides editing the JSON by hand, the plugin ships a bar widget with the same look as Omarchy's panels (lock glyph, `PanelHero`, chips, switches and sliders). It lives alongside the lock in `~/.config/omarchy/plugins/veil/` and always writes to the same `~/.config/omarchy/lock.json` — no parallel file, no shell restart. `manifest.json` declares both `service` and `bar-widget`, so enabling the plugin gives you both.

- **Left click:** opens the panel; **right click:** previews the lock.
- The tabs sit at the top of the panel, just below the header, and the window was reduced to `560×700`. The header shows **Current theme · NAME** before the controls.

- **Type** (`type`): choose the background — **theme image** (optionally pick a specific image from the active theme's `backgrounds/`, or **Current theme image**) or **video** (`intro` / `loop` / `file`, intro index and absolute path). No pre-configured layout models.
- **Widgets** (`widgets`): choose which of the sixteen widgets appear and where each one sits. The **Reset to default widgets** button clears the customization and restores the default set.
- **Appearance:** animations, glint, scrim, seconds on the clock, transition (ms) and dim.
- **Password** (`password`): style and customize the password input box.
- **User** (`user`): toggle user avatar and name on the lock screen and customize layout, avatar shape/size, name source, colors, and spacing.
- **Display:** buttons for `30 s`, `1 min`, `3 min` and `5 min` to blank the screen after locking; check **Custom time** to type any value in seconds (`0` = never).
- **Vendors** (`vendors`): enable external vendor projects from `vendors/` (such as `dynamic-wallpaper` with 25 time-of-day packs and auto/manual hour selection) and apply multi-vendor lockscreen customizations.
- Action controls (preview, hide preview, reload JSON and bar/tray) live in the panel header; there is no **Actions** tab anymore.

Switching tabs scrolls back to the top, so each group appears in full without a long scroll.

The **Hide/Show** button in the header moves the widget between the bar and the system tray drawer (`tray`). The same can be done from the command line:

```bash
omarchy bar move veil tray   # hide from the bar, keep it in the tray drawer
omarchy bar move veil right  # show it on the bar again
```

The panel also responds over IPC, which is handy in scripts:

```bash
omarchy-shell veil status
omarchy-shell veil location
omarchy-shell veil tab
omarchy-shell veil setTab type       # type | widgets | appearance | display | password | user | vendors
omarchy-shell veil setBool animations.enabled false
omarchy-shell veil setInt display.blankAfterSeconds 300
omarchy-shell veil setValue animations.fade '240'
omarchy-shell veil preview
```

All writes go through `scripts/python/lockctl.py`, which validates key and type before touching the file; invalid values never reach it. The `i18n/en.json` and `i18n/pt-BR.json` catalogs follow the shell's language.

## Zones (`zone`)

`top-left`, `top-center`, `top-right`, `left`, `right`, `bottom-left`, `bottom-center`, `bottom-right` and `belly`.

`order` controls the order within a zone. `size: "hero"` makes the clock really large.

## Widgets (`type`)

| `type` | Data | Default | Note |
|---|---|---|---|
| `clock` | local time | yes | `clock.seconds` enables seconds |
| `date` | short date (pt-BR) | yes | — |
| `weather` | `omarchy-weather-status` | yes | wttr.in, 10 min, keeps the last value on failure |
| `cpu` | `omarchy-system-stats --bar-widget` | default | `/proc/stat` delta, 2 s |
| `memory` | same command | default | 2 s |
| `disk` | `df -P /` | default | 2 s |
| `battery` | UPower | when present | hides itself on desktops without a battery |
| `currency` | Frankfurter API | default | 1 h, `currency.from/to`, keeps the last value |
| `notifications` | `omarchy-shell -q notifications count` | off | **count only**; never titles or content |
| `uptime` | `/proc/uptime` | off | `up 1h 13m` |
| `ip` | `ip route get 1.1.1.1` | off | shows the local IP — use at your own discretion |
| `hostname` | `hostname -s` | off | short machine name |
| `load` | `/proc/loadavg` | off | 1-minute load average |
| `diskFree` | `df -PB1 /` | off | free space on the root partition |
| `memoryUsed` | `/proc/meminfo` | off | used/total in GiB |
| `network` | `/proc/net/dev` | off | download and upload rates per second |

Nothing about notifications is shown by default. Even when enabled, the widget shows only the card count; 2FA/message bodies are never read. The five new widgets are optional too: they are not in the default set and only appear if you turn them on in the Widgets tab.

### Customizing with the Widgets tab

The **Widgets** tab lets you build your own layout without editing JSON by hand. Each of the sixteen types above takes **a single compact row**, with a switch (visible or not), a position selector, font size and color. `fontPx: 0` keeps the automatic size; the **Automatic** color uses the default white. Changes are written to `~/.config/omarchy/lock.json` as an explicit array:

```json
"widgets": [
  { "id": "clock", "type": "clock", "zone": "top-right", "style": "text", "order": 0, "enabled": true, "fontPx": 90, "color": "#ea1821" },
  { "id": "date", "type": "date", "zone": "top-right", "style": "text", "order": 1, "enabled": false },
  { "id": "host", "type": "hostname", "zone": "top-left", "style": "text", "order": 0, "enabled": true, "fontPx": 20 }
]
```

When `widgets` exists, it defines the layout; when absent, the default set (clock, date, weather) is used. The **Reset to default widgets** button removes the key and restores the default set. `scripts/python/lockctl.py` validates types, zones, styles, order, colors and font size before writing, and accepts `null` for that reset.

## Styles (`style`)

- `text` — no frame, plain text (default)
- `card` — card with a translucent background
- `gauge` — percentage ring (CPU, memory, disk, battery)
- `pie` — percentage pie
- `bar` — horizontal percentage bar
- `sparkline` — recent CPU history

A widget can also have `"color": "#RRGGBB"` to use its own color for text and graphics. Without the field everything uses the default widget color.

Example of an explicit `widgets` array:

```json
"widgets": [
  { "id": "clock", "type": "clock", "zone": "top-left", "style": "text", "order": 0, "size": "hero" },
  { "id": "date", "type": "date", "zone": "top-left", "style": "text", "order": 1 },
  { "id": "memory", "type": "memory", "zone": "top-right", "style": "pie", "order": 0 },
  { "id": "uptime", "type": "uptime", "zone": "bottom-left", "style": "text", "order": 0 },
  { "id": "tray", "type": "notifications", "zone": "bottom-right", "style": "card", "order": 0 }
]
```

The `id` only has to be unique; `type`, `zone`, `style` and `order` are what matter.

## Background

### Theme image (default)

```json
"background": { "source": "theme", "imagePath": "", "blur": 0, "dim": 0.35, "scrim": true }
```

The image is the active theme's current background, in focus. `imagePath` can point to a specific image file on the lock screen (absolute path); empty uses the active theme background. `blur` between `0` and `1` brings back a soft blur; `dim` controls the darkening at the bottom, where the widgets live.

### Theme intro/loop video

```json
"background": {
  "source": "video",
  "videoKind": "intro",
  "videoIndex": 0,
  "videoPath": "",
  "animation": "none"
}
```

- `videoKind: "intro"` picks `backgrounds/intros/` from the active theme.
- `videoKind: "loop"` picks `backgrounds/loops/` (if the theme has any).
- `videoKind: "file"` uses `videoPath` with an absolute path — **no `~`**, QML does not expand tildes.
- `videoIndex` picks which file, in alphabetical order (starts at `0`).

The video plays **inside the lock surface**, muted and looping, via `QtMultimedia`. Transparency to see the desktop underneath is not reliable: the session-lock spec requires opacity, so the plugin plays the video itself. If the video fails, the theme's static image stays in place.

When `omarchy toggle animations` is off (`Style.reduceMotion`), the video stops and the static poster comes back — the same policy as OWE for loops.

## Password input (`password`)

Customize the lock-screen password box. Selectable **style**:

- `outline` (default) — bordered box
- `filled` — solid filled box
- `underline` — no box, bottom border
- `minimal` — no border, no fill
- `pill` — fully rounded
- `glass` — translucent fill

Customization (also in the panel's **Password** tab; written by `scripts/python/lockctl.py`):

```json
"password": {
  "style": "pill",
  "width": 420,
  "height": 80,
  "radius": -1,
  "borderWidth": 2,
  "padding": 24,
  "background": "#112233",
  "borderColor": "#aabbcc",
  "textColor": "#ffffff",
  "placeholderColor": "#888888",
  "fontScale": 1.2
}
```

- `width` 200–1200 (default 381); `height` 32–200 (default 67).
- `radius` -1 = follow theme `Style.cornerRadius`; `pill` uses `height/2`; 0–200.
- `borderWidth` -1 = style default; 0–12.
- `padding` 0–60 (default 18).
- `background` / `borderColor` / `textColor` / `placeholderColor`: `""` = theme; `#RGB`, `#RRGGBB`, `#AARRGGBB`.
- `fontScale` 0.5–2.0 (default 1.0).
- Error state still uses `lock.border-error` unless `borderColor` is set; fingerprint theming and PAM/`WlSessionLock` are untouched.

## User profile (`user`)

Display the user's photo/avatar and name above the password box, configured from the **User** tab (`omarchy-shell veil setTab user`) or `~/.config/omarchy/lock.json`:

```json
"user": {
  "enabled": true,
  "showAvatar": true,
  "showName": true,
  "nameMode": "auto",
  "customName": "",
  "avatarPath": "",
  "layout": "card",
  "avatarShape": "circle",
  "avatarSize": 88,
  "borderWidth": 2,
  "borderColor": "",
  "background": "",
  "textColor": "",
  "fontScale": 1.0,
  "spacing": 16
}
```

- `nameMode`: `"auto"` (OS GECOS full name, falling back to `$USER`), `"username"` (`$USER`), or `"custom"` (`customName`).
- `avatarPath`: `""` automatically probes `~/.face`, `~/.face.icon`, and `/var/lib/AccountsService/icons/$USER`, falling back to a monogram badge when no image exists; or specify an absolute image path.
- `layout`: `"above"` (stacked above the input), `"card"` (framed vertical card), or `"compact"` (horizontal pill).
- `avatarShape`: `"circle"`, `"rounded"`, or `"square"`.
- `avatarSize` `40`–`180`, `borderWidth` `0`–`8`, `fontScale` `0.6`–`2.0`, `spacing` `4`–`64`.
- `background` / `borderColor` / `textColor`: `""` = theme; `#RGB`, `#RRGGBB`, `#AARRGGBB`.


## Vendors (`vendor`)

Veil supports external lockscreen customization projects placed under `vendors/` and configured from the **Vendors** tab (`omarchy-shell veil setTab vendors`) or `~/.config/omarchy/lock.json`:

```json
"vendor": {
  "enabled": true,
  "id": "dynamic-wallpaper",
  "style": "firewatch",
  "hourMode": "auto",
  "manualHour": 12
}
```

### Bundled vendor: `dynamic-wallpaper`

- **Source:** [adi1090x/dynamic-wallpaper](https://github.com/adi1090x/dynamic-wallpaper) by Aditya Shakya (`@adi1090x`)
- **Documentation:** [`vendors/dynamic-wallpaper/README.md`](vendors/dynamic-wallpaper/README.md)
- **License:** GPL-3.0 ([`vendors/dynamic-wallpaper/LICENSE`](vendors/dynamic-wallpaper/LICENSE))
- **Location:** `vendors/dynamic-wallpaper/` (internal symlinks in `images/` were converted to hardlinks so `omarchy plugin validate` passes without symlinks)

`dynamic-wallpaper` ships **25 time-of-day wallpaper sets** (`aurora`, `beach`, `bitday`, `chihuahuan`, `cliffs`, `colony`, `desert`, `earth`, `exodus`, `factory`, `firewatch`, `forest`, `gradient`, `home`, `island`, `lake`, `lakeside`, `market`, `mojave`, `moon`, `mountains`, `room`, `sahara`, `street`, and `tokyo`), each with 24 hourly images (`0`–`23`).

- `hourMode: "auto"` (default) picks the image matching the current local hour and updates automatically while locked or previewing.
- `hourMode: "manual"` pins `manualHour` (`0`–`23`) so you can test or lock in a specific time of day.

### Adding custom vendors (`vendor.json`)

Any subdirectory `vendors/<vendor-id>/` containing a `vendor.json` (`schemaVersion: 1`) is automatically discovered by `scripts/python/vendors.py` and listed in the **Vendors** tab. A vendor style can supply `background` (`static` file or `hourly` directory) as well as optional `widgets`, `password`, and `appearance` presets applied via `scripts/python/lockctl.py apply-vendor <vendor-id> <style-id>`.

## Animation

- `animations.enabled: false` turns off glint and fade.
- `animations.glint: false` turns off just the light band.
- `animations.fade` is the widgets' fade duration in ms (default `220`).
- `background.animation: "glint"` enables the band; `"none"` disables it.

All go through `Style.duration()`, so they respect `omarchy toggle animations`.

## Screen-off timeout

By default, the lock blanks the **display and keyboard backlight** after **180 s (3 min)** without any input. This is configurable:

```json
"display": {
  "blankAfterSeconds": 180
}
```

- Value in **seconds**; any integer >= 0.
- `0` disables blanking: the screen stays on while the lock is active (useful for watching an intro/loop video).
- Invalid or negative values fall back to `180`.
- The change applies immediately, even while the session is locked (`lock.json` is watched).
- This does **not suspend the system**, it only blanks the screen. Any input calls `omarchy-system-wake`, turns the display back on and rearms the timer.
- After a `resume`, the timer is shorter (at most 15 s) and never longer than the chosen time — same behavior as the original plugin, adjusted to your value.

The original `omarchy.lock` hardcoded this delay to **5 s** and offered no setting. Here it is a `lock.json` option.

> This timer only runs **after the lock appears**. The time to reach the lock (screensaver / locking the session) belongs to Omarchy's system config in `~/.config/omarchy/shell.json`:
>
> ```json
> "idle": { "screensaver": 150, "lock": 300 }
> ```
>
> 150 s to the screensaver and 300 s to lock, before the plugin's timer starts.

## Test / preview

```bash
omarchy shell lock preview          # preview without locking the session
omarchy shell lock hidePreview
omarchy shell lock status           # shows configPath
omarchy restart shell               # only after editing the plugin's QML
```

## Remove

```bash
omarchy plugin remove veil --yes
```

This disables the plugin, removes the checkout and restores the stock `omarchy.lock` because of `omarchy.clonedFrom`. Your `~/.config/omarchy/lock.json` is left in place; delete it yourself if you want to return to the original defaults.

## Origin & license

Veil's own code is MIT licensed — see [`LICENSE`](LICENSE). It is derived from Omarchy's `omarchy.lock` (MIT, © David Heinemeier Hansson); the upstream notice is preserved in `LICENSE`.

Some bundled images have additional provenance, documented in [`CREDITS.md`](CREDITS.md).
