import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../graphics"
import "../../js/Widgets.js" as Widgets

// Renders a single lock-screen widget across text, card, gauge, pie,
// progress bar, vertical bar chart, and sparkline styles.
Item {
  id: root

  property var config: ({})
  property var stats: null
  property var lockConfig: null
  property real unit: 1

  readonly property string type: String(root.config && root.config.type || "text")
  readonly property string style: Widgets.effectiveStyle(root.type, root.config && root.config.style || "text")
  readonly property bool hero: String(root.config && root.config.size || "") === "hero"
  readonly property real customFontPx: Number(root.config && root.config.fontPx || 0)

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
      return Number(root.stats.load1 || 0).toFixed(2).replace(".", ",");
    return Math.round(Math.max(0, root.percent)) + "%";
  }

  readonly property string valueText: {
    if (!root.stats)
      return "";
    switch (root.type) {
    case "clock":
      if (!root.stats.now)
        return "";
      var withSeconds = root.lockConfig && root.lockConfig.clock && root.lockConfig.clock.seconds === true;
      return Qt.formatTime(root.stats.now, withSeconds ? "HH:mm:ss" : "HH:mm");
    case "date":
      if (!root.stats.now)
        return "";
      var days = ["dom", "seg", "ter", "qua", "qui", "sex", "sáb"];
      var months = ["jan", "fev", "mar", "abr", "mai", "jun", "jul", "ago", "set", "out", "nov", "dez"];
      return days[root.stats.now.getDay()] + ", " + root.stats.now.getDate() + " " + months[root.stats.now.getMonth()];
    case "weather":
      return String(root.stats.weatherText || "");
    case "cpu":
      return "CPU " + Math.round(root.stats.cpu || 0) + "%";
    case "memory":
      return "Mem " + Math.round(root.stats.memory || 0) + "%";
    case "disk":
      return "Disco " + Math.round(root.stats.disk || 0) + "%";
    case "battery":
      return root.stats.batteryPercent >= 0 ? "Bateria " + root.stats.batteryPercent + "%" : "";
    case "currency":
      return String(root.stats.currencyText || "");
    case "notifications":
      return Number(root.stats.notificationCount || 0) + " notificações";
    case "uptime":
      return "up " + String(root.stats.uptimeText || "");
    case "ip":
      return String(root.stats.ipAddress || "");
    case "hostname":
      return String(root.stats.hostname || "");
    case "load":
      return "Carga " + Number(root.stats.load1 || 0).toFixed(2).replace(".", ",");
    case "diskFree":
      return "Livre " + String(root.stats.diskFreeText || "");
    case "memoryUsed":
      return "Mem " + String(root.stats.memoryUsedText || "");
    case "network":
      return "↓ " + String(root.stats.netDownText || "0 B/s") + "  ↑ " + String(root.stats.netUpText || "0 B/s");
    default:
      return String(root.config && root.config.text || "");
    }
  }

  readonly property string graphicMetricText: {
    if (!root.stats)
      return "";
    switch (root.type) {
    case "cpu":
      return Math.round(root.stats.cpu || 0) + "%";
    case "memory":
      return Math.round(root.stats.memory || 0) + "%";
    case "memoryUsed":
      return String(root.stats.memoryUsedText || (Math.round(root.stats.memory || 0) + "%"));
    case "disk":
      return Math.round(root.stats.disk || 0) + "%";
    case "diskFree":
      return String(root.stats.diskFreeText || "");
    case "battery":
      return root.stats.batteryPercent >= 0 ? root.stats.batteryPercent + "%" : "";
    case "load":
      return Number(root.stats.load1 || 0).toFixed(2).replace(".", ",");
    case "network":
      return "↓ " + String(root.stats.netDownText || "0 B/s") + "  ↑ " + String(root.stats.netUpText || "0 B/s");
    default:
      return root.valueText;
    }
  }

  readonly property string labelText: {
    switch (root.type) {
    case "cpu":
      return "cpu";
    case "memory":
    case "memoryUsed":
      return "memória";
    case "disk":
    case "diskFree":
      return "disco";
    case "battery":
      return root.stats && root.stats.batteryDischarging ? "bateria" : "energia";
    case "weather":
      return "clima";
    case "currency":
      return "câmbio";
    case "notifications":
      return "bandeja";
    case "uptime":
      return "uptime";
    case "ip":
      return "ip";
    case "hostname":
      return "host";
    case "load":
      return "carga";
    case "network":
      return "rede";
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

  // Horizontal Progress Bar layout: label & value cleanly above the track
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
        font.family: Style.font.family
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
        font.family: Style.font.family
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

  // Standard row layout: optional graphic on the left + crisp label/value on the right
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
      spacing: 2

      Text {
        anchors.horizontalCenter: root.hasGraphic ? undefined : parent.horizontalCenter
        visible: (root.style !== "text" || root.labelText.length > 0) && root.visibleValue && (root.hasGraphic || root.labelText.length > 0)
        text: (root.labelText.length > 0 ? root.labelText : root.type).toUpperCase()
        textFormat: Text.PlainText
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
        font.bold: root.hasGraphic
        color: Qt.rgba(1, 1, 1, 0.60)
      }

      Text {
        anchors.horizontalCenter: root.hasGraphic ? undefined : parent.horizontalCenter
        visible: root.visibleValue
        text: root.hasGraphic ? root.graphicMetricText : root.valueText
        textFormat: Text.PlainText
        font.family: Style.font.family
        font.pixelSize: root.primaryFontPx
        font.bold: root.hero || root.style !== "text"
        color: root.valueColor
        style: root.style === "text" ? Text.Outline : Text.Normal
        styleColor: Qt.rgba(0, 0, 0, 0.38)
      }
    }
  }
}
