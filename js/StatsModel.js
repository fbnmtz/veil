function parseLines(text) {
  var result = {}
  var lines = String(text || "").split("\n")

  for (var i = 0; i < lines.length; i++) {
    var line = lines[i].trim()
    var pos = line.indexOf("=")
    if (pos <= 0) continue
    result[line.slice(0, pos)] = line.slice(pos + 1).trim()
  }
  return result
}

function number(value, fallback) {
  var parsed = Number(value)
  return isFinite(parsed) ? parsed : fallback
}

function clampPercent(value) {
  var parsed = number(value, 0)
  return Math.max(0, Math.min(100, parsed))
}

function pushSample(list, value, limit) {
  var next = Array.isArray(list) ? list.slice() : []
  next.push(number(value, 0))
  while (next.length > (limit || 14)) next.shift()
  return next
}

function assign(root, text) {
  var data = parseLines(text)
  var idle = number(data.cpu_idle, -1)
  var total = number(data.cpu_total, -1)

  // --bar-widget returns cumulative /proc/stat counters. The first sample has
  // no predecessor, so keep the last known value instead of showing a spike.
  if (root.lastIdle >= 0 && total > root.lastTotal) {
    var delta = total - root.lastTotal
    var busy = 1 - (idle - root.lastIdle) / delta
    root.cpu = clampPercent(busy * 100)
  }
  root.lastIdle = idle
  root.lastTotal = total

  root.memory = clampPercent(data.memory)
  root.disk = clampPercent(data.disk)
  root.ipAddress = data.ip || ""
  root.uptimeSeconds = number(data.uptime, 0)
  root.cpuCores = Math.max(1, Math.round(number(data.cpuCores, 1)))

  root.hostname = data.hostname || ""
  root.load1 = number(data.load, 0)
  root.loadPercent = clampPercent(root.load1 / root.cpuCores * 100)
  root.diskFreeBytes = number(data.diskFree, 0)
  root.memTotalKb = number(data.memTotal, 0)
  root.memAvailKb = number(data.memAvail, 0)

  var rx = number(data.netRx, 0)
  var tx = number(data.netTx, 0)
  var now = Date.now()
  if (root.lastNetAt > 0 && now > root.lastNetAt) {
    var seconds = (now - root.lastNetAt) / 1000
    root.netDown = Math.max(0, (rx - root.lastRx) / seconds)
    root.netUp = Math.max(0, (tx - root.lastTx) / seconds)
  }
  root.lastRx = rx
  root.lastTx = tx
  root.lastNetAt = now

  // Reassign fresh array references so QML chart bindings repaint on every sample.
  root.cpuHistory = pushSample(root.cpuHistory, root.cpu, 14)
  root.memoryHistory = pushSample(root.memoryHistory, root.memory, 14)
  root.loadHistory = pushSample(root.loadHistory, root.loadPercent, 14)
  root.netHistory = pushSample(root.netHistory, Math.round((root.netDown + root.netUp) / 1024), 14)
}

function bytesText(bytes) {
  var value = number(bytes, 0)
  var units = ["B", "KiB", "MiB", "GiB", "TiB"]
  var index = 0
  while (value >= 1024 && index < units.length - 1) {
    value /= 1024
    index++
  }
  var digits = value < 10 && index > 0 ? value.toFixed(1) : String(Math.round(value))
  return digits.replace(".", ",") + " " + units[index]
}

function rateText(bytesPerSecond) {
  return bytesText(bytesPerSecond) + "/s"
}

function memoryText(totalKb, availableKb) {
  var total = number(totalKb, 0)
  var used = Math.max(0, total - number(availableKb, 0))
  if (total <= 0) return ""
  return (used / 1048576).toFixed(1).replace(".", ",") + "/" + Math.round(total / 1048576) + " GiB"
}

function currencyText(from, to, text) {
  var parsed = {}
  try {
    parsed = JSON.parse(String(text || ""))
  } catch (error) {
    return ""
  }

  var rate = number(parsed.rates && parsed.rates[to], 0)
  if (!(rate > 0)) return ""

  var safeFrom = /^[A-Z]{3}$/.test(from) ? from : "USD"
  var safeTo = /^[A-Z]{3}$/.test(to) ? to : "BRL"
  var value = rate.toFixed(2).replace(".", ",")
  var symbol = safeTo === "BRL" ? "R$ " : safeTo + " "
  return safeFrom + "→" + safeTo + "  " + symbol + value + "  (" + (parsed.date || "") + ")"
}

function uptimeText(seconds) {
  var total = Math.max(0, Math.floor(number(seconds, 0)))
  var days = Math.floor(total / 86400)
  total -= days * 86400
  var hours = Math.floor(total / 3600)
  total -= hours * 3600
  var minutes = Math.floor(total / 60)

  if (days > 0) return days + "d " + hours + "h"
  if (hours > 0) return hours + "h " + minutes + "m"
  return minutes + "m"
}
