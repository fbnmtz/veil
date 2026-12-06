// Mirrors the defaults accepted by scripts/python/lockctl.py. The panel
// watches lock.json with Quickshell.Io.FileView, so nothing here ever writes
// the file: writes go through lockctl.py, which validates every key first.

.import "Presets.js" as Presets

function merge(base, override) {
  return Presets.merge(base, override)
}

function defaults() {
  var cfg = Presets.defaultConfig()
  delete cfg.widgets
  return cfg
}
