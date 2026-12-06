import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "../../js/Presets.js" as Presets
import "../../js/Widgets.js" as Widgets

Column {
  id: root

  property var panelRoot: null
  property var strings: null
  property string zoneFilter: "all"

  function matchesFilter(enabled, zone) {
    switch (root.zoneFilter) {
    case "enabled": return enabled;
    case "top": return zone.indexOf("top") === 0;
    case "sides": return zone === "left" || zone === "right";
    case "bottom": return zone.indexOf("bottom") === 0 || zone === "belly";
    default: return true;
    }
  }

  spacing: Style.space(8)

  SectionCard {
    width: parent.width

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

    Toggle {
      width: parent.width
      label: root.strings ? root.strings.t("clock.seconds") : ""
      checked: root.panelRoot ? root.panelRoot.secondsEnabled : false
      foreground: Commons.Color.popups.text
      accent: Commons.Color.accent
      onClicked: if (root.panelRoot) root.panelRoot.setValue("clock.seconds", !root.panelRoot.secondsEnabled)
    }
  }

  SectionCard {
    width: parent.width
    spacing: Style.space(4)

    // Column headers
    Row {
      width: parent.width
      spacing: Style.space(4)
      PlainText { width: 132; font.bold: true; text: root.strings ? root.strings.t("widgets.colName") : "" }
      PlainText { width: 140; font.bold: true; text: root.strings ? root.strings.t("widget.zone") : "" }
      PlainText { width: 66; font.bold: true; text: root.strings ? root.strings.t("widgets.colSize") : "" }
      PlainText { width: Math.max(0, parent.width - 132 - 140 - 66 - Style.space(12)); font.bold: true; text: root.strings ? root.strings.t("widget.color") : "" }
    }

    PanelSeparator {
      width: parent.width
    }

    Repeater {
      model: root.panelRoot ? root.panelRoot.widgetTypes : []
      delegate: Row {
        id: widgetRow
        width: parent.width
        spacing: Style.space(4)

        property string widgetType: modelData
        property var entry: root.panelRoot ? Widgets.find(root.panelRoot.effectiveWidgets(), widgetType) : null
        property bool enabled: Widgets.isEnabled(entry)
        property string zone: entry ? String(entry.zone || "bottom-center") : Widgets.defaultZone(widgetType)
        property int fontPx: entry && entry.fontPx ? Number(entry.fontPx) : 0
        property string color: entry && entry.color ? String(entry.color) : ""

        visible: root.matchesFilter(widgetRow.enabled, widgetRow.zone)

        Row {
          anchors.verticalCenter: parent.verticalCenter
          width: 132
          spacing: Style.space(6)

          ToggleSwitch {
            anchors.verticalCenter: parent.verticalCenter
            checked: widgetRow.enabled
            interactive: true
            trackHeight: 18
            foreground: Commons.Color.popups.text
            accent: Commons.Color.accent
            onToggled: if (root.panelRoot) root.panelRoot.saveWidgets(Widgets.setEnabled(root.panelRoot.effectiveWidgets(), widgetRow.widgetType, !widgetRow.enabled, Presets.defaultWidgets))
          }

          PlainText {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 38
            elide: Text.ElideRight
            text: root.strings ? root.strings.t("widget." + widgetRow.widgetType) : widgetRow.widgetType
            color: widgetRow.enabled ? Commons.Color.popups.text : Qt.darker(Commons.Color.popups.text, 1.8)
          }
        }

        Dropdown {
          width: 140
          showLabel: false
          label: root.strings ? root.strings.t("widget.zone") : ""
          value: widgetRow.zone
          options: root.panelRoot ? root.panelRoot.zoneOptions : []
          fontFamily: Style.font.family
          onChanged: function (next) {
            if (root.panelRoot)
              root.panelRoot.saveWidgets(Widgets.setZone(root.panelRoot.effectiveWidgets(), widgetRow.widgetType, next, Presets.defaultWidgets));
          }
        }

        NumberField {
          width: 66
          fieldWidth: 66
          label: ""
          value: widgetRow.fontPx
          from: 0
          to: 300
          stepSize: 2
          foreground: Commons.Color.popups.text
          accent: Commons.Color.accent
          onModified: function (next) {
            if (root.panelRoot)
              root.panelRoot.saveWidgets(Widgets.setFontPx(root.panelRoot.effectiveWidgets(), widgetRow.widgetType, next, Presets.defaultWidgets));
          }
        }

        Row {
          anchors.verticalCenter: parent.verticalCenter
          width: Math.max(0, parent.width - 132 - 140 - 66 - Style.space(12))
          spacing: Style.space(6)

          Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: Style.space(10)
            height: width
            radius: width / 2
            color: widgetRow.color.length > 0 ? widgetRow.color : Commons.Color.foreground
            border.width: 1
            border.color: Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.35)
          }

          Dropdown {
            width: Math.max(0, parent.width - Style.space(16))
            showLabel: false
            label: root.strings ? root.strings.t("widget.color") : ""
            value: widgetRow.color
            options: root.panelRoot ? root.panelRoot.colorOptions : []
            fontFamily: Style.font.family
            onChanged: function (next) {
              if (root.panelRoot)
                root.panelRoot.saveWidgets(Widgets.setColor(root.panelRoot.effectiveWidgets(), widgetRow.widgetType, next, Presets.defaultWidgets));
            }
          }
        }
      }
    }
  }
}
