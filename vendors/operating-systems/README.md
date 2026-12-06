# Operating Systems (`vendors/operating-systems`)

Pixel-faithful OS login/lock screen replicas for **Veil**, modeled directly after real reference screenshots archived in `references/`.

## Directory Structure

- `images/` — Authentic `1920×1080` OS wallpapers
- `references/` — Original reference login/lock screen captures (`win11.webp`, `win11-widgets.jpg`, `win10.png`, `win7.png`, `win98.png`, `win98-netlogon.png`, `macos.jpg`, `gnome.png`, `gnome-49.png`, `kde.png`, `cinnamon.png`, `unity.png`, `xfce.png`, `deepin.jpg`)
- `vendor.json` — Declarative configuration (`schemaVersion: 1`) matching typography, weights, dimensions, alignment, scrim/blur, user badge, password box, and widget placement

## Included OS Styles

- `win11` — Windows 11 (Bloom backdrop, centered bold 96 px clock + medium date, bottom-center frosted weather card, Fluent bottom-accent input)
- `win10` — Windows 10 (Heavily blurred Hero backdrop, bottom-left light 104 px clock + date, 136 px avatar with light username, sharp 0 px box)
- `win7` — Windows 7 (Sharp Aero Harmony backdrop, clean screen, 92 px rounded glass avatar, small regular name, glossy white box)
- `win98` — Windows 98 (Windows 98 backdrop, `#000080` Navy dialog header, `#c0c0c0` classic gray dialog, 0 px white input box, taskbar clock)
- `macos` — macOS (Sharp Sequoia Sunrise backdrop, top-center date over translucent 110 px bold clock, bottom-center 56 px avatar + compact frosted pill)
- `gnome` — Linux · GNOME (GDM matte charcoal backdrop, compact bold top clock, unboxed 96 px avatar, dark `#3d3f44` box with `#3584e4` focus ring)
- `kde` — Linux · KDE Plasma (Blurred Breeze backdrop, 68 px clock + full date above unboxed 112 px circular avatar, clean white input, bottom-right battery)
- `cinnamon` — Linux · Cinnamon (Mint Slick Greeter with top-left hostname, top-right clock, compact dark frosted card, white-outlined dark input)
- `unity` — Linux · Unity (Ubuntu Aubergine backdrop, top-left hostname, top-right 12h clock, warm `#2c001e` box, white-outlined translucent input)
- `xfce` — Linux · XFCE (LightDM GTK Greeter: sharp Xfce Blue backdrop, top hostname & clock, light `#f6f6f7` Adwaita dialog, white input with `#4a90d9` border)
- `deepin` — Linux · Deepin (Blurred Flow Dark waves, 88 px rounded-square avatar, regular white username, `#889197` rounded pill input, top-left light clock)
- `omarchy` — Omarchy (Exact replica of native `/usr/share/omarchy/shell/plugins/lock/LockView.qml`: strong blur, 381×67 3 px outline input, no clutter)
