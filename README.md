# Veil — a personalized lock screen

[Português](README.pt-BR.md)

![Veil lock screen and settings panel](preview.png)

Veil is a clone of the `omarchy.lock` plugin with layout models, configurable widgets and a video background. The bar settings panel is part of the same plugin: enabling `veil` gives you both. Nothing here touches `/usr/share/omarchy`; authentication (PAM / fingerprint / `WlSessionLock`) stays exactly as upstream.

The `qy-*` models are adaptations of layouts from the [qylock](https://github.com/Darkkal44/qylock) project, by [Darkkal44](https://github.com/Darkkal44). No upstream QML or authentication code was copied; the original backgrounds are bundled as an option, with credits and license in [`CREDITS.md`](CREDITS.md).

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

- `LockView.qml` — the lock UI (inherited from the original, with the new widgets)
- `LockConfig.qml` — reads and watches `~/.config/omarchy/lock.json`
- `Presets.js`, `QylockGeometry.js` — layout presets, qylock palettes/anchors and default merging
- `Stats.qml`, `StatsModel.js`, `stats.sh` — single source for widget data
- `ValueWidget.qml`, `WidgetHost.qml`, `Zone.qml` — widget rendering
- `QylockAssets.js` — optional original background selection per `qy-*` model
- `graphics/` — `Gauge`, `Bar`, `Pie`, `Sparkline`
- `VideoLayer.qml`, `video-path.sh` — crisp theme image or intro/loop video
- `Service.qml` — untouched original; only injects `config` and `stats` into both `LockView`s
- `Panel.qml`, `Config.js`, `lockctl.py`, `i18n/` — bar widget that configures `lock.json`
- `CREDITS.md`, `LICENSE.qylock`, `backgrounds/qylock/` — credits, license and optional original qylock backgrounds

## User configuration

Edit:

```bash
nano ~/.config/omarchy/lock.json
```

Changes apply **without restarting the shell**: `LockConfig.qml` uses `Quickshell.Io.FileView`. If the JSON is invalid, the defaults are used and a warning goes to the journal. Changes to the plugin's QML require `omarchy restart shell` (the plugin is `keepLoaded`).

Full example:

```json
{
  "model": "dashboard",
  "background": {
    "source": "theme",
    "videoKind": "intro",
    "videoIndex": 0,
    "videoPath": "",
    "blur": 0,
    "dim": 0.35,
    "scrim": true,
    "animation": "glint",
    "qylockArt": false
  },
  "animations": {
    "enabled": true,
    "glint": true,
    "fade": 220
  },
  "clock": { "seconds": false },
  "display": { "blankAfterSeconds": 180 },
  "currency": { "from": "USD", "to": "BRL" }
}
```

If `widgets` is absent, it comes from `model`. To customize it, add a `widgets` array (example below).

## Bar widget (`veil`)

Besides editing the JSON by hand, the plugin ships a bar widget with the same look as Omarchy's panels (lock glyph, `PanelHero`, chips, switches and sliders). It lives alongside the lock in `~/.config/omarchy/plugins/veil/` and always writes to the same `~/.config/omarchy/lock.json` — no parallel file, no shell restart. `manifest.json` declares both `service` and `bar-widget`, so enabling the plugin gives you both.

- **Left click:** opens the panel; **right click:** previews the lock.
- The tabs sit at the top of the panel, just below the header, and the window was reduced to `560×700`. The header shows **Current theme · NAME** before the controls.

- **Type** (`type`): five built-in models (`minimal`, `classic`, `dashboard`, `cinema`, `status`), with a description of the active one; background controls sit right below (theme/video source, `intro` / `loop` / `file`, intro index and absolute path).
- **Widgets** (`widgets`): choose which of the sixteen widgets appear and where each one sits. The **Reset to model layout** button clears the customization and restores the active model's design.
- **Appearance:** animations, clock glow, scrim, seconds on the clock, transition (ms) and dim.
- **Display:** buttons for `30 s`, `1 min`, `3 min` and `5 min` to blank the screen after locking; check **Custom time** to type any value in seconds (`0` = never).
- **qylock:** last, eight adapted models from the qylock project and the **Original qylock background** switch.
- Action controls (preview, hide preview, reload JSON and bar/tray) live in the panel header; there is no **Actions** tab anymore.

Switching tabs scrolls back to the top, so each group appears in full without a long scroll.

### Panel screenshots

The five tabs, captured at the reduced window size (`560×700`):

| Tab | Screenshot |
|---|---|
| **Type** | ![Panel, Type tab](screenshots/panel-type.png) |
| **Widgets** | ![Panel, Widgets tab](screenshots/panel-widgets.png) |
| **Appearance** | ![Panel, Appearance tab](screenshots/panel-appearance.png) |
| **Display** | ![Panel, Display tab](screenshots/panel-display.png) |
| **qylock** | ![Panel, qylock tab](screenshots/panel-qylock.png) |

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
omarchy-shell veil setTab type       # type (or model) | widgets | appearance | display | qylock
omarchy-shell veil setString model cinema
omarchy-shell veil setBool animations.enabled false
omarchy-shell veil setInt display.blankAfterSeconds 300
omarchy-shell veil setValue animations.fade '240'
omarchy-shell veil preview
```

All writes go through `lockctl.py`, which validates key and type before touching the file; invalid values never reach it. The `i18n/en.json` and `i18n/pt-BR.json` catalogs follow the shell's language.

## Models (`model`)

| Model | Design |
|---|---|
| `minimal` | time/date/weather centered at the bottom (the plugin's default before the clone) |
| `classic` | clock and date at the top, weather at the bottom |
| `dashboard` | clock and date top-left, CPU/memory/disk top-right, weather bottom-left, currency bottom-right |
| `cinema` | large clock bottom-left, weather below it, CPU/memory/battery bottom-right |
| `status` | status bar: clock, weather, CPU, memory, notifications and uptime |

### qylock models

| Model | Upstream source | Adapted design |
|---|---|---|
| `qy-material-you` | `material-you` | violet centered clock, metrics top-right |
| `qy-girl-pillow` | `girl-pillow` | lavender centered clock, weather at the base |
| `qy-women-umbrella` | `women-umbrella` | top-left clock, pink |
| `qy-man-bicycle` | `man-bicycle` | top-left clock, gold |
| `qy-field` | `field` | top-left clock, amber and steel |
| `qy-nothing` | `nothing` | black/white/red, clock top-right |
| `qy-nier-automata` | `nier-automata` | monochrome, centered clock and pie charts |
| `qy-windows7` | `windows_7` | Aero blue, centered clock and metrics at the base |

Each `qy-*` model also reproduces the upstream theme's **original anchors**: margins, corners, zone widths and font sizes are converted from the 768p base to the screen height (`QylockGeometry.js`). The `girl-pillow` clock therefore sits top-center, `women-umbrella`'s in the top-left corner, `windows7`'s in the bottom bar, and so on. The password field, PAM/fingerprint and `WlSessionLock` remain Omarchy's — no upstream authentication QML was copied.

By default, every `qy-*` model already uses its **matching original background**, stored in `backgrounds/qylock/` — the **Original qylock background** switch in the **qylock** tab is on. Turning it off falls back to the active Omarchy theme background without touching authentication. Switching to a regular model turns the switch off automatically. Credits and license in [`CREDITS.md`](CREDITS.md).

#### qylock theme screenshots

Captured with each theme's **original background** (the default for `qy-*` models), to compare the result of each adaptation. Files live in `screenshots/`; click a name to open it at full resolution.

| Model | File | Screenshot |
|---|---|---|
| `qy-material-you` | [`qy-material-you.png`](screenshots/qy-material-you.png) | ![qy-material-you theme screenshot](screenshots/qy-material-you.png) |
| `qy-girl-pillow` | [`qy-girl-pillow.png`](screenshots/qy-girl-pillow.png) | ![qy-girl-pillow theme screenshot](screenshots/qy-girl-pillow.png) |
| `qy-women-umbrella` | [`qy-women-umbrella.png`](screenshots/qy-women-umbrella.png) | ![qy-women-umbrella theme screenshot](screenshots/qy-women-umbrella.png) |
| `qy-man-bicycle` | [`qy-man-bicycle.png`](screenshots/qy-man-bicycle.png) | ![qy-man-bicycle theme screenshot](screenshots/qy-man-bicycle.png) |
| `qy-field` | [`qy-field.png`](screenshots/qy-field.png) | ![qy-field theme screenshot](screenshots/qy-field.png) |
| `qy-nothing` | [`qy-nothing.png`](screenshots/qy-nothing.png) | ![qy-nothing theme screenshot](screenshots/qy-nothing.png) |
| `qy-nier-automata` | [`qy-nier-automata.png`](screenshots/qy-nier-automata.png) | ![qy-nier-automata theme screenshot](screenshots/qy-nier-automata.png) |
| `qy-windows7` | [`qy-windows7.png`](screenshots/qy-windows7.png) | ![qy-windows7 theme screenshot](screenshots/qy-windows7.png) |

### Model screenshots

All captured with the **same background** (the active theme wallpaper), to compare layout only. Files live in `screenshots/`; click a filename to open it at full resolution.

| Model | File | Design | Screenshot |
|---|---|---|---|
| `minimal` | [`minimal.png`](screenshots/minimal.png) | time, date and weather centered at the bottom | ![minimal model screenshot](screenshots/minimal.png) |
| `classic` | [`classic.png`](screenshots/classic.png) | clock at the top, weather at the bottom | ![classic model screenshot](screenshots/classic.png) |
| `dashboard` | [`dashboard.png`](screenshots/dashboard.png) | clock/date top-left, CPU/memory/disk top-right, weather and currency at the bottom (active model) | ![dashboard model screenshot](screenshots/dashboard.png) |
| `cinema` | [`cinema.png`](screenshots/cinema.png) | large clock bottom-left, weather below it, CPU/memory/battery bottom-right | ![cinema model screenshot](screenshots/cinema.png) |
| `status` | [`status.png`](screenshots/status.png) | status bar: clock and weather at the top, CPU, tray and memory at the bottom | ![status model screenshot](screenshots/status.png) |

To switch between them, change `"model"` in `~/.config/omarchy/lock.json`:

```bash
python3 -c "
import json,pathlib
p=pathlib.Path.home()/'.config/omarchy/lock.json'
d=json.loads(p.read_text()); d['model']='cinema'
p.write_text(json.dumps(d, indent=2)+'\n')
"
omarchy shell lock preview    # check it; then: omarchy shell lock hidePreview
```

## Zones (`zone`)

`top-left`, `top-center`, `top-right`, `left`, `right`, `bottom-left`, `bottom-center`, `bottom-right` and `belly` (used by the qylock themes).

`order` controls the order within a zone. `size: "hero"` makes the clock really large.

## Widgets (`type`)

| `type` | Data | Default | Note |
|---|---|---|---|
| `clock` | local time | yes | `clock.seconds` enables seconds |
| `date` | short date (pt-BR) | yes | — |
| `weather` | `omarchy-weather-status` | yes | wttr.in, 10 min, keeps the last value on failure |
| `cpu` | `omarchy-system-stats --bar-widget` | per model | `/proc/stat` delta, 2 s |
| `memory` | same command | per model | 2 s |
| `disk` | `df -P /` | per model | 2 s |
| `battery` | UPower | when present | hides itself on desktops without a battery |
| `currency` | Frankfurter API | per model | 1 h, `currency.from/to`, keeps the last value |
| `notifications` | `omarchy-shell -q notifications count` | off | **count only**; never titles or content |
| `uptime` | `/proc/uptime` | off | `up 1h 13m` |
| `ip` | `ip route get 1.1.1.1` | off | shows the local IP — use at your own discretion |
| `hostname` | `hostname -s` | off | short machine name |
| `load` | `/proc/loadavg` | off | 1-minute load average |
| `diskFree` | `df -PB1 /` | off | free space on the root partition |
| `memoryUsed` | `/proc/meminfo` | off | used/total in GiB |
| `network` | `/proc/net/dev` | off | download and upload rates per second |

Nothing about notifications is shown by default. Even when enabled, the widget shows only the card count; 2FA/message bodies are never read. The five new widgets are optional too: they are not in any preset and only appear if you turn them on in the Widgets tab.

### Customizing with the Widgets tab

The **Widgets** tab lets you build your own layout without editing JSON by hand. Each of the sixteen types above takes **a single compact row**, with a switch (visible or not), a position selector, font size and color. `fontPx: 0` keeps the model's automatic size; the **Automatic** color uses the default white. Changes are written to `~/.config/omarchy/lock.json` as an explicit array:

```json
"widgets": [
  { "id": "clock", "type": "clock", "zone": "top-right", "style": "text", "order": 0, "enabled": true, "fontPx": 90, "color": "#ea1821" },
  { "id": "date", "type": "date", "zone": "top-right", "style": "text", "order": 1, "enabled": false },
  { "id": "host", "type": "hostname", "zone": "top-left", "style": "text", "order": 0, "enabled": true, "fontPx": 20 }
]
```

When `widgets` exists, it overrides the `model` preset; when absent, the layout comes from the active model. The **Reset to model layout** button removes the key and restores the original design. `lockctl.py` validates types, zones, styles, order, colors and font size before writing, and accepts `null` for that reset.

## Styles (`style`)

- `text` — no frame, plain text (default)
- `card` — card with a translucent background
- `gauge` — percentage ring (CPU, memory, disk, battery)
- `pie` — percentage pie
- `bar` — horizontal percentage bar
- `sparkline` — recent CPU history

A widget can also have `"color": "#RRGGBB"` to use its own color for text and graphics. That's what the qylock-inspired models use; without the field everything stays white.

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
"background": { "source": "theme", "blur": 0, "dim": 0.35, "scrim": true }
```

The image is the active theme's, in focus — without the original plugin's blur. `blur` between `0` and `1` brings back a soft blur; `dim` controls the darkening at the bottom, where the widgets live.

### Original background of a qylock model (optional)

```json
"background": { "qylockArt": true }
```

Only takes effect with an active `qy-*` model. When on, it uses the matching file in `backgrounds/qylock/`; when off, the active theme background (image or video) applies again. The theme video is paused while the qylock background is active. The scrim and `dim` still apply to keep widgets readable.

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
omarchy shell lock status           # shows configPath and configModel
omarchy restart shell               # only after editing the plugin's QML
```

## Remove

```bash
omarchy plugin remove veil --yes
```

This disables the plugin, removes the checkout and restores the stock `omarchy.lock` because of `omarchy.clonedFrom`. Your `~/.config/omarchy/lock.json` is left in place; delete it yourself if you want to return to the original defaults.

## Origin & license

Veil's own code is MIT licensed — see [`LICENSE`](LICENSE). It is derived from Omarchy's `omarchy.lock` (MIT, © David Heinemeier Hansson); the upstream notice is preserved in `LICENSE`.

The `qy-*` layouts and the optional backgrounds in `backgrounds/qylock/` come from [qylock](https://github.com/Darkkal44/qylock) and are licensed under GNU GPL v3 (full text in [`LICENSE.qylock`](LICENSE.qylock)). Some bundled images have additional provenance, documented in [`CREDITS.md`](CREDITS.md). Those assets are not relicensed as MIT.
