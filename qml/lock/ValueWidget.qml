import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../graphics"
import "../../js/StatsModel.js" as Model
import "../../js/Widgets.js" as Widgets

// Renders a single lock-screen widget across text, card, gauge, pie,
// progress bar, vertical bar chart, and sparkline styles with configurable formats.
Item {
  id: root

  property var config: ({})
  property var stats: null
  property var strings: null
  property var lockConfig: null
  property real unit: 1
  property string align: "center"

  readonly property string type: String(root.config && root.config.type || "text")
  readonly property string style: Widgets.effectiveStyle(root.type, root.config && root.config.style || "text")
  readonly property string format: Widgets.effectiveFormat(root.type, root.config && root.config.format || "")
  readonly property bool hero: String(root.config && root.config.size || "") === "hero"
  readonly property real customFontPx: Number(root.config && root.config.fontPx || 0)
  readonly property int resolvedFontWeight: {
    var w = String(root.config && root.config.fontWeight || "").toLowerCase();
    if (w === "light") return Font.Light;
    if (w === "normal") return Font.Normal;
    if (w === "medium") return Font.Medium;
    if (w === "semibold") return Font.DemiBold;
    if (w === "bold") return Font.Bold;
    return (root.hero || root.style !== "text") ? Font.Bold : Font.Normal;
  }
  readonly property string uiFontFamily: root.lockConfig && root.lockConfig.enabled !== false && root.lockConfig.fontFamily && String(root.lockConfig.fontFamily).length > 0
    ? String(root.lockConfig.fontFamily)
    : Style.font.family

  readonly property color valueColor: {
    var raw = root.config && root.config.color ? String(root.config.color) : "";
    return raw.length > 0 ? Qt.color(raw) : "#ffffff";
  }

  readonly property color graphicAccent: {
    var raw = root.config && root.config.color ? String(root.config.color) : "";
    return raw.length > 0 ? Qt.color(raw) : Commons.Color.accent;
  }

  readonly property real scaleFactor: {
    if (root.customFontPx > 0)
      return Math.max(0.7, Math.min(2.0, (root.customFontPx * root.unit) / Math.max(1, Style.font.heading)));
    return 1.0;
  }

  function tr(key, fallback) {
    return root.strings ? root.strings.t(key, fallback) : fallback;
  }

  function trN(key, count, fallback) {
    return root.strings ? root.strings.tn(key, count, fallback) : fallback;
  }

  function pad2(n) {
    var v = Math.floor(Number(n) || 0);
    return v < 10 ? "0" + v : String(v);
  }

  function commaNum(n, digits) {
    return Commons.I18n.formatNumber(Number(n || 0), digits);
  }

  function compactRate(bytesPerSec) {
    var v = Math.max(0, Number(bytesPerSec) || 0);
    var units = ["B", "K", "M", "G", "T"];
    var idx = 0;
    while (v >= 1024 && idx < units.length - 1) {
      v /= 1024;
      idx++;
    }
    var numStr = v < 10 && idx > 0 ? Commons.I18n.formatNumber(v, 1) : Commons.I18n.formatNumber(Math.round(v));
    return numStr + units[idx];
  }

  function effectiveNow() {
    if (!root.stats || !root.stats.now)
      return null;
    var base = root.stats.now;
    if (root.config && root.config.tzOffset !== undefined && root.config.tzOffset !== null && root.config.tzOffset !== "") {
      var off = Number(root.config.tzOffset);
      if (isFinite(off) && off >= -12 && off <= 14) {
        var utcMs = base.getTime() + base.getTimezoneOffset() * 60000;
        return new Date(utcMs + Math.round(off * 3600000));
      }
    }
    return base;
  }

  function formatClock() {
    var now = root.effectiveNow();
    if (!now)
      return "";
    var globalSec = !!(root.lockConfig && root.lockConfig.clock && root.lockConfig.clock.seconds === true);
    switch (root.format) {
    case "24h-sec":
      return Qt.formatTime(now, "HH:mm:ss");
    case "12h":
      return Qt.formatTime(now, globalSec ? "hh:mm:ss ap" : "hh:mm ap");
    case "12h-sec":
      return Qt.formatTime(now, "hh:mm:ss ap");
    case "12h-compact":
      return Qt.formatTime(now, "h:mm");
    default:
      return Qt.formatTime(now, globalSec ? "HH:mm:ss" : "HH:mm");
    }
  }

  function formatDate() {
    var now = root.effectiveNow();
    if (!now)
      return "";
    var locale = Qt.locale(Commons.I18n.formatLocale || "en-US");
    switch (root.format) {
    case "medium":
      return now.toLocaleDateString(locale, tr("lock.widget.dateFmt.medium", "dddd, MMMM d"));
    case "full":
      return now.toLocaleDateString(locale, tr("lock.widget.dateFmt.full", "dddd, MMMM d, yyyy"));
    case "day-month":
      return now.toLocaleDateString(locale, tr("lock.widget.dateFmt.dayMonth", "MMMM d"));
    case "numeric":
      return now.toLocaleDateString(locale, tr("lock.widget.dateFmt.numeric", "MM/dd/yyyy"));
    case "numeric-short":
      return now.toLocaleDateString(locale, tr("lock.widget.dateFmt.numericShort", "MM/dd"));
    case "iso":
      return Qt.formatDate(now, "yyyy-MM-dd");
    case "weekday":
      return now.toLocaleDateString(locale, tr("lock.widget.dateFmt.weekday", "dddd"));
    default:
      return now.toLocaleDateString(locale, tr("lock.widget.dateFmt.short", "ddd, d MMM"));
    }
  }

  function formatWeather() {
    var city = String(root.config && root.config.city || "").trim();
    var cityKey = city.toLowerCase();
    var raw = "";
    if (cityKey.length > 0 && root.stats && root.stats.weatherByCity && root.stats.weatherByCity[cityKey])
      raw = String(root.stats.weatherByCity[cityKey] || "").trim();
    else if (cityKey.length === 0 && root.stats && root.stats.weatherByCity && root.stats.weatherByCity[""])
      raw = String(root.stats.weatherByCity[""] || "").trim();
    else if (cityKey.length === 0)
      raw = String(root.stats && root.stats.weatherText || "").trim();
    if (raw.length === 0)
      return "";

    var colon = raw.indexOf(": ");
    var dot = raw.indexOf("  ·  ");
    var place = colon > 0 ? raw.slice(0, colon) : (dot > 0 ? raw.slice(0, dot) : "");
    var rest = colon > 0 ? raw.slice(colon + 2) : (dot > 0 ? raw.slice(dot + 5) : raw);
    var tempMatch = rest.match(/[-+]?\d+(?:[.,]\d+)?\s*°\s*[CF]?/i);
    var temp = tempMatch ? tempMatch[0].replace(/\s+/g, "") : "";

    switch (root.format) {
    case "compact":
      return rest;
    case "temp":
      return temp.length > 0 ? temp : rest;
    case "place-temp":
      if (place.length > 0 && temp.length > 0)
        return place + ": " + temp;
      return temp.length > 0 ? temp : raw;
    default:
      return raw;
    }
  }

  function formatCurrency() {
    var defFrom = root.lockConfig && root.lockConfig.currency ? String(root.lockConfig.currency.from || "USD").toUpperCase() : "USD";
    var defTo = root.lockConfig && root.lockConfig.currency ? String(root.lockConfig.currency.to || "BRL").toUpperCase() : "BRL";
    var from = String(root.config && root.config.from || defFrom).trim().toUpperCase();
    var to = String(root.config && root.config.to || defTo).trim().toUpperCase();
    var pair = from + "-" + to;
    var byPair = root.stats && root.stats.currencyByPair ? root.stats.currencyByPair[pair] : null;
    var raw = "";
    var rate = 0;
    var date = "";

    if (byPair) {
      raw = String(byPair.text || "");
      rate = Number(byPair.rate || 0);
      date = String(byPair.date || "");
      from = String(byPair.from || from);
      to = String(byPair.to || to);
    } else if (root.stats && String(root.stats.currencyFrom || "").toUpperCase() === from && String(root.stats.currencyTo || "").toUpperCase() === to) {
      raw = String(root.stats.currencyText || "");
      rate = Number(root.stats.currencyRate || 0);
      date = String(root.stats.currencyDate || "");
    }
    if (!(rate > 0))
      return raw;

    var symbol = Model.currencySymbol(to);
    var valText = Model.formatRate(rate);
    switch (root.format) {
    case "pair":
      return from + "→" + to + "  " + symbol + valText;
    case "value":
      return symbol + valText;
    case "inverse":
      var inv = rate > 0 ? (1 / rate) : 0;
      return "1 " + to + " = " + Model.formatRate(inv) + " " + from;
    default:
      return raw.length > 0 ? raw : (from + "→" + to + "  " + symbol + valText + (date.length > 0 ? "  (" + date + ")" : ""));
    }
  }

  function formatUptime() {
    var total = Math.max(0, Math.floor(Number(root.stats && root.stats.uptimeSeconds || 0)));
    var shortText = String(root.stats && root.stats.uptimeText || "");
    switch (root.format) {
    case "compact":
      return shortText;
    case "detailed":
      var days = Math.floor(total / 86400);
      total -= days * 86400;
      var hours = Math.floor(total / 3600);
      total -= hours * 3600;
      var mins = Math.floor(total / 60);
      var secs = total % 60;
      if (days > 0)
        return days + "d " + hours + "h " + mins + "m";
      if (hours > 0)
        return hours + "h " + mins + "m " + secs + "s";
      return mins + "m " + secs + "s";
    default:
      return "up " + shortText;
    }
  }

  function formatIp() {
    var ip = String(root.stats && root.stats.ipAddress || "");
    if (ip.length === 0)
      return "";
    switch (root.format) {
    case "label":
      return "IP " + ip;
    case "masked":
      var parts = ip.split(".");
      if (parts.length === 4)
        return parts[0] + "." + parts[1] + "." + parts[2] + ".•••";
      return ip;
    default:
      return ip;
    }
  }

  function formatHostname() {
    var host = String(root.stats && root.stats.hostname || "");
    if (host.length === 0)
      return "";
    switch (root.format) {
    case "upper":
      return host.toUpperCase();
    case "user-host":
      var user = String(root.stats && root.stats.username || "");
      return user.length > 0 ? (user + "@" + host) : host;
    default:
      return host;
    }
  }

  readonly property real percent: {
    if (!root.stats)
      return -1;
    switch (root.type) {
    case "cpu":
      return Number(root.stats.cpu || 0);
    case "memory":
    case "memoryUsed":
      return Number(root.stats.memory || 0);
    case "disk":
      return Number(root.stats.disk || 0);
    case "diskFree":
      return Math.max(0, 100 - Number(root.stats.disk || 0));
    case "battery":
      return Number(root.stats.batteryPercent !== undefined ? root.stats.batteryPercent : -1);
    case "load":
      return Number(root.stats.loadPercent || 0);
    default:
      return -1;
    }
  }

  readonly property var seriesValues: {
    if (!root.stats)
      return [];
    switch (root.type) {
    case "cpu":
      return root.stats.cpuHistory || [];
    case "memory":
    case "memoryUsed":
      return root.stats.memoryHistory || [];
    case "load":
      return root.stats.loadHistory || [];
    case "network":
      return root.stats.netHistory || [];
    default:
      return [];
    }
  }

  readonly property bool fixedPercentSeries: root.type !== "network"

  readonly property string gaugeCenterText: {
    if (!root.stats)
      return "";
    if (root.type === "load")
      return root.format === "percent" ? (Math.round(Math.max(0, root.percent)) + "%") : commaNum(root.stats.load1 || 0, 2);
    if (root.type === "cpu" && root.format === "decimal")
      return commaNum(root.stats.cpu || 0, 1) + "%";
    return Math.round(Math.max(0, root.percent)) + "%";
  }

  function formattedCpu(withLabel) {
    var pct = Number(root.stats.cpu || 0);
    var cores = Number(root.stats.cpuCores || 1);
    var base;
    switch (root.format) {
    case "percent":
      return Math.round(pct) + "%";
    case "decimal":
      base = commaNum(pct, 1) + "%";
      return withLabel ? tr("lock.widget.cpuWithLabel", "CPU %1").arg(base) : base;
    case "cores":
      base = Math.round(pct) + "% (" + cores + "c)";
      return withLabel ? tr("lock.widget.cpuWithLabel", "CPU %1").arg(base) : base;
    default:
      base = Math.round(pct) + "%";
      return withLabel ? tr("lock.widget.cpuWithLabel", "CPU %1").arg(base) : base;
    }
  }

  function formattedMemory(withLabel) {
    var pct = Math.round(Number(root.stats.memory || 0));
    var totalKb = Number(root.stats.memTotalKb || 0);
    var availKb = Number(root.stats.memAvailKb || 0);
    var usedGiB = totalKb > 0 ? commaNum(Math.max(0, totalKb - availKb) / 1048576, 1) : "";
    var totalGiB = totalKb > 0 ? String(Math.round(totalKb / 1048576)) : "";
    var base;
    switch (root.format) {
    case "percent":
      return pct + "%";
    case "used-percent":
      base = pct + "%" + (usedGiB.length > 0 ? " · " + usedGiB + " GiB" : "");
      return withLabel ? tr("lock.widget.memWithLabel", "Mem %1").arg(base) : base;
    case "full":
      return totalGiB.length > 0 ? (usedGiB + " / " + totalGiB + " GiB (" + pct + "%)") : (pct + "%");
    default:
      base = pct + "%";
      return withLabel ? tr("lock.widget.memWithLabel", "Mem %1").arg(base) : base;
    }
  }

  function formattedMemoryUsed(withLabel) {
    var totalKb = Number(root.stats.memTotalKb || 0);
    var availKb = Number(root.stats.memAvailKb || 0);
    var pct = Math.round(Number(root.stats.memory || 0));
    var usedGiB = totalKb > 0 ? commaNum(Math.max(0, totalKb - availKb) / 1048576, 1) : "";
    var freeGiB = totalKb > 0 ? commaNum(availKb / 1048576, 1) : "";
    var ratio = String(root.stats.memoryUsedText || "");
    switch (root.format) {
    case "used":
      return usedGiB.length > 0 ? (usedGiB + " GiB") : ratio;
    case "free":
      return freeGiB.length > 0 ? tr("lock.widget.freeUnit", "%1 GiB free").arg(freeGiB) : ratio;
    case "full":
      return ratio.length > 0 ? (ratio + " (" + pct + "%)") : (pct + "%");
    default:
      return ratio.length > 0 ? (withLabel ? tr("lock.widget.memWithLabel", "Mem %1").arg(ratio) : ratio) : "";
    }
  }

  function formattedDisk(withLabel) {
    var pct = Math.round(Number(root.stats.disk || 0));
    var freeTxt = String(root.stats.diskFreeText || "");
    var base;
    switch (root.format) {
    case "percent":
      return pct + "%";
    case "used-free":
      base = pct + "%" + (freeTxt.length > 0 ? " · " + tr("lock.widget.diskFreeCompact", "%1 free").arg(freeTxt) : "");
      return withLabel ? tr("lock.widget.diskWithLabel", "Disk %1").arg(base) : base;
    default:
      base = pct + "%";
      return withLabel ? tr("lock.widget.diskWithLabel", "Disk %1").arg(base) : base;
    }
  }

  function formattedDiskFree(withLabel) {
    var freeTxt = String(root.stats.diskFreeText || "");
    if (freeTxt.length === 0)
      return "";
    var freePct = Math.max(0, 100 - Math.round(Number(root.stats.disk || 0)));
    switch (root.format) {
    case "compact":
      return freeTxt;
    case "full":
      return tr("lock.widget.diskFreeFull", "%1 free (%2%)").arg(freeTxt).arg(String(freePct));
    default:
      return withLabel ? tr("lock.widget.diskFreeLabel", "Free %1").arg(freeTxt) : freeTxt;
    }
  }

  function formattedBattery(withLabel) {
    var pct = Number(root.stats.batteryPercent !== undefined ? root.stats.batteryPercent : -1);
    if (pct < 0)
      return "";
    switch (root.format) {
    case "percent":
      return pct + "%";
    case "status":
      return pct + "% (" + (root.stats.batteryDischarging ? tr("lock.widget.batteryOnBattery", "battery") : tr("lock.widget.batteryOnAc", "AC")) + ")";
    default:
      return withLabel ? tr("lock.widget.batteryLabel", "Battery %1").arg(pct + "%") : (pct + "%");
    }
  }

  function formattedLoad(withLabel) {
    var l1 = commaNum(root.stats.load1 || 0, 2);
    var l5 = commaNum(root.stats.load5 || 0, 2);
    var l15 = commaNum(root.stats.load15 || 0, 2);
    var cores = Number(root.stats.cpuCores || 1);
    switch (root.format) {
    case "value":
      return l1;
    case "1m-5m-15m":
      return l1 + " · " + l5 + " · " + l15;
    case "percent":
      return Math.round(Number(root.stats.loadPercent || 0)) + "% (" + cores + "c)";
    default:
      return withLabel ? tr("lock.widget.loadLabel", "Load %1").arg(l1) : l1;
    }
  }

  function formattedNetwork() {
    var down = String(root.stats.netDownText || "0 B/s");
    var up = String(root.stats.netUpText || "0 B/s");
    switch (root.format) {
    case "compact":
      return "↓" + compactRate(root.stats.netDown) + " ↑" + compactRate(root.stats.netUp);
    case "down":
      return "↓ " + down;
    case "up":
      return "↑ " + up;
    case "total":
      return "↕ " + Model.rateText((Number(root.stats.netDown || 0)) + (Number(root.stats.netUp || 0)));
    default:
      return "↓ " + down + "  ↑ " + up;
    }
  }

  readonly property string valueText: {
    if (!root.stats)
      return "";
    switch (root.type) {
    case "clock":
      return formatClock();
    case "date":
      return formatDate();
    case "weather":
      return formatWeather();
    case "cpu":
      return formattedCpu(true);
    case "memory":
      return formattedMemory(true);
    case "disk":
      return formattedDisk(true);
    case "battery":
      return formattedBattery(true);
    case "currency":
      return formatCurrency();
    case "notifications":
      var n = Number(root.stats.notificationCount || 0);
      if (root.format === "hide-zero" && n <= 0)
        return "";
      if (root.format === "count")
        return Commons.I18n.formatNumber(n);
      if (root.format === "short")
        return tr("lock.widget.notifShort", "%1 notif.").arg(Commons.I18n.formatNumber(n));
      return trN("lock.widget.notifFull", n, n === 1 ? "%1 notification" : "%1 notifications").arg(Commons.I18n.formatNumber(n));
    case "uptime":
      return formatUptime();
    case "ip":
      return formatIp();
    case "hostname":
      return formatHostname();
    case "load":
      return formattedLoad(true);
    case "diskFree":
      return formattedDiskFree(true);
    case "memoryUsed":
      return formattedMemoryUsed(true);
    case "network":
      return formattedNetwork();
    default:
      return String(root.config && root.config.text || "");
    }
  }

  readonly property string graphicMetricText: {
    if (!root.stats)
      return "";
    switch (root.type) {
    case "cpu":
      return formattedCpu(false);
    case "memory":
      return formattedMemory(false);
    case "memoryUsed":
      return formattedMemoryUsed(false);
    case "disk":
      return formattedDisk(false);
    case "diskFree":
      return formattedDiskFree(false);
    case "battery":
      return formattedBattery(false);
    case "load":
      return formattedLoad(false);
    case "network":
      return formattedNetwork();
    default:
      return root.valueText;
    }
  }

  readonly property string labelText: {
    var custom = root.config && root.config.label ? String(root.config.label).trim() : "";
    if (custom.length > 0)
      return custom;
    switch (root.type) {
    case "cpu":
      return tr("lock.widget.label.cpu", "cpu");
    case "memory":
    case "memoryUsed":
      return tr("lock.widget.label.memory", "memory");
    case "disk":
    case "diskFree":
      return tr("lock.widget.label.disk", "disk");
    case "battery":
      return root.stats && root.stats.batteryDischarging
        ? tr("lock.widget.label.battery", "battery")
        : tr("lock.widget.label.power", "power");
    case "weather":
      return tr("lock.widget.label.weather", "weather");
    case "currency":
      return tr("lock.widget.label.currency", "currency");
    case "notifications":
      return tr("lock.widget.label.notifications", "alerts");
    case "uptime":
      return tr("lock.widget.label.uptime", "uptime");
    case "ip":
      return tr("lock.widget.label.ip", "ip");
    case "hostname":
      return tr("lock.widget.label.hostname", "host");
    case "load":
      return tr("lock.widget.label.load", "load");
    case "network":
      return tr("lock.widget.label.network", "network");
    default:
      return "";
    }
  }

  readonly property bool hasGraphic: Widgets.isGraphicStyle(root.style)
  readonly property bool isBarStyle: root.style === "bar"
  readonly property bool visibleValue: root.valueText.length > 0
  readonly property int primaryFontPx: {
    if (root.customFontPx > 0)
      return Math.max(1, Math.round(root.customFontPx * root.unit));
    if (root.hero)
      return Math.round(Style.font.displayLarge * 2.2);
    if (root.hasGraphic)
      return Math.round(Style.font.heading * 0.92);
    return Style.font.heading;
  }

  implicitWidth: root.isBarStyle ? barLayout.implicitWidth : contentRow.implicitWidth
  implicitHeight: root.isBarStyle ? barLayout.implicitHeight : contentRow.implicitHeight

  Column {
    id: barLayout
    visible: root.isBarStyle && root.visibleValue
    anchors.centerIn: parent
    spacing: Style.space(5)

    Item {
      width: barGraphic.width
      height: Math.max(barLabel.implicitHeight, barVal.implicitHeight)

      Text {
        id: barLabel
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        text: (root.labelText.length > 0 ? root.labelText : root.type).toUpperCase()
        textFormat: Text.PlainText
        font.family: root.uiFontFamily
        font.pixelSize: Style.font.caption
        font.bold: true
        color: Qt.rgba(1, 1, 1, 0.65)
      }

      Text {
        id: barVal
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        text: root.graphicMetricText
        textFormat: Text.PlainText
        font.family: root.uiFontFamily
        font.pixelSize: Math.max(Style.font.bodySmall, Math.round(root.primaryFontPx * 0.85))
        font.bold: true
        color: root.valueColor
      }
    }

    Bar {
      id: barGraphic
      barWidth: Math.round(156 * root.scaleFactor)
      barHeight: Math.max(6, Math.round(8 * root.scaleFactor))
      value: Math.max(0, root.percent)
      accent: root.graphicAccent
    }
  }

  Row {
    id: contentRow
    visible: !root.isBarStyle && root.visibleValue
    anchors.centerIn: parent
    spacing: root.hasGraphic ? Style.space(10) : 0

    Loader {
      id: graphicLoader
      visible: root.hasGraphic && root.visibleValue
      anchors.verticalCenter: parent.verticalCenter
      sourceComponent: {
        if (!root.hasGraphic || !root.visibleValue)
          return null;
        if (root.style === "gauge")
          return gaugeComponent;
        if (root.style === "pie")
          return pieComponent;
        if (root.style === "bars")
          return barsComponent;
        if (root.style === "sparkline")
          return sparkComponent;
        return null;
      }

      Component {
        id: gaugeComponent
        Gauge {
          size: Math.round(52 * root.scaleFactor)
          value: Math.max(0, root.percent)
          centerText: root.gaugeCenterText
          accent: root.graphicAccent
          textColor: root.valueColor
          fontFamily: root.uiFontFamily
        }
      }

      Component {
        id: pieComponent
        Pie {
          size: Math.round(48 * root.scaleFactor)
          value: Math.max(0, root.percent)
          accent: root.graphicAccent
        }
      }

      Component {
        id: barsComponent
        BarChart {
          chartWidth: Math.round(108 * root.scaleFactor)
          chartHeight: Math.round(34 * root.scaleFactor)
          values: root.seriesValues
          fixedPercentScale: root.fixedPercentSeries
          accent: root.graphicAccent
        }
      }

      Component {
        id: sparkComponent
        Sparkline {
          chartWidth: Math.round(108 * root.scaleFactor)
          chartHeight: Math.round(34 * root.scaleFactor)
          values: root.seriesValues
          fixedPercentScale: root.fixedPercentSeries
          accent: root.graphicAccent
        }
      }
    }

    Column {
      id: textColumn
      anchors.verticalCenter: parent.verticalCenter
      readonly property real contentWidth: Math.max(labelTextItem.visible ? labelTextItem.implicitWidth : 0, valueTextItem.visible ? valueTextItem.implicitWidth : 0)
      spacing: 2

      Text {
        id: labelTextItem
        width: textColumn.contentWidth
        horizontalAlignment: root.hasGraphic ? Text.AlignLeft : (root.align === "left" ? Text.AlignLeft : (root.align === "right" ? Text.AlignRight : Text.AlignHCenter))
        visible: (root.style !== "text" || root.labelText.length > 0) && root.visibleValue && (root.hasGraphic || root.labelText.length > 0)
        text: (root.labelText.length > 0 ? root.labelText : root.type).toUpperCase()
        textFormat: Text.PlainText
        font.family: root.uiFontFamily
        font.pixelSize: Style.font.caption
        font.bold: root.hasGraphic
        color: Qt.rgba(1, 1, 1, 0.60)
      }

      Text {
        id: valueTextItem
        width: textColumn.contentWidth
        horizontalAlignment: root.hasGraphic ? Text.AlignLeft : (root.align === "left" ? Text.AlignLeft : (root.align === "right" ? Text.AlignRight : Text.AlignHCenter))
        visible: root.visibleValue
        text: root.hasGraphic ? root.graphicMetricText : root.valueText
        textFormat: Text.PlainText
        font.family: root.uiFontFamily
        font.pixelSize: root.primaryFontPx
        font.weight: root.resolvedFontWeight
        color: root.valueColor
        style: root.style === "text" ? Text.Outline : Text.Normal
        styleColor: Qt.rgba(0, 0, 0, 0.28)
      }
    }
  }
}
