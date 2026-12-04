import QtQuick
import qs.Commons
import "graphics"
import "StatsModel.js" as Model

// One widget component for every info type. `config.type` decides the value,
// `config.style` decides how it is drawn, and `config.size` controls emphasis.
Item {
  id: root

  // Plugin-owned i18n (en.json + pt-BR.json); follows the shell language.
  Commons.Translations {
    id: strings
    directory: Qt.resolvedUrl("i18n")
  }

  property var config: ({})
  property var stats: null
  property var lockConfig: null
  property real unit: 1

  readonly property string type: String(root.config && root.config.type || "text")
  readonly property string style: String(root.config && root.config.style || "text")
  readonly property bool hero: String(root.config && root.config.size || "") === "hero"

  // qy-* presets can request the exact upstream font size in 768p pixels.
  readonly property real customFontPx: Number(root.config && root.config.fontPx || 0)

  // Presets can set `color` on a widget to borrow a theme's accent. Anything
  // missing or invalid falls back to plain white, so existing models don't move.
  readonly property color valueColor: {
    var raw = root.config && root.config.color ? String(root.config.color) : "";
    return raw.length > 0 ? Qt.color(raw) : "#ffffff";
  }

  readonly property bool percentWidget: root.type === "cpu" || root.type === "memory" || root.type === "disk" || root.type === "battery"

  readonly property real percent: {
    if (!root.stats)
      return -1;
    switch (root.type) {
    case "cpu":
      return root.stats.cpu;
    case "memory":
      return root.stats.memory;
    case "disk":
      return root.stats.disk;
    case "battery":
      return root.stats.batteryPercent;
    default:
      return -1;
    }
  }

  readonly property string valueText: {
    if (!root.stats)
      return "";
    switch (root.type) {
    case "clock":
      var withSeconds = root.lockConfig && root.lockConfig.clock.seconds === true;
      return Qt.formatTime(root.stats.now, withSeconds ? "HH:mm:ss" : "HH:mm");
    case "date":
      // Localized weekday/month names + locale-aware format; no hardcoded
      // pt-BR abbreviations.
      return Qt.formatDate(root.stats.now, strings.t("widget.dateFormat", "ddd, d MMM"));
    case "weather":
      return root.stats.weatherText;
    case "cpu":
      return "CPU " + Math.round(root.stats.cpu) + "%";
    case "memory":
      return "Mem " + Math.round(root.stats.memory) + "%";
    case "disk":
      return strings.t("widget.disk", "Disk") + " " + Math.round(root.stats.disk) + "%";
    case "battery":
      return root.stats.batteryPercent >= 0 ? strings.t("widget.battery", "Battery") + " " + root.stats.batteryPercent + "%" : "";
    case "currency":
      return root.stats.currencyText;
    case "notifications":
      return root.stats.notificationCount + " " + strings.t("value.notifications", strings.t("widget.notifications", "notifications").toLowerCase());
    case "uptime":
      return strings.t("value.uptimePrefix", "up") + " " + root.stats.uptimeText;
    case "ip":
      return root.stats.ipAddress;
    case "hostname":
      return root.stats.hostname;
    case "load":
      return strings.t("widget.load", "Load") + " " + Commons.I18n.formatNumber(Number(root.stats.load1 || 0), 2);
    case "diskFree":
      return strings.t("value.free", "Free") + " " + root.stats.diskFreeText;
    case "memoryUsed":
      return strings.t("value.memUsedPrefix", "Mem") + " " + root.stats.memoryUsedText;
    case "network":
      return "↓ " + root.stats.netDownText + "  ↑ " + root.stats.netUpText;
    default:
      return String(root.config && root.config.text || "");
    }
  }

  readonly property string labelText: {
    // Localized; keys live in i18n/*.json. Fallbacks preserve the original
    // strings if a catalog is missing a key.
    switch (root.type) {
    case "weather":
      return strings.t("label.weather", "clima");
    case "currency":
      return strings.t("label.currency", "câmbio");
    case "notifications":
      return strings.t("label.notifications", "bandeja");
    case "uptime":
      return strings.t("label.system", "sistema");
    case "ip":
      return strings.t("label.network", "rede");
    case "hostname":
      return strings.t("label.system", "sistema");
    case "load":
      return strings.t("label.system", "sistema");
    case "diskFree":
      return strings.t("label.disk", "disco");
    case "memoryUsed":
      return strings.t("label.memory", "memória");
    case "network":
      return strings.t("label.network", "rede");
    default:
      return "";
    }
  }

  readonly property bool hasGraphic: root.style === "gauge" || root.style === "pie" || root.style === "bar" || root.style === "sparkline"
  readonly property bool visibleValue: root.valueText.length > 0

  implicitWidth: Math.max(root.hasGraphic ? 150 : 0, textColumn.implicitWidth)
  implicitHeight: Math.max(root.hasGraphic ? 52 : 0, textColumn.implicitHeight)

  Row {
    id: row
    anchors.centerIn: parent
    spacing: Style.space(1)

    Loader {
      id: graphicLoader
      anchors.verticalCenter: parent.verticalCenter
      sourceComponent: {
        if (!root.hasGraphic || !root.visibleValue)
          return null;
        if (root.style === "gauge")
          return gaugeComponent;
        if (root.style === "pie")
          return pieComponent;
        if (root.style === "sparkline")
          return sparkComponent;
        return barComponent;
      }

      Component {
        id: gaugeComponent
        Gauge {
          value: Math.max(0, root.percent)
          accent: root.valueColor
        }
      }

      Component {
        id: pieComponent
        Pie {
          value: Math.max(0, root.percent)
          accent: root.valueColor
        }
      }

      Component {
        id: barComponent
        Item {
          width: 106
          height: 30
          Bar {
            anchors {
              left: parent.left
              right: parent.right
              top: parent.top
            }
            value: Math.max(0, root.percent)
            accent: root.valueColor
          }
          Text {
            anchors {
              left: parent.left
              bottom: parent.bottom
            }
            text: root.valueText
            textFormat: Text.PlainText
            font.family: Style.font.family
            font.pixelSize: Style.font.caption
            color: Qt.rgba(1, 1, 1, 0.78)
          }
        }
      }

      Component {
        id: sparkComponent
        Sparkline {
          width: 106
          values: root.stats ? root.stats.cpuHistory : []
          accent: root.valueColor
        }
      }
    }

    Column {
      id: textColumn
      anchors.verticalCenter: parent.verticalCenter
      spacing: 2

      Text {
        anchors.horizontalCenter: parent.horizontalCenter
        visible: root.labelText.length > 0 && root.visibleValue
        text: root.labelText.toUpperCase()
        textFormat: Text.PlainText
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
        color: Qt.rgba(1, 1, 1, 0.55)
      }

      Text {
        anchors.horizontalCenter: parent.horizontalCenter
        visible: root.visibleValue && root.style !== "bar"
        text: root.valueText
        textFormat: Text.PlainText
        font.family: Style.font.family
        font.pixelSize: {
          if (root.customFontPx > 0)
            return Math.max(1, Math.round(root.customFontPx * root.unit));
          return root.hero ? Math.round(Style.font.displayLarge * 2.2) : (root.style === "text" ? Style.font.heading : Math.round(Style.font.heading * 0.9));
        }
        font.bold: root.hero || root.style !== "text"
        color: root.valueColor
        style: Text.Outline
        styleColor: Qt.rgba(0, 0, 0, 0.38)
      }
    }
  }
}
