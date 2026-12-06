# Veil (lock screen)

![Veil (lock screen) — lock screen and settings panel](preview.png)

Veil is a customizable lock screen and bar settings panel built from Omarchy's `omarchy.lock` plugin. Pick theme, video, or vendor backgrounds, manage Omarchy system themes, display a styled user badge, arrange up to sixteen widgets across nine zones, and customize the password input box. Authentication (PAM, fingerprint, and `WlSessionLock`) remains identical to upstream.

- **Plugin ID:** `veil` (`2.6.0`)
- **Kinds:** `service` (lock screen) and `bar-widget` (settings panel)
- **Config:** `~/.config/omarchy/lock.json` — the only config file this plugin writes; video posters are cached under `~/.cache/omarchy/lock-poster`

## Requirements

- Omarchy with the Quickshell-based Quattro shell and Hyprland.
- `bash`, `python3`, and standard Omarchy helpers on `PATH` (`omarchy`, `omarchy-shell`, `omarchy-weather-status`, `omarchy-system-stats`, `omarchy-system-wake`, `omarchy-theme-set`, `omarchy-theme-install`, `omarchy-theme-remove`).
- Optional: `curl` and network access for Weather (`wttr.in`), Currency / Crypto (`api.frankfurter.dev`, `api.coinbase.com`, `api.kraken.com`), and the Omarchy Themes catalog (`https://omarchy.org/themes/`); `git` for installing community themes; `QtMultimedia` and `ffmpegthumbnailer` for theme intro/loop videos.
- No root, `sudo`, or `pkexec` required.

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

Validate the plugin folder at any time:

```bash
omarchy plugin validate ~/.config/omarchy/plugins/veil
```

Because `manifest.json` declares `omarchy.clonedFrom: "omarchy.lock"`, lock calls route to Veil while enabled.

## Structure

- [`Service.qml`](Service.qml) — session lock / preview service and vendor background resolver
- [`Panel.qml`](Panel.qml), `qml/panel/` — bar widget shell, 4 settings tabs, built-in FileChooser, and System Theme Manager
- `qml/lock/`, `qml/graphics/` — lock screen UI (`LockView`, `UserBadge`, `VideoLayer`, `Stats`, `Zone`, widgets & charts)
- `js/` — configuration defaults, presets, and state models
- `scripts/python/` — `lockctl.py` (validated config writer), `vendors.py` (vendor discovery/resolver), `themes_catalog.py` (`omarchy.org/themes/` catalog parser)
- `scripts/bash/` — helper scripts for system stats, themes, media paths, user profile, PAM/lock checks, and wake/blank actions
- `vendors/` — external lock screen customization packages (includes [`vendors/dynamic-wallpaper/`](vendors/dynamic-wallpaper/README.md) and [`vendors/operating-systems/`](vendors/operating-systems/README.md))
- `i18n/` — translation catalog (`en.json`, with `pt-BR.json` fallback)
- [`CREDITS.md`](CREDITS.md) — licensing and attribution for bundled assets and vendored projects

## Bar widget (`veil`)

- **Left click:** opens the settings panel (`640×720`); **right click:** previews the lock screen.
- **Header actions:** Preview lock, Reload JSON, Move icon between bar and tray drawer (`omarchy bar move veil tray|right`), and the top-right **Enable switch** (`enabled`: toggle Veil customizations on, or switch off to revert to stock Omarchy `omarchy.lock`).

The panel is organized into **4 tabs**:

- **Backdrop** (`backdrop`): choose **Theme** (select the active system theme or any installed theme, switch/install/remove system themes from `https://omarchy.org/themes/` via **Theme Manager**, pick **Image** or **Video** `intro`/`loop`, or browse custom files with the built-in **FileChooser**) or **Vendor** (external projects under `vendors/`), plus **Blur**, **Dim**, and **Scrim**. Switching from **Vendor** back to **Theme** resets `password` and `user` customizations to their defaults so they can be customized cleanly afterward.
- **Login** (`login`): shared live centerpiece preview (`UserBadge` + password box), **Password** (style, size, radius, border, padding, font scale, color swatches) and **User** (enable, photo/name toggles, layout, avatar shape/size, identity source, photo FileChooser, colors). For full OS-inspired login themes, see **Backdrop → Vendors → Operating Systems**.
- **Widgets** (`widgets`): live widget preview + interactive 3×3 quadrant mini-map; click any quadrant to inspect its widget icons or press **+** to add widgets (including multiple instances of the same widget type, such as different weather cities, currency/crypto pairs, or UTC timezones), then click any widget icon to configure its visual style (`text`, `card`, `gauge`, `pie`, `bar`, `bars`, `sparkline`), display format, label, zone/order, pixel/hero size, and preset/custom hex color.
- **Behavior** (`behavior`): **Motion & Effects** (animations, clock glint, fade duration) and **Screen Blanking** (`30 s`, `1 min`, `3 min`, `5 min`, or custom seconds).

### IPC commands

```bash
omarchy-shell veil status
omarchy-shell veil location
omarchy-shell veil tab
omarchy-shell veil setTab backdrop   # backdrop | login | widgets | behavior (legacy aliases supported)
omarchy-shell veil setBool animations.enabled false
omarchy-shell veil setInt display.blankAfterSeconds 300
omarchy-shell veil setValue animations.fade '240'
omarchy-shell veil preview
```

## Default Omarchy themes

In **Backdrop → Theme**, Veil can use the active system theme or pull wallpapers and videos independently from any installed theme under `/usr/share/omarchy/themes/` or `~/.config/omarchy/themes/`. **Theme Manager** also lets you switch the active desktop theme or install/remove community themes from `https://omarchy.org/themes/`.

![Omarchy default themes — main backgrounds of the 24 packaged themes](screenshots/omarchy-default-themes.jpg)

`anduril-bluechip` (hardware-gated in `omarchy-theme-list`) · `catppuccin` · `catppuccin-latte` · `ethereal` · `everforest` · `flexoki-light` · `gruvbox` · `hackerman` · `jade-horse` · `kanagawa` · `last-horizon` · `lumon` · `lupine` · `matte-black` · `miasma` · `nord` · `retro-82` · `ristretto` · `rose-pine` · `solitude` · `starship` · `tokyo-night` · `vantablack` · `white`

## Vendors (`vendor`)

External customization projects live under `vendors/` and are enabled from **Backdrop → Vendor** (or `"vendor"` in `~/.config/omarchy/lock.json`):

```json
"vendor": {
  "enabled": true,
  "id": "dynamic-wallpaper",
  "style": "firewatch",
  "hourMode": "auto",
  "manualHour": 12,
  "loopInterval": 0.5,
  "loopTransition": "fade"
}
```

### Bundled vendor: `dynamic-wallpaper`

- **Source:** [adi1090x/dynamic-wallpaper](https://github.com/adi1090x/dynamic-wallpaper) (`@adi1090x`)
- **Documentation:** [`vendors/dynamic-wallpaper/README.md`](vendors/dynamic-wallpaper/README.md)
- **License:** GPL-3.0 ([`vendors/dynamic-wallpaper/LICENSE`](vendors/dynamic-wallpaper/LICENSE))

Includes **25 time-of-day packs**, each with 24 hourly images (`0`–`23`). In `hourMode: "auto"`, the background updates automatically to match the local hour while locked or previewing; `hourMode: "manual"` pins `manualHour` (`0`–`23`); `hourMode: "loop"` cycles smoothly through the style's unique images every `loopInterval` seconds (`0.1`–`60.0`, default `0.5` s) with a configurable `loopTransition` (`"fade"`, `"zoom"`, `"slide-left"`, `"slide-up"`, `"none"`, default `"fade"`).

![Dynamic Wallpaper 24-hour cycle (firewatch)](screenshots/vendor-dynamic-wallpaper-cycle.jpg)

#### All 25 `dynamic-wallpaper` templates

![Dynamic Wallpaper — 25 included styles](screenshots/vendor-dynamic-wallpaper.jpg)

`aurora` · `beach` · `bitday` · `chihuahuan` · `cliffs` · `colony` · `desert` · `earth` · `exodus` · `factory` · `firewatch` · `forest` · `gradient` · `home` · `island` · `lake` · `lakeside` · `market` · `mojave` · `moon` · `mountains` · `room` · `sahara` · `street` · `tokyo`

### Bundled vendor: `operating-systems`

- **Documentation:** [`vendors/operating-systems/README.md`](vendors/operating-systems/README.md)

Includes **12 complete OS login & lock screen replicas**, each shipping a `1920×1080` wallpaper, coordinated font family & weights, password box, user badge layout (while preserving your custom photo/name), and widget placement:

`win11` · `win10` · `win7` · `win98` · `macos` · `gnome` · `kde` · `cinnamon` · `unity` · `xfce` · `deepin` · `omarchy`

### Adding custom vendors (`vendor.json`)

Drop a folder `vendors/<vendor-id>/` containing a `vendor.json` (`schemaVersion: 1`) and click **Refresh** in **Backdrop → Vendor**. Each style can supply a `background` (`static` file or `hourly` directory) plus optional `widgets`, `password`, `user`, and `appearance` (including `fontFamily`) presets applied atomically via `scripts/python/lockctl.py apply-vendor <vendor-id> <style-id>`.

## User configuration (`~/.config/omarchy/lock.json`)

Changes to `lock.json` hot-reload without restarting the shell. All writes from the UI go through `scripts/python/lockctl.py` for validation.

```json
{
  "enabled": true,
  "background": {
    "source": "theme",
    "theme": "",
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
  },
  "animations": { "enabled": true, "glint": true, "fade": 220 },
  "clock": { "seconds": false },
  "display": { "blankAfterSeconds": 180, "blankCustom": false },
  "currency": { "from": "USD", "to": "BRL" },
  "vendor": {
    "enabled": false,
    "id": "dynamic-wallpaper",
    "style": "firewatch",
    "hourMode": "auto",
    "manualHour": 12,
    "loopInterval": 0.5,
    "loopTransition": "fade"
  }
}
```

### Widgets & Zones

- **Zones:** `top-left`, `top-center`, `top-right`, `left`, `right`, `bottom-left`, `bottom-center`, `bottom-right`, `belly`.
- **Styles:** `text` (default), `card`, `gauge`, `pie`, `bar`, `bars`, `sparkline` (charts/gauges apply to metric and history widgets and fall back cleanly to `card` on text-only widgets).

| `type` | Data | Default | Note |
|---|---|---|---|
| `clock` | Local time | on | `clock.seconds` enables seconds |
| `date` | Short date (`pt-BR`) | on | — |
| `weather` | `omarchy-weather-status` | on | Cached on failure |
| `cpu` | `omarchy-system-stats --bar-widget` | off | `/proc/stat` delta, 2 s |
| `memory` | `omarchy-system-stats --bar-widget` | off | 2 s |
| `disk` | `df -P /` | off | 2 s |
| `battery` | UPower | off | Hidden when no battery is present |
| `currency` | Frankfurter / Coinbase / Kraken | off | Fiat & crypto via `currency.from` / `currency.to` (e.g. `USD`/`BRL`, `BTC`/`USD`) |
| `notifications` | `omarchy-shell -q notifications count` | off | Count only; never notification bodies |
| `uptime` | `/proc/uptime` | off | — |
| `ip` | `ip route get 1.1.1.1` | off | Local source IP |
| `hostname` | `hostname -s` | off | — |
| `load` | `/proc/loadavg` | off | 1-minute load average |
| `diskFree` | `df -PB1 /` | off | Root partition free space |
| `memoryUsed` | `/proc/meminfo` | off | Used / total GiB |
| `network` | `/proc/net/dev` | off | Down / up rate per second |

When `widgets` is omitted from `lock.json`, the default set (`clock`, `date`, `weather`) is used.

### Background & Video

- `background.theme`: `""` uses the active system theme; set a theme folder slug (e.g. `"tokyo-night"`, `"catppuccin"`) to use another installed theme's wallpapers or videos independently of the desktop theme.
- `background.source`: `"theme"` (still image) or `"video"` (muted looping video inside the lock surface via `QtMultimedia`).
- `background.videoKind`: `"intro"` (`backgrounds/intros/`), `"loop"` (`backgrounds/loops/`), or `"file"` (custom `videoPath`).
- Respects `omarchy toggle animations` (`Style.reduceMotion`), falling back to the static poster when motion is reduced.

### Password input (`password`)

- `style`: `outline` (default), `filled`, `underline`, `minimal`, `pill`, `glass` in **Login → Password** (OS-specific styles applied by the `operating-systems` vendor remain supported in `lock.json`).
- `width` `200`–`1200`, `height` `32`–`200`, `radius` `-1` (theme) or `0`–`200` (`pill` uses `height / 2`), `borderWidth` `-1` (style default) or `0`–`12`, `padding` `0`–`60`, `fontScale` `0.5`–`2.0`.
- Colors (`background`, `borderColor`, `textColor`, `placeholderColor`): `""` follows the theme; accepts `#RGB`, `#RRGGBB`, or `#AARRGGBB`.

### User profile (`user`)

- `nameMode`: `"auto"` (OS GECOS full name, falling back to `$USER`), `"username"`, or `"custom"` (`customName`).
- `avatarPath`: `""` probes `~/.face`, `~/.face.icon`, and `/var/lib/AccountsService/icons/$USER`, falling back to a monogram badge; or pick any image via the FileChooser.
- `layout`: `"above"` (stacked), `"card"`, or `"compact"` (horizontal pill) in **Login → User** (OS-specific layouts applied by the `operating-systems` vendor remain supported in `lock.json`).
- `avatarShape`: `"circle"`, `"rounded"`, or `"square"`.
- `avatarSize` `24`–`180`, `borderWidth` `0`–`8`, `fontScale` `0.6`–`2.0`, `spacing` `4`–`64`.

### Screen-off timeout (`display`)

- `blankAfterSeconds`: idle seconds after locking before blanking display and keyboard backlight (default `180`; `0` keeps the screen on). Applies immediately, even while locked.
- System idle timeouts before locking belong in `~/.config/omarchy/shell.json` (`"idle": { "screensaver": 150, "lock": 300 }`).

## Test / preview

```bash
omarchy shell lock preview          # preview without locking the session
omarchy shell lock hidePreview
omarchy shell lock status           # show lock state and configPath
omarchy restart shell               # reload after editing plugin QML
```

## Remove

```bash
omarchy plugin remove veil --yes
```

Removes Veil and restores stock `omarchy.lock`. Your `~/.config/omarchy/lock.json` is left untouched.

## Origin & license

Veil's own code is MIT licensed — see [`LICENSE`](LICENSE). Derived from Omarchy's `omarchy.lock` (MIT, © David Heinemeier Hansson). Provenance and licenses for bundled assets and vendored projects are documented in [`CREDITS.md`](CREDITS.md).
