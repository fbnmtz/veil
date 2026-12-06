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

function entryId(entry) {
  return String((entry && (entry.id || entry.type)) || "")
}

function find(list, idOrType) {
  var listArr = list || []
  var target = String(idOrType || "")
  for (var i = 0; i < listArr.length; i++) {
    if (listArr[i] && entryId(listArr[i]) === target) return listArr[i]
  }
  for (var j = 0; j < listArr.length; j++) {
    if (listArr[j] && String(listArr[j].type || "") === target) return listArr[j]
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

function nextId(list, type) {
  var listArr = list || []
  var used = {}
  for (var i = 0; i < listArr.length; i++) {
    if (listArr[i]) used[entryId(listArr[i])] = true
  }
  if (!used[type]) return type
  var idx = 2
  while (used[type + "-" + idx]) idx++
  return type + "-" + idx
}

function withPatch(list, idOrType, preset, patch) {
  var out = cloneList(list)
  var target = String(idOrType || "")
  var entry = null
  for (var i = 0; i < out.length; i++) {
    if (out[i] && entryId(out[i]) === target) {
      entry = out[i]
      break
    }
  }

  if (!entry) {
    var typeGuess = target.replace(/-\d+$/, "")
    var baseList = typeof preset === "function" ? preset() : (preset || [])
    var base = find(baseList, target)
    entry = base ? cloneEntry(base) : {
      id: target,
      type: typeGuess || target,
      zone: defaultZone(typeGuess || target),
      style: "text",
      order: 0,
      enabled: true
    }
    entry.id = target
    out.push(entry)
  }

  for (var key in patch) {
    if (!patch.hasOwnProperty(key)) continue
    if (patch[key] === null || patch[key] === "") delete entry[key]
    else entry[key] = patch[key]
  }
  return out
}

function setEnabled(list, id, enabled, preset) {
  return withPatch(list, id, preset, { enabled: enabled === true })
}

function setZone(list, id, zone, preset) {
  return withPatch(list, id, preset, { zone: zone })
}

function setStyle(list, id, style, preset) {
  var existing = find(list || [], id)
  var wType = existing ? String(existing.type || id) : String(id)
  return withPatch(list, id, preset, { style: effectiveStyle(wType, style) })
}

function setFormat(list, id, fmt, preset) {
  var existing = find(list || [], id)
  var wType = existing ? String(existing.type || id) : String(id)
  var chosen = effectiveFormat(wType, fmt)
  return withPatch(list, id, preset, { format: chosen === defaultFormat(wType) ? null : chosen })
}

function setFontPx(list, id, value, preset) {
  return withPatch(list, id, preset, { fontPx: value > 0 ? value : null })
}

function setHero(list, id, hero, preset) {
  return withPatch(list, id, preset, { size: hero ? "hero" : null })
}

function setOrder(list, id, order, preset) {
  var clamped = Math.max(0, Math.min(99, Math.round(Number(order) || 0)))
  return withPatch(list, id, preset, { order: clamped })
}

function setColor(list, id, value, preset) {
  return withPatch(list, id, preset, { color: value || null })
}

function setProp(list, id, key, value, preset) {
  var patch = {}
  patch[key] = value
  return withPatch(list, id, preset, patch)
}

function widgetsInZone(list, zone) {
  var items = []
  var listArr = list || []
  for (var i = 0; i < listArr.length; i++) {
    var item = listArr[i]
    if (!item || typeof item !== "object") continue
    if (String(item.zone || "bottom-center") === zone) items.push(cloneEntry(item))
  }
  items.sort(function (a, b) {
    return (Number(a.order) || 0) - (Number(b.order) || 0)
  })
  return items
}

function addToZone(list, type, zone, preset) {
  var out = cloneList(list || [])
  var newId = nextId(out, type)
  var baseList = typeof preset === "function" ? preset() : (preset || [])
  var base = newId === type ? find(baseList, type) : null
  var entry = base ? cloneEntry(base) : {
    id: newId,
    type: type,
    zone: zone,
    style: "text",
    order: 0,
    enabled: true
  }
  entry.id = newId
  entry.type = type
  entry.zone = zone
  entry.enabled = true
  entry.order = widgetsInZone(out, zone).length
  out.push(entry)
  return out
}

function remove(list, id) {
  var out = []
  var listArr = list || []
  var target = String(id || "")
  for (var i = 0; i < listArr.length; i++) {
    if (listArr[i] && entryId(listArr[i]) !== target) out.push(cloneEntry(listArr[i]))
  }
  return out
}
