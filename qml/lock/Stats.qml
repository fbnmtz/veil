import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import "../../js/StatsModel.js" as Model

// One provider for every lock widget. Processes only run while the lock is
// visible; nothing is spawned in an idle shell.
Item {
  id: root

  property bool active: false
  property var config: null

  // Only fetch currency when a currency widget is actually enabled.
  // Avoids unnecessary network requests on the lock screen (marketplace review).
  readonly property bool currencyEnabled: {
    var list = root.config && root.config.widgets ? root.config.widgets : [];
    for (var i = 0; i < list.length; i++) {
      var item = list[i];
      if (item && String(item.type || "") === "currency" && item.enabled !== false)
        return true;
    }
    return false;
  }

  // Only fetch weather when a weather widget is actually enabled.
  // Avoids unnecessary network requests and IP-based geolocation when disabled.
  readonly property bool weatherEnabled: {
    var list = root.config && root.config.widgets;
    if (!Array.isArray(list))
      return true; // default widget set includes weather
    for (var i = 0; i < list.length; i++) {
      var item = list[i];
      if (item && String(item.type || "") === "weather" && item.enabled !== false)
        return true;
    }
    return false;
  }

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
  property int notificationCount: 0
  property string hostname: ""
  property real load1: 0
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

  onActiveChanged: if (root.active)
    root.refreshAll()

  // If the user enables the currency widget while the lock is active, fetch immediately.
  onCurrencyEnabledChanged: {
    if (root.active && root.currencyEnabled)
      root.refreshCurrency();
  }

  // If the user enables the weather widget while the lock is active, fetch immediately.
  onWeatherEnabledChanged: {
    if (root.active && root.weatherEnabled && !weatherProc.running)
      weatherProc.running = true;
  }

  function refreshAll() {
    if (!systemProc.running)
      systemProc.running = true;
    if (root.weatherEnabled && !weatherProc.running)
      weatherProc.running = true;
    if (root.currencyEnabled)
      root.refreshCurrency();
    if (!notificationProc.running)
      notificationProc.running = true;
  }

  function refreshCurrency() {
    // Defense in depth: never fetch currency data when the widget is disabled.
    if (!root.currencyEnabled)
      return;

    var from = root.config ? String(root.config.currency.from || "USD") : "USD";
    var to = root.config ? String(root.config.currency.to || "BRL") : "BRL";
    if (!/^[A-Z]{3}$/.test(from))
      from = "USD";
    if (!/^[A-Z]{3}$/.test(to))
      to = "BRL";

    currencyProc.from = from;
    currencyProc.to = to;
    // Cap response size and redirects: StdioCollector buffers stdout in memory,
    // so an unbounded response could exhaust the lock-screen shell process.
    currencyProc.command = [root.currencyScript, from, to];
    if (!currencyProc.running)
      currencyProc.running = true;
  }

  Timer {
    interval: 1000
    repeat: true
    running: root.active
    onTriggered: root.now = new Date()
  }

  Timer {
    interval: 2000
    repeat: true
    running: root.active
    onTriggered: {
      if (!systemProc.running)
        systemProc.running = true;
    }
  }

  Timer {
    interval: 30000
    repeat: true
    running: root.active
    onTriggered: {
      if (!notificationProc.running)
        notificationProc.running = true;
    }
  }

  Timer {
    interval: 10 * 60 * 1000
    repeat: true
    running: root.active
    onTriggered: {
      if (root.weatherEnabled && !weatherProc.running)
        weatherProc.running = true;
    }
  }

  // Periodic currency refresh; gated so disabled widgets never trigger network I/O.
  Timer {
    interval: 60 * 60 * 1000
    repeat: true
    running: root.active
    onTriggered: {
      if (root.currencyEnabled)
        root.refreshCurrency();
    }
  }

  Process {
    id: systemProc
    command: [root.statsScript]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: Model.assign(root, text)
    }
  }

  Process {
    id: weatherProc
    command: ["omarchy-weather-status"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var line = String(text || "").trim();
        if (line.length > 0)
          root.weatherText = line;
      }
    }
  }

  Process {
    id: currencyProc
    property string from: "USD"
    property string to: "BRL"
    // Default command is capped too; refreshCurrency() overwrites it before use.
    command: [root.currencyScript, "USD", "BRL"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var line = Model.currencyText(currencyProc.from, currencyProc.to, text);
        if (line.length > 0)
          root.currencyText = line;
      }
    }
  }

  Process {
    id: notificationProc
    command: ["omarchy-shell", "-q", "notifications", "count"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var value = Number(String(text || "").trim());
        if (isFinite(value) && value >= 0)
          root.notificationCount = Math.floor(value);
      }
    }
  }
}
