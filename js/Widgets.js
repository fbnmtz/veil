// Widget catalog, style compatibility, and non-destructive editing helpers.
// The panel never writes lock.json directly: every change goes through lockctl.py.

function types() {
  return [
    "clock", "date", "weather", "cpu", "memory", "disk", "battery",
    "currency", "notifications", "uptime", "ip", "hostname", "load",
    "diskFree", "memoryUsed", "network"
  ]
}

function allStyles() {
  return ["text", "card", "gauge", "pie", "bar", "bars", "sparkline"]
}

function supportedStyles(type) {
  switch (type) {
    case "cpu":
    case "memory":
    case "memoryUsed":
    case "load":
      return ["text", "card", "gauge", "pie", "bar", "bars", "sparkline"]
    case "disk":
    case "diskFree":
    case "battery":
      return ["text", "card", "gauge", "pie", "bar"]
    case "network":
      return ["text", "card", "bars", "sparkline"]
    default:
      return ["text", "card"]
  }
}

function effectiveStyle(type, style) {
  var s = String(style || "text")
  var allowed = supportedStyles(type)
  if (allowed.indexOf(s) >= 0) return s
  return s === "text" ? "text" : "card"
}

function supportedFormats(type) {
  switch (type) {
    case "clock":
      return ["24h", "24h-sec", "12h", "12h-sec", "12h-compact"]
    case "date":
      return ["short", "medium", "full", "day-month", "numeric", "numeric-short", "iso", "weekday"]
    case "weather":
      return ["full", "compact", "temp", "place-temp"]
    case "cpu":
      return ["label", "percent", "decimal", "cores"]
    case "memory":
      return ["label", "percent", "used-percent", "full"]
    case "memoryUsed":
      return ["ratio", "used", "free", "full"]
    case "disk":
      return ["label", "percent", "used-free"]
    case "diskFree":
      return ["label", "compact", "full"]
    case "battery":
      return ["label", "percent", "status"]
    case "currency":
      return ["full", "pair", "value", "inverse"]
    case "notifications":
      return ["full", "short", "count", "hide-zero"]
    case "uptime":
      return ["short", "compact", "detailed"]
    case "ip":
      return ["full", "label", "masked"]
    case "hostname":
      return ["short", "upper", "user-host"]
    case "load":
      return ["1m", "value", "1m-5m-15m", "percent"]
    case "network":
      return ["both", "compact", "down", "up", "total"]
    default:
      return ["default"]
  }
}

function defaultFormat(type) {
  var list = supportedFormats(type)
  return list.length > 0 ? list[0] : "default"
}

function effectiveFormat(type, fmt) {
  var f = String(fmt || "")
  var allowed = supportedFormats(type)
  if (f.length > 0 && allowed.indexOf(f) >= 0) return f
  return defaultFormat(type)
}

function isGraphicStyle(style) {
  return style === "gauge" || style === "pie" || style === "bar" || style === "bars" || style === "sparkline"
}

function widgetIcon(type) {
  switch (type) {
    case "clock": return "󰥔"
    case "date": return "󰃭"
    case "weather": return "󰖐"
    case "cpu": return "󰍛"
    case "memory": return "󰘚"
    case "memoryUsed": return "󰑭"
    case "disk": return "󰋊"
    case "diskFree": return "󰆼"
    case "battery": return "󰁹"
    case "currency": return "󰇁"
    case "notifications": return "󰂚"
    case "uptime": return "󱑆"
    case "ip": return "󰩟"
    case "hostname": return "󰟀"
    case "load": return "󰓅"
    case "network": return "󰖩"
    default: return "󰓚"
  }
}

function styleIcon(style) {
  switch (style) {
    case "card": return "󰝣"
    case "gauge": return "󰓅"
    case "pie": return "󰄨"
    case "bar": return "󰿖"
    case "bars": return "󰄪"
    case "sparkline": return "󰄧"
    default: return "󰊄"
  }
}

function zones() {
  return ["top-left", "top-center", "top-right", "left", "right", "bottom-left", "bottom-center", "bottom-right", "belly"]
}

function defaultZone(type) {
  switch (type) {
    case "cpu":
    case "memory":
    case "disk":
    case "battery":
    case "load":
    case "memoryUsed":
    case "diskFree":
      return "top-right"
    case "notifications":
    case "uptime":
    case "ip":
    case "hostname":
    case "network":
      return "bottom-right"
    default:
      return "bottom-center"
  }
}

function cloneEntry(entry) {
  var out = {}
  for (var key in entry) {
    if (entry.hasOwnProperty(key)) out[key] = entry[key]
  }
  return out
}

function cloneList(list) {
  var out = []
  for (var i = 0; i < list.length; i++) {
    if (list[i] && typeof list[i] === "object") out.push(cloneEntry(list[i]))
  }
  return out
}

function find(list, type) {
  for (var i = 0; i < list.length; i++) {
    if (list[i] && list[i].type === type) return list[i]
  }
  return null
}

function isEnabled(entry) {
  return !!entry && entry.enabled !== false
}

// An explicit `widgets` array always wins; otherwise the default set.
function effective(config, preset) {
  if (config && Array.isArray(config.widgets)) return cloneList(config.widgets)
  return cloneList(typeof preset === "function" ? preset() : (preset || []))
}

function withPatch(list, type, preset, patch) {
  var out = cloneList(list)
  var entry = find(out, type)

  if (!entry) {
    var baseList = typeof preset === "function" ? preset() : (preset || [])
    var base = find(baseList, type)
    entry = base ? cloneEntry(base) : {
      id: type,
      type: type,
      zone: defaultZone(type),
      style: "text",
      order: 0,
      enabled: true
    }
    out.push(entry)
  }

  for (var key in patch) {
    if (!patch.hasOwnProperty(key)) continue
    if (patch[key] === null) delete entry[key]
    else entry[key] = patch[key]
  }
  return out
}

function setEnabled(list, type, enabled, preset) {
  return withPatch(list, type, preset, { enabled: enabled === true })
}

function setZone(list, type, zone, preset) {
  return withPatch(list, type, preset, { zone: zone })
}

function setStyle(list, type, style, preset) {
  return withPatch(list, type, preset, { style: effectiveStyle(type, style) })
}

function setFormat(list, type, fmt, preset) {
  var chosen = effectiveFormat(type, fmt)
  return withPatch(list, type, preset, { format: chosen === defaultFormat(type) ? null : chosen })
}

function setFontPx(list, type, value, preset) {
  return withPatch(list, type, preset, { fontPx: value > 0 ? value : null })
}

function setHero(list, type, hero, preset) {
  return withPatch(list, type, preset, { size: hero ? "hero" : null })
}

function setOrder(list, type, order, preset) {
  var clamped = Math.max(0, Math.min(99, Math.round(Number(order) || 0)))
  return withPatch(list, type, preset, { order: clamped })
}

function setColor(list, type, value, preset) {
  return withPatch(list, type, preset, { color: value || null })
}
