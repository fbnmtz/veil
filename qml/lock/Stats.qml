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
  property string currencyText: ""
  property string currencyFrom: "USD"
  property string currencyTo: "BRL"
  property real currencyRate: 0
  property string currencyDate: ""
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
  readonly property string currencyScript: Qt.resolvedUrl("../../scripts/bash/currency.sh").toString().replace(/^file:\/\//, "")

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
    if (root.active && root.weatherEnabled && !weatherProc.running)
      weatherProc.running = true;
  }

  onCurrencyEnabledChanged: {
    if (root.active && root.currencyEnabled)
      root.refreshCurrency();
  }

  onCurrencyPairKeyChanged: {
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
    if (root.weatherEnabled && !weatherProc.running)
      weatherProc.running = true;
    if (root.currencyEnabled)
      root.refreshCurrency();
    if (root.notificationsEnabled && !notificationProc.running)
      notificationProc.running = true;
  }

  function refreshCurrency() {
    if (!root.active || !root.currencyEnabled)
      return;

    var from = root.config ? String(root.config.currency.from || "USD").toUpperCase() : "USD";
    var to = root.config ? String(root.config.currency.to || "BRL").toUpperCase() : "BRL";
    if (!/^[A-Z0-9]{2,8}$/.test(from))
      from = "USD";
    if (!/^[A-Z0-9]{2,8}$/.test(to))
      to = "BRL";

    currencyProc.from = from;
    currencyProc.to = to;
    currencyProc.command = [root.currencyScript, from, to];
    if (!currencyProc.running)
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
    onTriggered: {
      if (!weatherProc.running)
        weatherProc.running = true;
    }
  }

  Timer {
    interval: 60 * 60 * 1000
    repeat: true
    running: root.active && root.currencyEnabled
    onTriggered: root.refreshCurrency()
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
    command: ["timeout", "-k", "1", "6", "omarchy-weather-status"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var line = String(text || "").trim().slice(0, 160);
        if (line.length > 0)
          root.weatherText = line;
      }
    }
  }

  Process {
    id: currencyProc
    property string from: "USD"
    property string to: "BRL"
    command: [root.currencyScript, "USD", "BRL"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var info = Model.currencyData(currencyProc.from, currencyProc.to, String(text || "").slice(0, 16384));
        if (info) {
          root.currencyFrom = info.from;
          root.currencyTo = info.to;
          root.currencyRate = info.rate;
          root.currencyDate = info.date;
          root.currencyText = info.text;
        }
      }
    }
  }

  Process {
    id: notificationProc
    command: ["timeout", "-k", "1", "3", "omarchy-shell", "-q", "notifications", "count"]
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
