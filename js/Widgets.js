// Widget catalog and non-destructive editing helpers for the veil panel.
// The panel never writes here: every change goes through lockctl.py, which
// validates the whole `widgets` array before touching lock.json.

function types() {
  return [
    "clock", "date", "weather", "cpu", "memory", "disk", "battery",
    "currency", "notifications", "uptime", "ip", "hostname", "load",
    "diskFree", "memoryUsed", "network"
  ]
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
      return "top-right"
    case "notifications":
    case "uptime":
    case "ip":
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

function setFontPx(list, type, value, preset) {
  return withPatch(list, type, preset, { fontPx: value > 0 ? value : null })
}

function setColor(list, type, value, preset) {
  return withPatch(list, type, preset, { color: value || null })
}
