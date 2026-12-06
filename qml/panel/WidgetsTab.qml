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

  spacing: Style.space(8)

  PanelSectionHeader {
    width: parent.width
    text: root.strings ? root.strings.t("section.widgets") : ""
  }

  PlainText {
    width: parent.width
    wrapMode: Text.WordWrap
    text: root.strings ? root.strings.t("widgets.hint") : ""
  }

  Button {
    width: parent.width
    text: root.strings ? root.strings.t("widgets.reset") : ""
    fontFamily: Style.font.family
    foreground: Commons.Color.popups.text
    bordered: true
    focusable: true
    onClicked: if (root.panelRoot) root.panelRoot.resetWidgets()
  }

  Repeater {
    model: root.panelRoot ? root.panelRoot.widgetTypes : []
    delegate: Row {
      id: widgetRow
      width: parent.width
      spacing: Style.space(2)

      property string widgetType: modelData
      property var entry: root.panelRoot ? Widgets.find(root.panelRoot.effectiveWidgets(), widgetType) : null
      property bool enabled: Widgets.isEnabled(entry)
      property string zone: entry ? String(entry.zone || "bottom-center") : Widgets.defaultZone(widgetType)
      property int fontPx: entry && entry.fontPx ? Number(entry.fontPx) : 0
      property string color: entry && entry.color ? String(entry.color) : ""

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
        width: 96
        elide: Text.ElideRight
        text: root.strings ? root.strings.t("widget." + widgetRow.widgetType) : widgetRow.widgetType
        color: widgetRow.enabled ? Commons.Color.popups.text : Qt.darker(Commons.Color.popups.text, 1.8)
      }

      Dropdown {
        width: 122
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

      Dropdown {
        width: 112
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
