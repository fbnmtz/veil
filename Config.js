// Mirrors the defaults accepted by lockctl.py. The panel watches lock.json
// with Quickshell.Io.FileView, so nothing here ever writes the file: writes go
// through lockctl.py, which validates every key before touching the config.

function isObject(value) {
  return value !== null && typeof value === "object" && !Array.isArray(value)
}

function clone(value) {
  if (Array.isArray(value)) return value.slice()
  if (isObject(value)) return merge({}, value)
  return value
}

function merge(base, override) {
  var result = {}
  var key

  for (key in base) {
    if (base.hasOwnProperty(key)) result[key] = clone(base[key])
  }
  for (key in override) {
    if (!override.hasOwnProperty(key)) continue
    if (isObject(result[key]) && isObject(override[key])) result[key] = merge(result[key], override[key])
    else result[key] = clone(override[key])
  }
  return result
}

function defaults() {
  return {
    model: "minimal",
    background: {
      source: "theme",
      videoKind: "intro",
      videoIndex: 0,
      videoPath: "",
      imagePath: "",
      blur: 0,
      dim: 0.35,
      scrim: true,
      animation: "glint",
      qylockArt: false
    },
    animations: {
      enabled: true,
      glint: true,
      fade: 220
    },
    clock: {
      seconds: false
    },
    display: {
      blankAfterSeconds: 180,
      blankCustom: false
    },
    currency: {
      from: "USD",
      to: "BRL"
    }
  }
}
