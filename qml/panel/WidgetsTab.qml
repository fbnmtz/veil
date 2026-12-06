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
  property string activeQuadrant: ""
  property string selectedId: ""
  property bool addMenuOpen: false
  property date liveNow: new Date()

  readonly property bool inputFocused: (zoneDropdown && zoneDropdown.popupOpen) || (widgetColorPicker && widgetColorPicker.inputFocused) || (currencyFromField && currencyFromField.activeFocus) || (currencyToField && currencyToField.activeFocus) || (weatherCityField && weatherCityField.activeFocus) || (widgetLabelField && widgetLabelField.activeFocus) || (tzOffsetField && tzOffsetField.activeFocus)

  readonly property var currentWidgets: root.panelRoot ? root.panelRoot.effectiveWidgets() : Presets.defaultWidgets()
  readonly property var zoneWidgets: root.activeQuadrant.length > 0 ? Widgets.widgetsInZone(root.currentWidgets, root.activeQuadrant) : []
  readonly property var selectedEntry: root.selectedId.length > 0 ? Widgets.find(root.currentWidgets, root.selectedId) : null
  readonly property string selectedType: root.selectedEntry ? String(root.selectedEntry.type || "") : ""
  readonly property bool selectedEnabled: Widgets.isEnabled(root.selectedEntry)
  readonly property string selectedZone: root.selectedEntry ? String(root.selectedEntry.zone || "bottom-center") : (root.activeQuadrant.length > 0 ? root.activeQuadrant : "bottom-center")
  readonly property string selectedStyle: root.selectedType.length > 0 ? Widgets.effectiveStyle(root.selectedType, root.selectedEntry && root.selectedEntry.style ? String(root.selectedEntry.style) : "text") : "text"
  readonly property string selectedFormat: root.selectedType.length > 0 ? Widgets.effectiveFormat(root.selectedType, root.selectedEntry && root.selectedEntry.format ? String(root.selectedEntry.format) : "") : "default"
  readonly property int selectedFontPx: root.selectedEntry && root.selectedEntry.fontPx ? Number(root.selectedEntry.fontPx) : 0
  readonly property int selectedOrder: root.selectedEntry && root.selectedEntry.order !== undefined ? Number(root.selectedEntry.order) : 0
  readonly property bool selectedHero: !!(root.selectedEntry && String(root.selectedEntry.size || "") === "hero")
  readonly property string selectedColor: root.selectedEntry && root.selectedEntry.color ? String(root.selectedEntry.color) : ""
  readonly property string selectedLabel: root.selectedEntry && root.selectedEntry.label ? String(root.selectedEntry.label) : ""
  readonly property string selectedCity: root.selectedEntry && root.selectedEntry.city ? String(root.selectedEntry.city) : ""
  readonly property string selectedTzOffset: root.selectedEntry && root.selectedEntry.tzOffset !== undefined && root.selectedEntry.tzOffset !== null ? String(root.selectedEntry.tzOffset) : ""
  readonly property var availableStyles: root.selectedType.length > 0 ? Widgets.supportedStyles(root.selectedType) : []
  readonly property var availableFormats: root.selectedType.length > 0 ? Widgets.supportedFormats(root.selectedType) : []
  readonly property var addableWidgetTypes: root.panelRoot ? root.panelRoot.widgetTypes : []

  readonly property string defaultCurrencyFrom: root.panelRoot ? String(root.panelRoot.setting("currency", "from", "USD")).toUpperCase() : "USD"
  readonly property string defaultCurrencyTo: root.panelRoot ? String(root.panelRoot.setting("currency", "to", "BRL")).toUpperCase() : "BRL"
  readonly property string currencyPreviewFrom: root.selectedEntry && root.selectedEntry.from ? String(root.selectedEntry.from).toUpperCase() : root.defaultCurrencyFrom
  readonly property string currencyPreviewTo: root.selectedEntry && root.selectedEntry.to ? String(root.selectedEntry.to).toUpperCase() : root.defaultCurrencyTo

  readonly property var previewWidgetConfig: ({
    id: root.selectedId || "clock",
    type: root.selectedType || "clock",
    zone: root.selectedZone,
    style: root.selectedStyle,
    format: root.selectedFormat,
    order: root.selectedOrder,
    enabled: true,
    size: root.selectedHero ? "hero" : "",
    fontPx: root.selectedFontPx > 0 ? Math.min(48, root.selectedFontPx) : 0,
    color: root.selectedColor,
    label: root.selectedLabel,
    city: root.selectedCity,
    from: root.selectedEntry && root.selectedEntry.from ? String(root.selectedEntry.from).toUpperCase() : "",
    to: root.selectedEntry && root.selectedEntry.to ? String(root.selectedEntry.to).toUpperCase() : "",
    tzOffset: root.selectedTzOffset.length > 0 ? Number(root.selectedTzOffset) : null
  })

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

  // Sample telemetry so every widget instance previews live with its own settings.
  readonly property var previewStats: {
    var pairKey = root.currencyPreviewFrom + "-" + root.currencyPreviewTo;
    var curText = root.currencyPreviewFrom + "→" + root.currencyPreviewTo
      + "  " + Model.currencySymbol(root.currencyPreviewTo) + Model.formatRate(root.currencyPreviewRate)
      + "  (2026-12-06)";
    var curMap = {};
    curMap[pairKey] = {
      from: root.currencyPreviewFrom,
      to: root.currencyPreviewTo,
      rate: root.currencyPreviewRate,
      date: "2026-12-06",
      text: curText
    };
    var wMap = { "": "São Paulo: 22°C, 14 km/h" };
    if (root.selectedCity.length > 0)
      wMap[root.selectedCity.toLowerCase()] = root.selectedCity + ": 22°C, 14 km/h";
    return {
      now: root.liveNow,
      weatherText: "São Paulo: 22°C, 14 km/h",
      weatherByCity: wMap,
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
      currencyText: curText,
      currencyByPair: curMap,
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
    };
  }

  readonly property var zoneGridModel: [
    { zone: "top-left", arrow: "↖", key: "zone.topLeft" },
    { zone: "top-center", arrow: "↑", key: "zone.topCenter" },
    { zone: "top-right", arrow: "↗", key: "zone.topRight" },
    { zone: "left", arrow: "←", key: "zone.left" },
    { zone: "belly", arrow: "◎", key: "zone.belly" },
    { zone: "right", arrow: "→", key: "zone.right" },
    { zone: "bottom-left", arrow: "↙", key: "zone.bottomLeft" },
    { zone: "bottom-center", arrow: "↓", key: "zone.bottomCenter" },
    { zone: "bottom-right", arrow: "↘", key: "zone.bottomRight" }
  ]

  Timer {
    interval: 1000
    repeat: true
    running: root.visible && (!root.panelRoot || root.panelRoot.opened)
    onTriggered: root.liveNow = new Date()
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

  function zoneDisplayLabel(zoneId) {
    for (var i = 0; i < root.zoneGridModel.length; i++) {
      if (root.zoneGridModel[i].zone === zoneId)
        return root.zoneGridModel[i].arrow + "  " + (root.strings ? root.strings.t(root.zoneGridModel[i].key) : zoneId);
    }
    return zoneId;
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

  function typeCount(wType) {
    var n = 0;
    for (var i = 0; i < root.currentWidgets.length; i++) {
      if (root.currentWidgets[i] && String(root.currentWidgets[i].type || "") === wType)
        n++;
    }
    return n;
  }

  function tileCaption(entry) {
    if (!entry)
      return "";
    if (entry.label && String(entry.label).trim().length > 0)
      return String(entry.label).trim();
    var t = String(entry.type || "");
    if (t === "weather" && entry.city && String(entry.city).trim().length > 0)
      return String(entry.city).trim();
    if (t === "currency") {
      var f = String(entry.from || root.defaultCurrencyFrom).toUpperCase();
      var to = String(entry.to || root.defaultCurrencyTo).toUpperCase();
      return f + "→" + to;
    }
    if ((t === "clock" || t === "date") && entry.tzOffset !== undefined && entry.tzOffset !== null && entry.tzOffset !== "") {
      var off = Number(entry.tzOffset);
      if (isFinite(off))
        return "UTC" + (off >= 0 ? "+" : "") + off;
    }
    return root.strings ? root.strings.t("widget." + t) : t;
  }

  spacing: Style.space(8)

  // Always visible: Live Widget Preview + Interactive 9-Quadrant Map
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
      sourceSize.width: previewStage.width > 0 ? Math.min(1024, Math.round(previewStage.width * 2)) : 640
      sourceSize.height: previewStage.height > 0 ? Math.min(1024, Math.round(previewStage.height * 2)) : 320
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

      // Left: Live selected widget render (or select cue)
      Item {
        id: widgetPreviewBox
        width: Math.round((parent.width - Style.space(10)) * 0.54)
        height: Style.space(138)

        PlainText {
          anchors { left: parent.left; top: parent.top; right: parent.right }
          visible: root.selectedType.length > 0 && !!root.selectedEntry
          font.pixelSize: Style.font.caption
          font.bold: true
          color: Qt.rgba(1, 1, 1, 0.72)
          elide: Text.ElideRight
          text: root.selectedType.length > 0 && root.selectedEntry
            ? ((root.selectedLabel.length > 0 ? root.selectedLabel : (root.strings ? root.strings.t("widget." + root.selectedType) : root.selectedType)).toUpperCase()
              + " · " + root.styleLabel(root.selectedStyle).toUpperCase()
              + " · " + root.formatLabel(root.selectedType, root.selectedFormat).toUpperCase()
              + (!root.selectedEnabled && root.strings ? " (" + root.strings.t("widgets.disabledTag") + ")" : ""))
            : ""
        }

        Lock.WidgetHost {
          anchors.centerIn: parent
          anchors.verticalCenterOffset: Style.space(6)
          visible: root.selectedType.length > 0 && !!root.selectedEntry
          opacity: root.selectedEnabled ? 1.0 : 0.48
          config: root.previewWidgetConfig
          stats: root.previewStats
          strings: root.strings
          lockConfig: root.panelRoot ? root.panelRoot.cfg : null
          unit: 0.65
        }

        Column {
          anchors.centerIn: parent
          width: parent.width - Style.space(16)
          visible: root.selectedType.length === 0 || !root.selectedEntry
          spacing: Style.space(4)

          PlainText {
            anchors.horizontalCenter: parent.horizontalCenter
            font.family: Style.font.family
            font.pixelSize: Math.round(Style.font.heading * 1.4)
            color: Qt.rgba(1, 1, 1, 0.45)
            text: root.activeQuadrant.length > 0 ? root.zoneShortLabel(root.activeQuadrant) : "󰓚"
          }

          PlainText {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            font.pixelSize: Style.font.bodySmall
            color: Qt.rgba(1, 1, 1, 0.68)
            text: root.activeQuadrant.length > 0
              ? (root.strings ? root.strings.t("widgets.iconSelectHint") : "")
              : (root.strings ? root.strings.t("widgets.selectHint") : "")
          }
        }
      }

      // Right: Interactive 3x3 Quadrant Map + Reset shortcut
      Column {
        width: Math.max(0, parent.width - widgetPreviewBox.width - Style.space(10))
        anchors.verticalCenter: parent.verticalCenter
        spacing: Style.space(4)

        Row {
          width: parent.width
          spacing: Style.space(4)

          PlainText {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(0, parent.width - resetInlineBtn.width - Style.space(4))
            font.pixelSize: Style.font.caption
            font.bold: true
            color: Qt.rgba(1, 1, 1, 0.72)
            text: root.strings ? root.strings.t("widgets.zoneMapHint") : ""
            elide: Text.ElideRight
          }

          Rectangle {
            id: resetInlineBtn
            anchors.verticalCenter: parent.verticalCenter
            width: resetInlineRow.implicitWidth + Style.space(10)
            height: Style.space(20)
            radius: Math.max(4, Style.cornerRadius - 2)
            color: Qt.rgba(0, 0, 0, 0.42)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.16)

            Row {
              id: resetInlineRow
              anchors.centerIn: parent
              spacing: Style.space(3)

              PlainText {
                anchors.verticalCenter: parent.verticalCenter
                font.family: Style.font.family
                font.pixelSize: Style.font.caption
                color: Qt.rgba(1, 1, 1, 0.85)
                text: "󰑐"
              }

              PlainText {
                anchors.verticalCenter: parent.verticalCenter
                font.pixelSize: Style.font.caption
                color: Qt.rgba(1, 1, 1, 0.85)
                text: root.strings ? root.strings.t("widgets.resetShort") : ""
              }
            }

            MouseArea {
              anchors.fill: parent
              cursorShape: Qt.PointingHandCursor
              onClicked: {
                if (root.panelRoot)
                  root.panelRoot.resetWidgets();
                root.selectedId = "";
                root.addMenuOpen = false;
              }
            }
          }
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
              readonly property bool isSelectedZone: root.activeQuadrant === modelData.zone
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
                  root.activeQuadrant = modelData.zone;
                  root.selectedId = "";
                  root.addMenuOpen = false;
                }
              }
            }
          }
        }
      }
    }
  }

  // Shown only after clicking one of the 9 quadrants: icon strip of added widget instances + "+" button
  SectionCard {
    width: parent.width
    visible: root.activeQuadrant.length > 0
    spacing: Style.space(8)

    Row {
      width: parent.width
      spacing: Style.space(8)

      PlainText {
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(0, parent.width - addWidgetBtn.width - Style.space(8))
        font.bold: true
        text: root.activeQuadrant.length > 0 ? root.zoneDisplayLabel(root.activeQuadrant) : ""
        elide: Text.ElideRight
      }

      Rectangle {
        id: addWidgetBtn
        anchors.verticalCenter: parent.verticalCenter
        width: addBtnRow.implicitWidth + Style.space(14)
        height: Style.space(28)
        radius: Style.cornerRadius
        color: root.addMenuOpen
          ? Style.selectedFillFor(Commons.Color.accent, Commons.Color.accent)
          : Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.08)
        border.width: root.addMenuOpen ? 2 : 1
        border.color: root.addMenuOpen
          ? Commons.Color.accent
          : Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.18)

        Row {
          id: addBtnRow
          anchors.centerIn: parent
          spacing: Style.space(4)

          PlainText {
            anchors.verticalCenter: parent.verticalCenter
            font.family: Style.font.family
            font.pixelSize: Style.font.body
            font.bold: true
            color: root.addMenuOpen ? Commons.Color.accent : Commons.Color.popups.text
            text: "󰐕"
          }

          PlainText {
            anchors.verticalCenter: parent.verticalCenter
            font.pixelSize: Style.font.bodySmall
            font.bold: root.addMenuOpen
            color: root.addMenuOpen ? Commons.Color.accent : Commons.Color.popups.text
            text: root.strings ? root.strings.t("widgets.addButton") : ""
          }
        }

        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          onClicked: root.addMenuOpen = !root.addMenuOpen
        }
      }
    }

    PlainText {
      width: parent.width
      visible: root.zoneWidgets.length === 0
      font.pixelSize: Style.font.bodySmall
      color: Qt.darker(Commons.Color.popups.text, 1.4)
      text: root.strings ? root.strings.t("widgets.zoneEmpty") : ""
    }

    Flow {
      width: parent.width
      visible: root.zoneWidgets.length > 0
      spacing: Style.space(8)

      Repeater {
        model: root.zoneWidgets
        delegate: Rectangle {
          required property var modelData
          readonly property string wId: Widgets.entryId(modelData)
          readonly property string wType: String(modelData.type || "")
          readonly property bool wEnabled: modelData.enabled !== false
          readonly property bool isSelected: root.selectedId === wId
          readonly property string wColor: modelData.color ? String(modelData.color) : ""

          width: Style.space(66)
          height: Style.space(52)
          radius: Style.cornerRadius
          opacity: wEnabled ? 1.0 : 0.48
          color: isSelected
            ? Style.selectedFillFor(Commons.Color.accent, Commons.Color.accent)
            : Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.06)
          border.width: isSelected ? 2 : 1
          border.color: isSelected
            ? Commons.Color.accent
            : Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.16)

          Column {
            anchors.centerIn: parent
            width: parent.width - Style.space(8)
            spacing: Style.space(2)

            PlainText {
              anchors.horizontalCenter: parent.horizontalCenter
              font.family: Style.font.family
              font.pixelSize: Style.font.heading
              color: isSelected ? Commons.Color.accent : Commons.Color.popups.text
              text: Widgets.widgetIcon(wType)
            }

            PlainText {
              width: parent.width
              horizontalAlignment: Text.AlignHCenter
              font.pixelSize: Style.font.caption
              font.bold: isSelected
              color: isSelected ? Commons.Color.accent : Qt.darker(Commons.Color.popups.text, 1.25)
              elide: Text.ElideRight
              text: root.tileCaption(modelData)
            }
          }

          Rectangle {
            anchors { right: parent.right; top: parent.top; margins: Style.space(4) }
            width: Style.space(7)
            height: width
            radius: width / 2
            visible: wColor.length > 0
            color: wColor.length > 0 ? wColor : "transparent"
          }

          MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
              root.selectedId = wId;
              root.addMenuOpen = false;
            }
          }
        }
      }
    }

    // Inline picker opened by "+" to add a new instance of any widget type to the selected quadrant
    Column {
      width: parent.width
      visible: root.addMenuOpen
      spacing: Style.space(6)

      PanelSeparator {
        width: parent.width
      }

      PlainText {
        font.pixelSize: Style.font.bodySmall
        font.bold: true
        text: root.strings ? root.strings.t("widgets.addToZone") : ""
      }

      Flow {
        width: parent.width
        spacing: Style.space(6)

        Repeater {
          model: root.addableWidgetTypes
          delegate: Rectangle {
            required property string modelData
            readonly property int existingCount: root.typeCount(modelData)

            width: addChipRow.implicitWidth + Style.space(14)
            height: Style.space(30)
            radius: Style.cornerRadius
            color: Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.06)
            border.width: 1
            border.color: Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.16)

            Row {
              id: addChipRow
              anchors.centerIn: parent
              spacing: Style.space(5)

              PlainText {
                anchors.verticalCenter: parent.verticalCenter
                font.family: Style.font.family
                font.pixelSize: Style.font.body
                color: Commons.Color.accent
                text: Widgets.widgetIcon(modelData)
              }

              PlainText {
                anchors.verticalCenter: parent.verticalCenter
                font.pixelSize: Style.font.bodySmall
                color: Commons.Color.popups.text
                text: root.strings ? root.strings.t("widget." + modelData) : modelData
              }

              PlainText {
                anchors.verticalCenter: parent.verticalCenter
                visible: existingCount > 0
                font.pixelSize: Style.font.caption
                color: Qt.darker(Commons.Color.popups.text, 1.45)
                text: "×" + existingCount
              }
            }

            MouseArea {
              anchors.fill: parent
              cursorShape: Qt.PointingHandCursor
              onClicked: {
                var nextList = Widgets.addToZone(root.currentWidgets, modelData, root.activeQuadrant, Presets.defaultWidgets);
                var added = nextList.length > 0 ? nextList[nextList.length - 1] : null;
                if (root.panelRoot)
                  root.panelRoot.saveWidgets(nextList);
                root.selectedId = added ? Widgets.entryId(added) : modelData;
                root.addMenuOpen = false;
              }
            }
          }
        }
      }
    }
  }

  // Shown only after clicking a widget icon: full configuration for that specific widget instance
  SectionCard {
    width: parent.width
    visible: root.activeQuadrant.length > 0 && root.selectedId.length > 0 && !!root.selectedEntry
    spacing: Style.space(8)

    // Header: Widget icon + title + hint + remove button + enabled switch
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
          text: root.selectedType.length > 0 ? Widgets.widgetIcon(root.selectedType) : ""
        }
      }

      Column {
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(0, parent.width - Style.space(30) - removeWidgetBtn.width - activeSwitch.width - Style.space(24))
        spacing: 1

        PlainText {
          width: parent.width
          font.bold: true
          text: root.selectedType.length > 0
            ? ((root.strings ? root.strings.t("widget." + root.selectedType) : root.selectedType) + (root.selectedId !== root.selectedType ? " (" + root.selectedId + ")" : ""))
            : ""
          elide: Text.ElideRight
        }

        PlainText {
          width: parent.width
          font.pixelSize: Style.font.bodySmall
          color: Qt.darker(Commons.Color.popups.text, 1.35)
          text: root.selectedType.length > 0 ? (root.strings ? root.strings.t("widget." + root.selectedType + ".hint") : "") : ""
          elide: Text.ElideRight
        }
      }

      Rectangle {
        id: removeWidgetBtn
        anchors.verticalCenter: parent.verticalCenter
        width: Style.space(26)
        height: Style.space(26)
        radius: Style.cornerRadius
        color: Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.06)
        border.width: 1
        border.color: Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.14)

        PlainText {
          anchors.centerIn: parent
          font.family: Style.font.family
          font.pixelSize: Style.font.body
          color: Commons.Color.popups.text
          text: "󰆴"
        }

        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          onClicked: {
            if (root.panelRoot && root.selectedId.length > 0)
              root.panelRoot.saveWidgets(Widgets.remove(root.currentWidgets, root.selectedId));
            root.selectedId = "";
          }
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
          if (root.panelRoot && root.selectedId.length > 0)
            root.panelRoot.saveWidgets(Widgets.setEnabled(root.currentWidgets, root.selectedId, !root.selectedEnabled, Presets.defaultWidgets));
        }
      }
    }

    PanelSeparator {
      width: parent.width
    }

    // Visual Style Selector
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
                if (root.panelRoot && root.selectedId.length > 0)
                  root.panelRoot.saveWidgets(Widgets.setStyle(root.currentWidgets, root.selectedId, modelData, Presets.defaultWidgets));
              }
            }
          }
        }
      }
    }

    // Display Format Selector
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
                if (root.panelRoot && root.selectedId.length > 0)
                  root.panelRoot.saveWidgets(Widgets.setFormat(root.currentWidgets, root.selectedId, modelData, Presets.defaultWidgets));
              }
            }
          }
        }
      }
    }

    // Zone (move), Font Size (Px), and Order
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

        DropdownSelect {
          id: zoneDropdown
          width: parent.width
          showLabel: false
          label: root.strings ? root.strings.t("widget.zone") : ""
          value: root.selectedZone
          options: root.panelRoot ? root.panelRoot.zoneOptions : []
          fontFamily: Style.font.family
          onChanged: function (next) {
            if (root.panelRoot && root.selectedId.length > 0) {
              root.panelRoot.saveWidgets(Widgets.setZone(root.currentWidgets, root.selectedId, next, Presets.defaultWidgets));
              root.activeQuadrant = next;
            }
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
            if (root.panelRoot && root.selectedId.length > 0)
              root.panelRoot.saveWidgets(Widgets.setFontPx(root.currentWidgets, root.selectedId, next, Presets.defaultWidgets));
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
            if (root.panelRoot && root.selectedId.length > 0)
              root.panelRoot.saveWidgets(Widgets.setOrder(root.currentWidgets, root.selectedId, next, Presets.defaultWidgets));
          }
        }
      }
    }

    // Optional Custom Label + Per-Instance Fields
    Row {
      width: parent.width
      spacing: Style.space(8)

      Column {
        width: (root.selectedType === "weather" || root.selectedType === "clock" || root.selectedType === "date")
          ? (parent.width - Style.space(8)) / 2
          : parent.width
        spacing: Style.space(3)

        PlainText {
          font.pixelSize: Style.font.bodySmall
          text: root.strings ? root.strings.t("widgets.customLabel") : ""
        }

        TextField {
          id: widgetLabelField
          width: parent.width
          text: root.selectedLabel
          placeholderText: root.strings ? root.strings.t("widgets.customLabelPlaceholder") : ""
          maximumLength: 32
          onEditingFinished: {
            var val = String(text || "").trim();
            if (root.panelRoot && root.selectedId.length > 0 && val !== root.selectedLabel)
              root.panelRoot.saveWidgets(Widgets.setProp(root.currentWidgets, root.selectedId, "label", val, Presets.defaultWidgets));
          }
        }
      }

      Column {
        visible: root.selectedType === "weather"
        width: (parent.width - Style.space(8)) / 2
        spacing: Style.space(3)

        PlainText {
          font.pixelSize: Style.font.bodySmall
          text: root.strings ? root.strings.t("widgets.weatherCity") : ""
        }

        TextField {
          id: weatherCityField
          width: parent.width
          text: root.selectedCity
          placeholderText: root.strings ? root.strings.t("widgets.weatherCityPlaceholder") : ""
          maximumLength: 64
          onEditingFinished: {
            var val = String(text || "").trim();
            if (root.panelRoot && root.selectedId.length > 0 && val !== root.selectedCity)
              root.panelRoot.saveWidgets(Widgets.setProp(root.currentWidgets, root.selectedId, "city", val, Presets.defaultWidgets));
          }
        }
      }

      Column {
        visible: root.selectedType === "clock" || root.selectedType === "date"
        width: (parent.width - Style.space(8)) / 2
        spacing: Style.space(3)

        PlainText {
          font.pixelSize: Style.font.bodySmall
          text: root.strings ? root.strings.t("widgets.tzOffset") : ""
        }

        TextField {
          id: tzOffsetField
          width: parent.width
          text: root.selectedTzOffset
          placeholderText: root.strings ? root.strings.t("widgets.tzOffsetPlaceholder") : ""
          maximumLength: 6
          onEditingFinished: {
            var raw = String(text || "").trim();
            if (!root.panelRoot || root.selectedId.length === 0)
              return;
            if (raw.length === 0) {
              if (root.selectedTzOffset.length > 0)
                root.panelRoot.saveWidgets(Widgets.setProp(root.currentWidgets, root.selectedId, "tzOffset", null, Presets.defaultWidgets));
              return;
            }
            var num = Number(raw);
            if (isFinite(num) && num >= -12 && num <= 14)
              root.panelRoot.saveWidgets(Widgets.setProp(root.currentWidgets, root.selectedId, "tzOffset", Math.round(num * 4) / 4, Presets.defaultWidgets));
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
        if (root.panelRoot && root.selectedId.length > 0)
          root.panelRoot.saveWidgets(Widgets.setHero(root.currentWidgets, root.selectedId, !root.selectedHero, Presets.defaultWidgets));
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
              if (root.panelRoot && root.selectedId.length > 0 && /^[A-Z0-9]{2,8}$/.test(code))
                root.panelRoot.saveWidgets(Widgets.setProp(root.currentWidgets, root.selectedId, "from", code, Presets.defaultWidgets));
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
              if (root.panelRoot && root.selectedId.length > 0 && /^[A-Z0-9]{2,8}$/.test(code))
                root.panelRoot.saveWidgets(Widgets.setProp(root.currentWidgets, root.selectedId, "to", code, Presets.defaultWidgets));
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
                if (root.panelRoot && root.selectedId.length > 0) {
                  var nextList = Widgets.withPatch(root.currentWidgets, root.selectedId, Presets.defaultWidgets, {
                    from: modelData.from,
                    to: modelData.to
                  });
                  root.panelRoot.saveWidgets(nextList);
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
                  if (root.panelRoot && root.selectedId.length > 0)
                    root.panelRoot.saveWidgets(Widgets.setColor(root.currentWidgets, root.selectedId, modelData.value, Presets.defaultWidgets));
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
          if (root.panelRoot && root.selectedId.length > 0)
            root.panelRoot.saveWidgets(Widgets.setColor(root.currentWidgets, root.selectedId, nextValue, Presets.defaultWidgets));
        }
      }
    }
  }
}
