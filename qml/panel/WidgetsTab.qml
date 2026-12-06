import QtQuick
import QtQuick.Controls
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "../lock" as Lock
import "../../js/Presets.js" as Presets
import "../../js/StatsModel.js" as Model
import "../../js/Widgets.js" as Widgets

Column {
  id: root

  property var panelRoot: null
  property var strings: null
  property string zoneFilter: "all"
  property string selectedType: "cpu"
  property date liveNow: new Date()

  readonly property bool inputFocused: zoneDropdown.popupOpen || widgetColorPicker.inputFocused || currencyFromField.activeFocus || currencyToField.activeFocus

  readonly property var currentWidgets: root.panelRoot ? root.panelRoot.effectiveWidgets() : Presets.defaultWidgets()
  readonly property var selectedEntry: Widgets.find(root.currentWidgets, root.selectedType)
  readonly property bool selectedEnabled: Widgets.isEnabled(root.selectedEntry)
  readonly property string selectedZone: root.selectedEntry ? String(root.selectedEntry.zone || "bottom-center") : Widgets.defaultZone(root.selectedType)
  readonly property string selectedStyle: Widgets.effectiveStyle(root.selectedType, root.selectedEntry && root.selectedEntry.style ? String(root.selectedEntry.style) : "text")
  readonly property string selectedFormat: Widgets.effectiveFormat(root.selectedType, root.selectedEntry && root.selectedEntry.format ? String(root.selectedEntry.format) : "")
  readonly property int selectedFontPx: root.selectedEntry && root.selectedEntry.fontPx ? Number(root.selectedEntry.fontPx) : 0
  readonly property int selectedOrder: root.selectedEntry && root.selectedEntry.order !== undefined ? Number(root.selectedEntry.order) : 0
  readonly property bool selectedHero: !!(root.selectedEntry && String(root.selectedEntry.size || "") === "hero")
  readonly property string selectedColor: root.selectedEntry && root.selectedEntry.color ? String(root.selectedEntry.color) : ""
  readonly property var availableStyles: Widgets.supportedStyles(root.selectedType)
  readonly property var availableFormats: Widgets.supportedFormats(root.selectedType)

  readonly property var previewWidgetConfig: ({
    id: root.selectedType,
    type: root.selectedType,
    zone: root.selectedZone,
    style: root.selectedStyle,
    format: root.selectedFormat,
    order: root.selectedOrder,
    enabled: true,
    size: root.selectedHero ? "hero" : "",
    fontPx: root.selectedFontPx > 0 ? Math.min(48, root.selectedFontPx) : 0,
    color: root.selectedColor
  })

  readonly property string currencyPreviewFrom: root.panelRoot ? String(root.panelRoot.setting("currency", "from", "USD")).toUpperCase() : "USD"
  readonly property string currencyPreviewTo: root.panelRoot ? String(root.panelRoot.setting("currency", "to", "BRL")).toUpperCase() : "BRL"
  readonly property real currencyPreviewRate: {
    var pair = root.currencyPreviewFrom + "-" + root.currencyPreviewTo;
    var samples = {
      "USD-BRL": 5.70,
      "EUR-BRL": 6.18,
      "BTC-USD": 44176.55,
      "BTC-BRL": 251976.22,
      "BTC-EUR": 40820.10,
      "ETH-USD": 2350.40,
      "ETH-BRL": 13405.00,
      "SOL-USD": 58.84,
      "SOL-BRL": 335.60,
      "DOGE-USD": 0.1642,
      "XMR-USD": 258.13,
      "USD-BTC": 0.00002266
    };
    return samples[pair] !== undefined ? samples[pair] : (root.currencyPreviewFrom === root.currencyPreviewTo ? 1 : 5.18);
  }

  // Realistic sample telemetry so every style and format previews live inside the panel.
  readonly property var previewStats: ({
    now: root.liveNow,
    weatherText: "São Paulo: 22°C, 14 km/h",
    cpu: 42.3,
    memory: 58,
    disk: 64,
    batteryPercent: 84,
    batteryDischarging: true,
    load1: 0.68,
    load5: 0.54,
    load15: 0.49,
    loadPercent: 24,
    cpuCores: 8,
    currencyFrom: root.currencyPreviewFrom,
    currencyTo: root.currencyPreviewTo,
    currencyRate: root.currencyPreviewRate,
    currencyDate: "2026-12-06",
    currencyText: root.currencyPreviewFrom + "→" + root.currencyPreviewTo
      + "  " + Model.currencySymbol(root.currencyPreviewTo) + Model.formatRate(root.currencyPreviewRate)
      + "  (2026-12-06)",
    notificationCount: 2,
    uptimeSeconds: 13338,
    uptimeText: "3h 42m",
    ipAddress: "192.168.1.42",
    hostname: "omarchy",
    username: root.panelRoot && root.panelRoot.detectedUsername ? root.panelRoot.detectedUsername : "user",
    diskFreeText: "142 GiB",
    memTotalKb: 16777216,
    memAvailKb: 7025459,
    memoryUsedText: "9,3/16 GiB",
    netDown: 1468006,
    netUp: 245760,
    netDownText: "1,4 MiB/s",
    netUpText: "240 KiB/s",
    cpuHistory: [24, 31, 28, 36, 48, 40, 35, 52, 46, 38, 44, 42],
    memoryHistory: [52, 53, 54, 55, 57, 56, 58, 59, 57, 58, 59, 58],
    loadHistory: [14, 18, 22, 28, 25, 20, 19, 26, 30, 22, 24, 24],
    netHistory: [420, 680, 910, 540, 1280, 1640, 1120, 890, 1430, 1680]
  })

  readonly property var zoneGridModel: [
    { zone: "top-left", arrow: "↖" },
    { zone: "top-center", arrow: "↑" },
    { zone: "top-right", arrow: "↗" },
    { zone: "left", arrow: "←" },
    { zone: "belly", arrow: "◎" },
    { zone: "right", arrow: "→" },
    { zone: "bottom-left", arrow: "↙" },
    { zone: "bottom-center", arrow: "↓" },
    { zone: "bottom-right", arrow: "↘" }
  ]

  Timer {
    interval: 1000
    repeat: true
    running: root.visible && (!root.panelRoot || root.panelRoot.opened)
    onTriggered: root.liveNow = new Date()
  }

  function matchesFilter(enabled, zone) {
    switch (root.zoneFilter) {
    case "enabled": return enabled;
    case "top": return zone.indexOf("top") === 0;
    case "sides": return zone === "left" || zone === "right";
    case "bottom": return zone.indexOf("bottom") === 0 || zone === "belly";
    default: return true;
    }
  }

  function styleLabel(styleId) {
    return root.strings ? root.strings.t("widget.style." + styleId) : styleId;
  }

  function formatLabel(widgetType, formatId) {
    return root.strings ? root.strings.t("widget.fmt." + widgetType + "." + formatId) : formatId;
  }

  function zoneShortLabel(zoneId) {
    for (var i = 0; i < root.zoneGridModel.length; i++) {
      if (root.zoneGridModel[i].zone === zoneId)
        return root.zoneGridModel[i].arrow;
    }
    return "";
  }

  function zoneSummaryIcons(zoneId) {
    var icons = [];
    for (var i = 0; i < root.currentWidgets.length; i++) {
      var item = root.currentWidgets[i];
      if (!item || item.enabled === false)
        continue;
      if (String(item.zone || "bottom-center") === zoneId)
        icons.push(Widgets.widgetIcon(String(item.type || "")));
    }
    return icons.join(" ");
  }

  spacing: Style.space(8)

  // Live Widget Preview + Interactive 9-Zone Mini-Map
  Rectangle {
    id: previewStage
    width: parent.width
    radius: Style.cornerRadius
    clip: true
    color: Commons.Color.lock.background
    border.width: Math.max(1, Style.space(1))
    border.color: Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.16)
    implicitHeight: stageRow.implicitHeight + Style.space(18)

    Image {
      anchors.fill: parent
      fillMode: Image.PreserveAspectCrop
      opacity: 0.40
      asynchronous: true
      source: {
        if (!root.panelRoot)
          return "";
        if (root.panelRoot.vendorEnabled && root.panelRoot.vendorPreviewImagePath.length > 0)
          return Commons.Util.fileUrl(root.panelRoot.vendorPreviewImagePath);
        if (root.panelRoot.backgroundImagePath.length > 0)
          return Commons.Util.fileUrl(root.panelRoot.backgroundImagePath);
        return Commons.Util.fileUrl(root.panelRoot.stateHome + "/omarchy/current/background");
      }
    }

    Row {
      id: stageRow
      anchors {
        left: parent.left
        right: parent.right
        verticalCenter: parent.verticalCenter
        leftMargin: Style.space(10)
        rightMargin: Style.space(10)
      }
      spacing: Style.space(10)

      // Left: Live selected widget render
      Item {
        id: widgetPreviewBox
        width: Math.round((parent.width - Style.space(10)) * 0.54)
        height: Style.space(138)

        PlainText {
          anchors { left: parent.left; top: parent.top }
          font.pixelSize: Style.font.caption
          font.bold: true
          color: Qt.rgba(1, 1, 1, 0.70)
          text: (root.strings ? root.strings.t("widget." + root.selectedType) : root.selectedType).toUpperCase()
            + " · " + root.styleLabel(root.selectedStyle).toUpperCase()
            + " · " + root.formatLabel(root.selectedType, root.selectedFormat).toUpperCase()
            + (!root.selectedEnabled && root.strings ? " (" + root.strings.t("widgets.disabledTag") + ")" : "")
        }

        Lock.WidgetHost {
          anchors.centerIn: parent
          anchors.verticalCenterOffset: Style.space(6)
          opacity: root.selectedEnabled ? 1.0 : 0.48
          config: root.previewWidgetConfig
          stats: root.previewStats
          lockConfig: root.panelRoot ? root.panelRoot.cfg : null
          unit: 0.65
        }
      }

      // Right: Interactive 3x3 Lockscreen Zone Map
      Column {
        width: Math.max(0, parent.width - widgetPreviewBox.width - Style.space(10))
        anchors.verticalCenter: parent.verticalCenter
        spacing: Style.space(4)

        PlainText {
          width: parent.width
          font.pixelSize: Style.font.caption
          font.bold: true
          color: Qt.rgba(1, 1, 1, 0.70)
          text: root.strings ? root.strings.t("widgets.zoneMapHint") : ""
          elide: Text.ElideRight
        }

        Grid {
          id: zoneGrid
          width: parent.width
          columns: 3
          rowSpacing: Style.space(4)
          columnSpacing: Style.space(4)

          Repeater {
            model: root.zoneGridModel
            delegate: Rectangle {
              required property var modelData
              readonly property bool isSelectedZone: root.selectedZone === modelData.zone
              readonly property string icons: root.zoneSummaryIcons(modelData.zone)
              width: Math.floor((zoneGrid.width - Style.space(8)) / 3)
              height: Style.space(36)
              radius: Math.max(4, Style.cornerRadius - 2)
              color: isSelectedZone
                ? Style.selectedFillFor(Commons.Color.accent, Commons.Color.accent)
                : Qt.rgba(0, 0, 0, 0.42)
              border.width: isSelectedZone ? 2 : 1
              border.color: isSelectedZone
                ? Commons.Color.accent
                : Qt.rgba(1, 1, 1, icons.length > 0 ? 0.22 : 0.10)

              Column {
                anchors.centerIn: parent
                width: parent.width - Style.space(6)
                spacing: 1

                PlainText {
                  width: parent.width
                  horizontalAlignment: Text.AlignHCenter
                  font.pixelSize: Style.font.caption
                  font.bold: isSelectedZone
                  color: isSelectedZone ? Commons.Color.accent : Qt.rgba(1, 1, 1, 0.60)
                  text: modelData.arrow
                }

                PlainText {
                  width: parent.width
                  horizontalAlignment: Text.AlignHCenter
                  font.family: Style.font.family
                  font.pixelSize: Style.font.caption
                  color: "#ffffff"
                  elide: Text.ElideRight
                  text: icons.length > 0 ? icons : "·"
                }
              }

              MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                  if (root.panelRoot)
                    root.panelRoot.saveWidgets(Widgets.setZone(root.currentWidgets, root.selectedType, modelData.zone, Presets.defaultWidgets));
                }
              }
            }
          }
        }
      }
    }
  }

  // Selected Widget Inspector
  SectionCard {
    width: parent.width
    spacing: Style.space(8)

    // Header: Widget icon + title + hint + enabled toggle
    Row {
      width: parent.width
      spacing: Style.space(8)

      Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: Style.space(30)
        height: width
        radius: Style.cornerRadius
        color: root.selectedEnabled
          ? Style.selectedFillFor(Commons.Color.accent, Commons.Color.accent)
          : Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.08)
        border.width: 1
        border.color: root.selectedEnabled ? Commons.Color.accent : Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.16)

        PlainText {
          anchors.centerIn: parent
          font.family: Style.font.family
          font.pixelSize: Style.font.heading
          color: root.selectedEnabled ? Commons.Color.accent : Commons.Color.popups.text
          text: Widgets.widgetIcon(root.selectedType)
        }
      }

      Column {
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(0, parent.width - Style.space(30) - activeSwitch.width - Style.space(16))
        spacing: 1

        PlainText {
          width: parent.width
          font.bold: true
          text: root.strings ? root.strings.t("widget." + root.selectedType) : root.selectedType
          elide: Text.ElideRight
        }

        PlainText {
          width: parent.width
          font.pixelSize: Style.font.bodySmall
          color: Qt.darker(Commons.Color.popups.text, 1.35)
          text: root.strings ? root.strings.t("widget." + root.selectedType + ".hint") : ""
          elide: Text.ElideRight
        }
      }

      ToggleSwitch {
        id: activeSwitch
        anchors.verticalCenter: parent.verticalCenter
        checked: root.selectedEnabled
        interactive: true
        trackHeight: 20
        foreground: Commons.Color.popups.text
        accent: Commons.Color.accent
        onToggled: {
          if (root.panelRoot)
            root.panelRoot.saveWidgets(Widgets.setEnabled(root.currentWidgets, root.selectedType, !root.selectedEnabled, Presets.defaultWidgets));
        }
      }
    }

    PanelSeparator {
      width: parent.width
    }

    // Visual Style Selector (compatible styles for the selected widget)
    Column {
      width: parent.width
      spacing: Style.space(4)

      PlainText {
        font.pixelSize: Style.font.bodySmall
        font.bold: true
        text: root.strings ? root.strings.t("widgets.styleLabel") : ""
      }

      Flow {
        width: parent.width
        spacing: Style.space(6)

        Repeater {
          model: root.availableStyles
          delegate: Rectangle {
            required property string modelData
            readonly property bool active: root.selectedStyle === modelData
            height: Style.space(28)
            width: styleChipRow.implicitWidth + Style.space(16)
            radius: Style.cornerRadius
            color: active
              ? Style.selectedFillFor(Commons.Color.accent, Commons.Color.accent)
              : Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.06)
            border.width: active ? 2 : 1
            border.color: active
              ? Commons.Color.accent
              : Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.16)

            Row {
              id: styleChipRow
              anchors.centerIn: parent
              spacing: Style.space(5)

              PlainText {
                anchors.verticalCenter: parent.verticalCenter
                font.family: Style.font.family
                font.pixelSize: Style.font.bodySmall
                color: active ? Commons.Color.accent : Commons.Color.popups.text
                text: Widgets.styleIcon(modelData)
              }

              PlainText {
                anchors.verticalCenter: parent.verticalCenter
                font.pixelSize: Style.font.bodySmall
                font.bold: active
                color: active ? Commons.Color.accent : Commons.Color.popups.text
                text: root.styleLabel(modelData)
              }
            }

            MouseArea {
              anchors.fill: parent
              cursorShape: Qt.PointingHandCursor
              onClicked: {
                if (root.panelRoot)
                  root.panelRoot.saveWidgets(Widgets.setStyle(root.currentWidgets, root.selectedType, modelData, Presets.defaultWidgets));
              }
            }
          }
        }
      }
    }

    // Display Format Selector (per-widget value/layout format)
    Column {
      width: parent.width
      visible: root.availableFormats.length > 1
      spacing: Style.space(4)

      PlainText {
        font.pixelSize: Style.font.bodySmall
        font.bold: true
        text: root.strings ? root.strings.t("widgets.formatLabel") : ""
      }

      Flow {
        width: parent.width
        spacing: Style.space(6)

        Repeater {
          model: root.availableFormats
          delegate: Rectangle {
            required property string modelData
            readonly property bool active: root.selectedFormat === modelData
            height: Style.space(26)
            width: formatChipText.implicitWidth + Style.space(16)
            radius: Style.cornerRadius
            color: active
              ? Style.selectedFillFor(Commons.Color.accent, Commons.Color.accent)
              : Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.06)
            border.width: active ? 2 : 1
            border.color: active
              ? Commons.Color.accent
              : Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.16)

            PlainText {
              id: formatChipText
              anchors.centerIn: parent
              font.pixelSize: Style.font.bodySmall
              font.bold: active
              color: active ? Commons.Color.accent : Commons.Color.popups.text
              text: root.formatLabel(root.selectedType, modelData)
            }

            MouseArea {
              anchors.fill: parent
              cursorShape: Qt.PointingHandCursor
              onClicked: {
                if (root.panelRoot)
                  root.panelRoot.saveWidgets(Widgets.setFormat(root.currentWidgets, root.selectedType, modelData, Presets.defaultWidgets));
              }
            }
          }
        }
      }
    }

    // Zone, Font Size (Px), and Order
    Row {
      width: parent.width
      spacing: Style.space(8)

      Column {
        width: Math.max(0, parent.width - sizeCol.width - orderCol.width - Style.space(16))
        spacing: Style.space(3)

        PlainText {
          font.pixelSize: Style.font.bodySmall
          text: root.strings ? root.strings.t("widget.zone") : ""
        }

        Dropdown {
          id: zoneDropdown
          width: parent.width
          showLabel: false
          label: root.strings ? root.strings.t("widget.zone") : ""
          value: root.selectedZone
          options: root.panelRoot ? root.panelRoot.zoneOptions : []
          fontFamily: Style.font.family
          onChanged: function (next) {
            if (root.panelRoot)
              root.panelRoot.saveWidgets(Widgets.setZone(root.currentWidgets, root.selectedType, next, Presets.defaultWidgets));
          }
        }
      }

      Column {
        id: sizeCol
        width: 84
        spacing: Style.space(3)

        PlainText {
          font.pixelSize: Style.font.bodySmall
          text: root.strings ? root.strings.t("widgets.colSize") : ""
        }

        NumberField {
          width: parent.width
          fieldWidth: parent.width
          label: ""
          value: root.selectedFontPx
          from: 0
          to: 300
          stepSize: 2
          foreground: Commons.Color.popups.text
          accent: Commons.Color.accent
          onModified: function (next) {
            if (root.panelRoot)
              root.panelRoot.saveWidgets(Widgets.setFontPx(root.currentWidgets, root.selectedType, next, Presets.defaultWidgets));
          }
        }
      }

      Column {
        id: orderCol
        width: 76
        spacing: Style.space(3)

        PlainText {
          font.pixelSize: Style.font.bodySmall
          text: root.strings ? root.strings.t("widgets.order") : ""
        }

        NumberField {
          width: parent.width
          fieldWidth: parent.width
          label: ""
          value: root.selectedOrder
          from: 0
          to: 99
          stepSize: 1
          foreground: Commons.Color.popups.text
          accent: Commons.Color.accent
          onModified: function (next) {
            if (root.panelRoot)
              root.panelRoot.saveWidgets(Widgets.setOrder(root.currentWidgets, root.selectedType, next, Presets.defaultWidgets));
          }
        }
      }
    }

    // Contextual widget-specific options
    Toggle {
      width: parent.width
      visible: root.selectedType === "clock" && (root.selectedFormat === "24h" || root.selectedFormat === "12h")
      label: root.strings ? root.strings.t("clock.seconds") : ""
      checked: root.panelRoot ? root.panelRoot.secondsEnabled : false
      foreground: Commons.Color.popups.text
      accent: Commons.Color.accent
      onClicked: if (root.panelRoot) root.panelRoot.setValue("clock.seconds", !root.panelRoot.secondsEnabled)
    }

    Toggle {
      width: parent.width
      visible: root.selectedType === "clock" || root.selectedType === "date"
      label: root.strings ? root.strings.t("widgets.heroSize") : ""
      checked: root.selectedHero
      foreground: Commons.Color.popups.text
      accent: Commons.Color.accent
      onClicked: {
        if (root.panelRoot)
          root.panelRoot.saveWidgets(Widgets.setHero(root.currentWidgets, root.selectedType, !root.selectedHero, Presets.defaultWidgets));
      }
    }

    Column {
      width: parent.width
      visible: root.selectedType === "currency"
      spacing: Style.space(6)

      Row {
        width: parent.width
        spacing: Style.space(8)

        Column {
          width: (parent.width - Style.space(8)) / 2
          spacing: Style.space(3)

          PlainText {
            font.pixelSize: Style.font.bodySmall
            text: root.strings ? root.strings.t("widgets.currencyFrom") : ""
          }

          TextField {
            id: currencyFromField
            width: parent.width
            text: root.currencyPreviewFrom
            placeholderText: "USD / BTC"
            maximumLength: 8
            onEditingFinished: {
              var code = String(text || "").trim().toUpperCase();
              if (root.panelRoot && /^[A-Z0-9]{2,8}$/.test(code))
                root.panelRoot.setValue("currency.from", code);
            }
          }
        }

        Column {
          width: (parent.width - Style.space(8)) / 2
          spacing: Style.space(3)

          PlainText {
            font.pixelSize: Style.font.bodySmall
            text: root.strings ? root.strings.t("widgets.currencyTo") : ""
          }

          TextField {
            id: currencyToField
            width: parent.width
            text: root.currencyPreviewTo
            placeholderText: "BRL / USD"
            maximumLength: 8
            onEditingFinished: {
              var code = String(text || "").trim().toUpperCase();
              if (root.panelRoot && /^[A-Z0-9]{2,8}$/.test(code))
                root.panelRoot.setValue("currency.to", code);
            }
          }
        }
      }

      PlainText {
        font.pixelSize: Style.font.caption
        color: Qt.darker(Commons.Color.popups.text, 1.35)
        text: root.strings ? root.strings.t("widgets.currencyPresetsHint") : ""
      }

      Flow {
        width: parent.width
        spacing: Style.space(5)

        Repeater {
          model: [
            { from: "USD", to: "BRL" },
            { from: "EUR", to: "BRL" },
            { from: "BTC", to: "USD" },
            { from: "BTC", to: "BRL" },
            { from: "ETH", to: "USD" },
            { from: "SOL", to: "USD" },
            { from: "DOGE", to: "USD" },
            { from: "XMR", to: "USD" }
          ]
          delegate: Rectangle {
            required property var modelData
            readonly property bool activePair: root.currencyPreviewFrom === modelData.from && root.currencyPreviewTo === modelData.to
            height: Style.space(24)
            width: pairChipText.implicitWidth + Style.space(12)
            radius: Style.cornerRadius
            color: activePair
              ? Style.selectedFillFor(Commons.Color.accent, Commons.Color.accent)
              : Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.06)
            border.width: activePair ? 2 : 1
            border.color: activePair
              ? Commons.Color.accent
              : Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.16)

            PlainText {
              id: pairChipText
              anchors.centerIn: parent
              font.pixelSize: Style.font.caption
              font.bold: activePair
              color: activePair ? Commons.Color.accent : Commons.Color.popups.text
              text: modelData.from + "→" + modelData.to
            }

            MouseArea {
              anchors.fill: parent
              cursorShape: Qt.PointingHandCursor
              onClicked: {
                if (root.panelRoot) {
                  root.panelRoot.setValue("currency.from", modelData.from);
                  root.panelRoot.setValue("currency.to", modelData.to);
                }
              }
            }
          }
        }
      }
    }

    // Color swatches + hex input
    Column {
      width: parent.width
      spacing: Style.space(4)

      Row {
        width: parent.width
        spacing: Style.space(6)

        PlainText {
          anchors.verticalCenter: parent.verticalCenter
          width: Math.max(0, parent.width - presetSwatches.width - Style.space(6))
          font.pixelSize: Style.font.bodySmall
          text: root.strings ? root.strings.t("widget.color") : ""
        }

        Row {
          id: presetSwatches
          anchors.verticalCenter: parent.verticalCenter
          spacing: Style.space(5)

          Repeater {
            model: root.panelRoot ? root.panelRoot.colorOptions : []
            delegate: Rectangle {
              required property var modelData
              readonly property bool selected: root.selectedColor.toLowerCase() === String(modelData.value || "").toLowerCase()
              width: Style.space(16)
              height: width
              radius: width / 2
              color: modelData.value.length > 0 ? modelData.value : "transparent"
              border.width: selected ? 2 : 1
              border.color: selected
                ? Commons.Color.accent
                : Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.35)

              PlainText {
                anchors.centerIn: parent
                visible: modelData.value.length === 0
                font.pixelSize: Style.space(10)
                text: "×"
              }

              MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                  if (root.panelRoot)
                    root.panelRoot.saveWidgets(Widgets.setColor(root.currentWidgets, root.selectedType, modelData.value, Presets.defaultWidgets));
                }
              }
            }
          }
        }
      }

      ColorPickerRow {
        id: widgetColorPicker
        width: parent.width
        label: root.strings ? root.strings.t("widgets.customHex") : ""
        value: root.selectedColor
        placeholderText: "#ffffff"
        onEdited: function (nextValue) {
          if (root.panelRoot)
            root.panelRoot.saveWidgets(Widgets.setColor(root.currentWidgets, root.selectedType, nextValue, Presets.defaultWidgets));
        }
      }
    }
  }

  // Filter Bar + Widget Catalog List
  SectionCard {
    width: parent.width
    spacing: Style.space(6)

    Row {
      width: parent.width
      spacing: Style.space(8)

      ButtonGroup {
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(0, parent.width - resetBtn.width - Style.space(8))
        spacing: Style.spacing.xs
        fontSize: Style.font.bodySmall
        options: [
          { value: "all", label: root.strings ? root.strings.t("widgets.filterAll") : "" },
          { value: "enabled", label: root.strings ? root.strings.t("widgets.filterEnabled") : "" },
          { value: "top", label: root.strings ? root.strings.t("widgets.filterTop") : "" },
          { value: "sides", label: root.strings ? root.strings.t("widgets.filterSides") : "" },
          { value: "bottom", label: root.strings ? root.strings.t("widgets.filterBottom") : "" }
        ]
        value: root.zoneFilter
        onChanged: function (next) { root.zoneFilter = next; }
      }

      Button {
        id: resetBtn
        anchors.verticalCenter: parent.verticalCenter
        iconText: "󰑐"
        text: root.strings ? root.strings.t("widgets.resetShort") : ""
        fontFamily: Style.font.family
        fontSize: Style.font.bodySmall
        foreground: Commons.Color.popups.text
        bordered: true
        focusable: true
        onClicked: if (root.panelRoot) root.panelRoot.resetWidgets()
      }
    }

    PanelSeparator {
      width: parent.width
    }

    Repeater {
      model: root.panelRoot ? root.panelRoot.widgetTypes : []
      delegate: Rectangle {
        id: widgetCard
        required property string modelData

        readonly property string widgetType: modelData
        readonly property var entry: Widgets.find(root.currentWidgets, widgetType)
        readonly property bool enabled: Widgets.isEnabled(entry)
        readonly property string zone: entry ? String(entry.zone || "bottom-center") : Widgets.defaultZone(widgetType)
        readonly property string style: Widgets.effectiveStyle(widgetType, entry && entry.style ? String(entry.style) : "text")
        readonly property string format: Widgets.effectiveFormat(widgetType, entry && entry.format ? String(entry.format) : "")
        readonly property bool hasCustomFormat: format !== Widgets.defaultFormat(widgetType)
        readonly property string colorValue: entry && entry.color ? String(entry.color) : ""
        readonly property bool selected: root.selectedType === widgetType

        visible: root.matchesFilter(widgetCard.enabled, widgetCard.zone)
        width: parent.width
        height: rowInner.implicitHeight + Style.space(10)
        radius: Style.cornerRadius
        color: selected
          ? Style.selectedFillFor(Commons.Color.accent, Commons.Color.accent)
          : Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, widgetCard.enabled ? 0.04 : 0.015)
        border.width: selected ? 2 : 1
        border.color: selected
          ? Commons.Color.accent
          : Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, widgetCard.enabled ? 0.12 : 0.06)

        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          onClicked: root.selectedType = widgetCard.widgetType
        }

        Row {
          id: rowInner
          anchors {
            left: parent.left
            right: parent.right
            verticalCenter: parent.verticalCenter
            leftMargin: Style.space(8)
            rightMargin: Style.space(8)
          }
          spacing: Style.space(8)

          ToggleSwitch {
            id: rowToggle
            anchors.verticalCenter: parent.verticalCenter
            checked: widgetCard.enabled
            interactive: true
            trackHeight: 18
            foreground: Commons.Color.popups.text
            accent: Commons.Color.accent
            onToggled: {
              root.selectedType = widgetCard.widgetType;
              if (root.panelRoot)
                root.panelRoot.saveWidgets(Widgets.setEnabled(root.currentWidgets, widgetCard.widgetType, !widgetCard.enabled, Presets.defaultWidgets));
            }
          }

          PlainText {
            anchors.verticalCenter: parent.verticalCenter
            font.family: Style.font.family
            font.pixelSize: Style.font.heading
            color: widgetCard.enabled ? (widgetCard.selected ? Commons.Color.accent : Commons.Color.popups.text) : Qt.darker(Commons.Color.popups.text, 1.8)
            text: Widgets.widgetIcon(widgetCard.widgetType)
          }

          Column {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(0, parent.width - rowToggle.width - Style.space(22) - badgesRow.width - Style.space(24))
            spacing: 0

            PlainText {
              width: parent.width
              font.bold: widgetCard.selected || widgetCard.enabled
              color: widgetCard.enabled ? Commons.Color.popups.text : Qt.darker(Commons.Color.popups.text, 1.8)
              text: root.strings ? root.strings.t("widget." + widgetCard.widgetType) : widgetCard.widgetType
              elide: Text.ElideRight
            }

            PlainText {
              width: parent.width
              font.pixelSize: Style.font.caption
              color: Qt.darker(Commons.Color.popups.text, widgetCard.enabled ? 1.35 : 1.9)
              text: root.strings ? root.strings.t("widget." + widgetCard.widgetType + ".hint") : ""
              elide: Text.ElideRight
            }
          }

          Row {
            id: badgesRow
            anchors.verticalCenter: parent.verticalCenter
            spacing: Style.space(6)

            Rectangle {
              anchors.verticalCenter: parent.verticalCenter
              visible: widgetCard.hasCustomFormat
              height: Style.space(20)
              width: formatBadgeText.implicitWidth + Style.space(10)
              radius: Style.cornerRadius
              color: Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.06)

              PlainText {
                id: formatBadgeText
                anchors.centerIn: parent
                font.pixelSize: Style.font.caption
                color: widgetCard.enabled ? Commons.Color.popups.text : Qt.darker(Commons.Color.popups.text, 1.6)
                text: root.formatLabel(widgetCard.widgetType, widgetCard.format)
              }
            }

            Rectangle {
              anchors.verticalCenter: parent.verticalCenter
              height: Style.space(20)
              width: styleBadgeRow.implicitWidth + Style.space(10)
              radius: Style.cornerRadius
              color: Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.08)

              Row {
                id: styleBadgeRow
                anchors.centerIn: parent
                spacing: Style.space(4)

                PlainText {
                  anchors.verticalCenter: parent.verticalCenter
                  font.family: Style.font.family
                  font.pixelSize: Style.font.caption
                  color: widgetCard.enabled ? Commons.Color.accent : Qt.darker(Commons.Color.popups.text, 1.6)
                  text: Widgets.styleIcon(widgetCard.style)
                }

                PlainText {
                  anchors.verticalCenter: parent.verticalCenter
                  font.pixelSize: Style.font.caption
                  color: widgetCard.enabled ? Commons.Color.popups.text : Qt.darker(Commons.Color.popups.text, 1.6)
                  text: root.styleLabel(widgetCard.style)
                }
              }
            }

            Rectangle {
              anchors.verticalCenter: parent.verticalCenter
              height: Style.space(20)
              width: zoneBadgeText.implicitWidth + Style.space(10)
              radius: Style.cornerRadius
              color: Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.06)

              PlainText {
                id: zoneBadgeText
                anchors.centerIn: parent
                font.pixelSize: Style.font.caption
                color: widgetCard.enabled ? Commons.Color.popups.text : Qt.darker(Commons.Color.popups.text, 1.6)
                text: root.zoneShortLabel(widgetCard.zone)
              }
            }

            Rectangle {
              anchors.verticalCenter: parent.verticalCenter
              width: Style.space(10)
              height: width
              radius: width / 2
              visible: widgetCard.colorValue.length > 0
              color: widgetCard.colorValue.length > 0 ? widgetCard.colorValue : Commons.Color.foreground
              border.width: 1
              border.color: Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.35)
            }
          }
        }
      }
    }
  }
}
