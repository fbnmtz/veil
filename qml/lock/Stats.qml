import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import "../../js/Presets.js" as Presets
import "../../js/StatsModel.js" as Model

// Telemetry provider for lock widgets. Every timer and helper process is
// strictly gated so disabled widgets (or Omarchy-default mode) never execute.
Item {
  id: root

  property bool active: false
  property var config: null

  readonly property bool veilEnabled: !root.config || root.config.enabled !== false

  function hasWidget(type) {
    if (!root.veilEnabled)
      return false;
    var list = root.config && root.config.widgets;
    if (!Array.isArray(list)) {
      var defaults = Presets.defaultWidgets();
      for (var d = 0; d < defaults.length; d++) {
        if (defaults[d].type === type && defaults[d].enabled !== false)
          return true;
      }
      return false;
    }
    for (var i = 0; i < list.length; i++) {
      var item = list[i];
      if (item && String(item.type || "") === type && item.enabled !== false)
        return true;
    }
    return false;
  }

  readonly property bool clockNeeded: root.hasWidget("clock") || root.hasWidget("date")
  readonly property bool weatherEnabled: root.hasWidget("weather")
  readonly property bool currencyEnabled: root.hasWidget("currency")
  readonly property bool notificationsEnabled: root.hasWidget("notifications")
  readonly property string enabledStatsWidgets: {
    var keys = ["cpu", "memory", "memoryUsed", "disk", "diskFree", "uptime", "ip", "hostname", "load", "network"];
    var enabled = [];
    for (var i = 0; i < keys.length; i++) {
      if (root.hasWidget(keys[i]))
        enabled.push(keys[i]);
    }
    return enabled.join(",");
  }
  readonly property bool systemStatsEnabled: root.enabledStatsWidgets.length > 0

  readonly property string currencyPairKey: root.config && root.config.currency
    ? (String(root.config.currency.from || "USD").toUpperCase() + ":" + String(root.config.currency.to || "BRL").toUpperCase())
    : ""

  readonly property var weatherCitiesNeeded: {
    if (!root.veilEnabled)
      return [];
    var list = root.config && Array.isArray(root.config.widgets) ? root.config.widgets : Presets.defaultWidgets();
    var seen = {};
    var out = [];
    for (var i = 0; i < list.length; i++) {
      var item = list[i];
      if (!item || String(item.type || "") !== "weather" || item.enabled === false)
        continue;
      var city = String(item.city || "").trim();
      var key = city.toLowerCase();
      if (!seen[key]) {
        seen[key] = true;
        out.push({ key: key, city: city });
      }
    }
    return out;
  }
  readonly property string weatherCitiesKey: {
    var keys = [];
    for (var i = 0; i < root.weatherCitiesNeeded.length; i++)
      keys.push(root.weatherCitiesNeeded[i].key);
    return keys.join("|");
  }

  readonly property var currencyPairsNeeded: {
    if (!root.veilEnabled)
      return [];
    var list = root.config && Array.isArray(root.config.widgets) ? root.config.widgets : Presets.defaultWidgets();
    var defFrom = root.config && root.config.currency ? String(root.config.currency.from || "USD").toUpperCase() : "USD";
    var defTo = root.config && root.config.currency ? String(root.config.currency.to || "BRL").toUpperCase() : "BRL";
    var seen = {};
    var out = [];
    for (var i = 0; i < list.length; i++) {
      var item = list[i];
      if (!item || String(item.type || "") !== "currency" || item.enabled === false)
        continue;
      var f = String(item.from || defFrom).trim().toUpperCase();
      var t = String(item.to || defTo).trim().toUpperCase();
      if (!/^[A-Z0-9]{2,8}$/.test(f))
        f = defFrom;
      if (!/^[A-Z0-9]{2,8}$/.test(t))
        t = defTo;
      var k = f + "-" + t;
      if (!seen[k]) {
        seen[k] = true;
        out.push({ from: f, to: t, key: k });
      }
    }
    return out;
  }
  readonly property string currencyPairsKey: {
    var keys = [];
    for (var i = 0; i < root.currencyPairsNeeded.length; i++)
      keys.push(root.currencyPairsNeeded[i].key);
    return keys.join("|");
  }

  readonly property int weatherCacheTtlMs: 10 * 60 * 1000
  readonly property int currencyCacheTtlMs: 60 * 60 * 1000

  property date now: new Date()
  property real cpu: 0
  property real memory: 0
  property real disk: 0
  property int cpuCores: 1
  property real loadPercent: 0
  property var cpuHistory: []
  property var memoryHistory: []
  property var loadHistory: []
  property var netHistory: []
  property real lastIdle: -1
  property real lastTotal: -1
  property string ipAddress: ""
  property real uptimeSeconds: 0
  property string weatherText: ""
  property var weatherByCity: ({})
  property var weatherFetchedAtByCity: ({})
  property var weatherQueue: []
  property string currencyText: ""
  property string currencyFrom: "USD"
  property string currencyTo: "BRL"
  property real currencyRate: 0
  property string currencyDate: ""
  property var currencyByPair: ({})
  property var currencyFetchedAtByPair: ({})
  property var currencyQueue: []
  property int notificationCount: 0
  property string hostname: ""
  property string username: Quickshell.env("USER") || Quickshell.env("LOGNAME") || ""
  property real load1: 0
  property real load5: 0
  property real load15: 0
  property real diskFreeBytes: 0
  property real memTotalKb: 0
  property real memAvailKb: 0
  property real netRx: 0
  property real netTx: 0
  property real lastRx: 0
  property real lastTx: 0
  property real lastNetAt: 0
  property real netDown: 0
  property real netUp: 0

  readonly property int batteryPercent: UPower.displayDevice && UPower.displayDevice.isPresent ? Math.round(Number(UPower.displayDevice.percentage || 0) * 100) : -1
  readonly property bool batteryDischarging: !!UPower.displayDevice && UPower.displayDevice.state === UPowerDeviceState.Discharging
  readonly property string uptimeText: Model.uptimeText(root.uptimeSeconds)
  readonly property string diskFreeText: Model.bytesText(root.diskFreeBytes)
  readonly property string memoryUsedText: Model.memoryText(root.memTotalKb, root.memAvailKb)
  readonly property string netDownText: Model.rateText(root.netDown)
  readonly property string netUpText: Model.rateText(root.netUp)

  readonly property string statsScript: Qt.resolvedUrl("../../scripts/bash/stats.sh").toString().replace(/^file:\/\//, "")
  readonly property string weatherScript: Qt.resolvedUrl("../../scripts/bash/weather.sh").toString().replace(/^file:\/\//, "")
  readonly property string currencyScript: Qt.resolvedUrl("../../scripts/bash/currency.sh").toString().replace(/^file:\/\//, "")
  readonly property string notificationsScript: Qt.resolvedUrl("../../scripts/bash/notifications.sh").toString().replace(/^file:\/\//, "")

  onActiveChanged: {
    if (root.active)
      root.refreshAll();
  }

  onClockNeededChanged: {
    if (root.active && root.clockNeeded)
      root.now = new Date();
  }

  onEnabledStatsWidgetsChanged: {
    if (root.active && root.systemStatsEnabled && !systemProc.running) {
      systemProc.command = [root.statsScript, root.enabledStatsWidgets];
      systemProc.running = true;
    }
  }

  onWeatherEnabledChanged: {
    if (root.active && root.weatherEnabled)
      root.refreshWeather();
  }

  onWeatherCitiesKeyChanged: {
    if (root.active && root.weatherEnabled)
      root.refreshWeather();
  }

  onCurrencyEnabledChanged: {
    if (root.active && root.currencyEnabled)
      root.refreshCurrency();
  }

  onCurrencyPairKeyChanged: {
    if (root.active && root.currencyEnabled)
      root.refreshCurrency();
  }

  onCurrencyPairsKeyChanged: {
    if (root.active && root.currencyEnabled)
      root.refreshCurrency();
  }

  onNotificationsEnabledChanged: {
    if (root.active && root.notificationsEnabled && !notificationProc.running)
      notificationProc.running = true;
  }

  function refreshAll() {
    if (!root.active || !root.veilEnabled)
      return;
    if (root.clockNeeded)
      root.now = new Date();
    if (root.systemStatsEnabled && !systemProc.running) {
      systemProc.command = [root.statsScript, root.enabledStatsWidgets];
      systemProc.running = true;
    }
    if (root.weatherEnabled)
      root.refreshWeather();
    if (root.currencyEnabled)
      root.refreshCurrency();
    if (root.notificationsEnabled && !notificationProc.running)
      notificationProc.running = true;
  }

  function refreshWeather(force) {
    if (!root.active || !root.weatherEnabled)
      return;
    var nowMs = Date.now();
    var q = [];
    for (var i = 0; i < root.weatherCitiesNeeded.length; i++) {
      var item = root.weatherCitiesNeeded[i];
      var lastMs = Number(root.weatherFetchedAtByCity[item.key] || 0);
      if (force === true || !(lastMs > 0 && nowMs - lastMs < root.weatherCacheTtlMs && root.weatherByCity[item.key]))
        q.push(item);
    }
    root.weatherQueue = q;
    if (!weatherProc.running && q.length > 0)
      root.nextWeather();
  }

  function nextWeather() {
    if (!root.active || !root.weatherEnabled || root.weatherQueue.length === 0)
      return;
    var q = root.weatherQueue.slice();
    var item = q.shift();
    root.weatherQueue = q;
    weatherProc.city = String(item.city || "");
    weatherProc.cityKey = String(item.key || "");
    weatherProc.command = weatherProc.city.length > 0 ? [root.weatherScript, weatherProc.city] : [root.weatherScript];
    weatherProc.running = true;
  }

  function refreshCurrency(force) {
    if (!root.active || !root.currencyEnabled)
      return;
    var nowMs = Date.now();
    var q = [];
    for (var i = 0; i < root.currencyPairsNeeded.length; i++) {
      var item = root.currencyPairsNeeded[i];
      var lastMs = Number(root.currencyFetchedAtByPair[item.key] || 0);
      if (force === true || !(lastMs > 0 && nowMs - lastMs < root.currencyCacheTtlMs && root.currencyByPair[item.key]))
        q.push(item);
    }
    root.currencyQueue = q;
    if (!currencyProc.running && q.length > 0)
      root.nextCurrency();
  }

  function nextCurrency() {
    if (!root.active || !root.currencyEnabled || root.currencyQueue.length === 0)
      return;
    var q = root.currencyQueue.slice();
    var item = q.shift();
    root.currencyQueue = q;
    currencyProc.from = item.from;
    currencyProc.to = item.to;
    currencyProc.pairKey = item.key;
    currencyProc.command = [root.currencyScript, item.from, item.to];
    currencyProc.running = true;
  }

  Timer {
    interval: 1000
    repeat: true
    running: root.active && root.clockNeeded
    onTriggered: root.now = new Date()
  }

  Timer {
    interval: 2000
    repeat: true
    running: root.active && root.systemStatsEnabled
    onTriggered: {
      if (!systemProc.running) {
        systemProc.command = [root.statsScript, root.enabledStatsWidgets];
        systemProc.running = true;
      }
    }
  }

  Timer {
    interval: 30000
    repeat: true
    running: root.active && root.notificationsEnabled
    onTriggered: {
      if (!notificationProc.running)
        notificationProc.running = true;
    }
  }

  Timer {
    interval: 10 * 60 * 1000
    repeat: true
    running: root.active && root.weatherEnabled
    onTriggered: root.refreshWeather(true)
  }

  Timer {
    interval: 60 * 60 * 1000
    repeat: true
    running: root.active && root.currencyEnabled
    onTriggered: root.refreshCurrency(true)
  }

  Process {
    id: systemProc
    command: [root.statsScript, root.enabledStatsWidgets]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: Model.assign(root, String(text || "").slice(0, 4096))
    }
  }

  Process {
    id: weatherProc
    property string city: ""
    property string cityKey: ""
    command: [root.weatherScript]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var line = String(text || "").trim().slice(0, 160);
        if (line.length > 0) {
          var next = Object.assign({}, root.weatherByCity || {});
          next[weatherProc.cityKey] = line;
          root.weatherByCity = next;
          var stamps = Object.assign({}, root.weatherFetchedAtByCity || {});
          stamps[weatherProc.cityKey] = Date.now();
          root.weatherFetchedAtByCity = stamps;
          if (weatherProc.cityKey === "")
            root.weatherText = line;
        }
        root.nextWeather();
      }
    }
  }

  Process {
    id: currencyProc
    property string from: "USD"
    property string to: "BRL"
    property string pairKey: "USD-BRL"
    command: [root.currencyScript, "USD", "BRL"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var info = Model.currencyData(currencyProc.from, currencyProc.to, String(text || "").slice(0, 16384));
        if (info) {
          var next = Object.assign({}, root.currencyByPair || {});
          next[currencyProc.pairKey] = info;
          root.currencyByPair = next;
          var stamps = Object.assign({}, root.currencyFetchedAtByPair || {});
          stamps[currencyProc.pairKey] = Date.now();
          root.currencyFetchedAtByPair = stamps;
          var defFrom = root.config ? String(root.config.currency.from || "USD").toUpperCase() : "USD";
          var defTo = root.config ? String(root.config.currency.to || "BRL").toUpperCase() : "BRL";
          if (currencyProc.from === defFrom && currencyProc.to === defTo) {
            root.currencyFrom = info.from;
            root.currencyTo = info.to;
            root.currencyRate = info.rate;
            root.currencyDate = info.date;
            root.currencyText = info.text;
          }
        }
        root.nextCurrency();
      }
    }
  }

  Process {
    id: notificationProc
    command: [root.notificationsScript]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var value = Number(String(text || "").trim().slice(0, 32));
        if (isFinite(value) && value >= 0)
          root.notificationCount = Math.floor(value);
      }
    }
  }
}
