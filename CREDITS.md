# Credits

[Português](CREDITS.pt-BR.md)

No upstream authentication QML was copied. The lock still uses Omarchy's PAM / fingerprint / `WlSessionLock`. No pre-configured layout "models" or qylock artwork are bundled or used.

Veil's own code is MIT licensed — see [`LICENSE`](LICENSE). Any images you add (theme backgrounds, `background.imagePath`, video files) are yours; check redistribution rights. No bundled qylock artwork.

## Vendored projects

- **Dynamic Wallpaper** (`vendors/dynamic-wallpaper/`) by Aditya Shakya ([adi1090x/dynamic-wallpaper](https://github.com/adi1090x/dynamic-wallpaper)), licensed under **GPL-3.0** (see [`vendors/dynamic-wallpaper/LICENSE`](vendors/dynamic-wallpaper/LICENSE)). Internal hourly symlinks in `images/` were replaced with hardlinks to comply with Omarchy plugin validation (`no symlinks`), and standalone upstream shell installers (`install.sh`, `uninstall.sh`, `dwall.sh`, `test.sh`) were removed.
- **Operating Systems** (`vendors/operating-systems/`): `vendor.json` preset definitions are MIT-licensed; included OS wallpapers in `images/` belong to their respective OS projects/trademark owners (review redistribution terms before third-party mirroring).
