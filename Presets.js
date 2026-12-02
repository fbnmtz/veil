// Layout presets and deep-merge helpers for the user's lock screen config.
// Kept as a plain JS file so QML can read it without a build step.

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

function widget(id, type, zone, style, order, extra) {
  var item = { id: id, type: type, zone: zone, style: style || "text", order: order || 0, enabled: true }
  if (extra) {
    for (var key in extra) {
      if (extra.hasOwnProperty(key)) item[key] = extra[key]
    }
  }
  return item
}

function preset(name) {
  switch (name) {
    case "classic":
      return [
        widget("clock", "clock", "top-center", "text", 0, { size: "hero" }),
        widget("date", "date", "top-center", "text", 1),
        widget("weather", "weather", "bottom-center", "text", 0)
      ]
    case "dashboard":
      return [
        widget("clock", "clock", "top-left", "text", 0, { size: "hero" }),
        widget("date", "date", "top-left", "text", 1),
        widget("cpu", "cpu", "top-right", "gauge", 0),
        widget("memory", "memory", "top-right", "bar", 1),
        widget("disk", "disk", "top-right", "bar", 2),
        widget("weather", "weather", "bottom-left", "card", 0),
        widget("currency", "currency", "bottom-right", "card", 0)
      ]
    case "cinema":
      return [
        widget("clock", "clock", "bottom-left", "text", 0, { size: "hero" }),
        widget("date", "date", "bottom-left", "text", 1),
        widget("weather", "weather", "bottom-left", "text", 2),
        widget("cpu", "cpu", "bottom-right", "gauge", 0),
        widget("memory", "memory", "bottom-right", "bar", 1),
        widget("battery", "battery", "bottom-right", "bar", 2)
      ]
    case "status":
      return [
        widget("clock", "clock", "top-left", "text", 0),
        widget("weather", "weather", "top-right", "text", 0),
        widget("cpu", "cpu", "bottom-left", "bar", 0),
        widget("memory", "memory", "bottom-left", "bar", 1),
        widget("notifications", "notifications", "bottom-right", "text", 0),
        widget("uptime", "uptime", "bottom-right", "text", 1)
      ]
    // Reimplementations of the qylock themes. Geometry lives in
    // QylockGeometry.js; these entries carry the upstream palette and font
    // sizes. Only the visual composition is adapted — never the auth flow.
    case "qy-material-you":
      return [
        widget("clock", "clock", "top-center", "text", 0, { size: "hero", color: "#0f3c2c", fontPx: 140 }),
        widget("date", "date", "top-center", "text", 1, { color: "#0f3c2c", fontPx: 11 }),
        widget("cpu", "cpu", "top-right", "gauge", 0, { color: "#0f3c2c" }),
        widget("memory", "memory", "top-right", "bar", 1, { color: "#1e4f3e" }),
        widget("weather", "weather", "bottom-center", "card", 0, { color: "#0f3c2c" })
      ]
    case "qy-girl-pillow":
      return [
        widget("clock", "clock", "top-center", "text", 0, { size: "hero", color: "#4a4e69", fontPx: 96 }),
        widget("date", "date", "top-center", "text", 1, { color: "#8a8eaf", fontPx: 22 }),
        widget("weather", "weather", "bottom-center", "card", 0, { color: "#4a4e69" })
      ]
    case "qy-women-umbrella":
      return [
        widget("clock", "clock", "top-left", "text", 0, { size: "hero", color: "#4b4b4b", fontPx: 84 }),
        widget("date", "date", "top-left", "text", 1, { color: "#8b8b8b", fontPx: 18 }),
        widget("weather", "weather", "belly", "card", 0, { color: "#d37785" })
      ]
    case "qy-man-bicycle":
      return [
        widget("clock", "clock", "top-left", "text", 0, { size: "hero", color: "#ffffff", fontPx: 108 }),
        widget("date", "date", "top-left", "text", 1, { color: "#ffffff", fontPx: 20 }),
        widget("weather", "weather", "top-right", "card", 0, { color: "#e9a820" }),
        widget("cpu", "cpu", "bottom-left", "bar", 0, { color: "#ffffff" }),
        widget("memory", "memory", "bottom-left", "bar", 1, { color: "#e9a820" })
      ]
    case "qy-field":
      return [
        widget("clock", "clock", "top-left", "text", 0, { size: "hero", color: "#f0ede8", fontPx: 96 }),
        widget("date", "date", "top-left", "text", 1, { color: "#d8eef8", fontPx: 12 }),
        widget("weather", "weather", "top-right", "card", 0, { color: "#e8a040" }),
        widget("cpu", "cpu", "bottom-right", "gauge", 0, { color: "#e8a040" }),
        widget("memory", "memory", "bottom-right", "bar", 1, { color: "#d8eef8" })
      ]
    case "qy-nothing":
      return [
        widget("clock", "clock", "top-right", "text", 0, { size: "hero", color: "#ffffff", fontPx: 110 }),
        widget("date", "date", "top-right", "text", 1, { color: "#ea1821", fontPx: 11 }),
        widget("cpu", "cpu", "bottom-left", "sparkline", 0, { color: "#ea1821" }),
        widget("memory", "memory", "bottom-left", "bar", 1, { color: "#ffffff" }),
        widget("weather", "weather", "bottom-center", "text", 0, { color: "#ffffff" })
      ]
    case "qy-nier-automata":
      return [
        widget("clock", "clock", "top-center", "text", 0, { size: "hero", color: "#2a2820", fontPx: 42 }),
        widget("date", "date", "top-center", "text", 1, { color: "#706c58", fontPx: 11 }),
        widget("weather", "weather", "bottom-left", "text", 0, { color: "#2a2820" }),
        widget("cpu", "cpu", "bottom-right", "pie", 0, { color: "#2a2820" }),
        widget("memory", "memory", "bottom-right", "pie", 1, { color: "#706c58" })
      ]
    case "qy-windows7":
      return [
        widget("clock", "clock", "bottom-center", "text", 0, { color: "#ffffff", fontPx: 18 }),
        widget("date", "date", "bottom-center", "text", 1, { color: "#e0f0ff", fontPx: 14 }),
        widget("weather", "weather", "bottom-left", "card", 0, { color: "#eaf6fb" }),
        widget("cpu", "cpu", "bottom-right", "gauge", 0, { color: "#ffffff" }),
        widget("memory", "memory", "bottom-right", "bar", 1, { color: "#e0f0ff" })
      ]
    case "minimal":
    default:
      return [
        widget("clock", "clock", "bottom-center", "text", 0, { size: "hero" }),
        widget("date", "date", "bottom-center", "text", 1),
        widget("weather", "weather", "bottom-center", "text", 2)
      ]
  }
}

function defaultConfig() {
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
      // When a qy-* model is active, true uses that model's original qylock
      // background instead of the active Omarchy theme wallpaper/video.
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
      // Seconds of idle on the lock before the display/keyboard backlight is
      // turned off. 0 keeps the display lit indefinitely.
      blankAfterSeconds: 180
    },
    currency: {
      from: "USD",
      to: "BRL"
    },
    widgets: preset("minimal")
  }
}
