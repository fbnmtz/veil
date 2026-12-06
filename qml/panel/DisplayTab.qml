import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

Column {
  id: root

  property var panelRoot: null
  property var strings: null
  readonly property bool inputFocused: blankField.activeFocus

  spacing: Style.space(4)

  PanelSectionHeader {
    width: parent.width
    text: root.strings ? root.strings.t("section.display") : ""
  }

  ButtonGroup {
    width: parent.width
    options: [
      {
        value: "30",
        label: root.strings ? root.strings.t("display.blank30s") : "",
        icon: "󰼯"
      },
      {
        value: "60",
        label: root.strings ? root.strings.t("display.blank1m") : "",
        icon: "󰼮"
      },
      {
        value: "180",
        label: root.strings ? root.strings.t("display.blank3m") : "",
        icon: "󰼭"
      },
      {
        value: "300",
        label: root.strings ? root.strings.t("display.blank5m") : "",
        icon: "󰼬"
      }
    ]
    value: root.panelRoot ? (root.panelRoot.blankCustom ? "" : String(root.panelRoot.blankSeconds)) : "180"
    onChanged: function (next) {
      if (!root.panelRoot)
        return;
      root.panelRoot.setValue("display.blankCustom", false);
      root.panelRoot.setValue("display.blankAfterSeconds", Number(next));
    }
  }

  Toggle {
    width: parent.width
    label: root.strings ? root.strings.t("display.blankCustom") : ""
    description: root.strings ? root.strings.t("display.blankCustomHint") : ""
    checked: root.panelRoot ? root.panelRoot.blankCustom : false
    foreground: Commons.Color.popups.text
    accent: Commons.Color.accent
    onClicked: if (root.panelRoot) root.panelRoot.setValue("display.blankCustom", !root.panelRoot.blankCustom)
  }

  NumberField {
    id: blankField
    width: parent.width
    fieldWidth: parent.width
    visible: root.panelRoot ? root.panelRoot.blankCustom : false
    label: root.strings ? root.strings.t("display.blank") : ""
    value: root.panelRoot ? root.panelRoot.blankSeconds : 180
    from: 0
    to: 86400
    stepSize: 30
    onModified: function (next) {
      if (root.panelRoot && next !== root.panelRoot.blankSeconds)
        root.panelRoot.setValue("display.blankAfterSeconds", next);
    }
  }

  PlainText {
    width: parent.width
    wrapMode: Text.WordWrap
    text: root.strings ? root.strings.t("display.blankHint") : ""
  }
}
