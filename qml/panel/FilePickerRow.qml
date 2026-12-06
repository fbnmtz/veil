import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Read-only file path row with Browse (FileChooser) and Clear actions.
Column {
  id: root

  property string label: ""
  property string value: ""
  property string placeholderText: ""
  property string browseText: "Browse…"
  property string clearTooltip: "Clear"

  signal browseRequested()
  signal clearRequested()

  function basenameOf(path) {
    var raw = String(path || "").trim();
    if (raw.length === 0)
      return "";
    var idx = raw.lastIndexOf("/");
    return idx >= 0 ? raw.slice(idx + 1) : raw;
  }

  spacing: Style.space(4)

  PlainText {
    width: parent.width
    visible: root.label.length > 0
    text: root.label
  }

  Row {
    width: parent.width
    spacing: Style.space(6)

    BorderSurface {
      width: Math.max(0, parent.width - browseBtn.width - (clearBtn.visible ? clearBtn.width + Style.space(6) : 0) - Style.space(6))
      height: browseBtn.height
      radius: Style.cornerRadius
      color: Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.04)
      borderSpec: Border.controlSpec("normal", Commons.Color.popups.text, Commons.Color.accent)

      PlainText {
        anchors.fill: parent
        anchors.leftMargin: Style.space(8)
        anchors.rightMargin: Style.space(8)
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideMiddle
        color: root.value.length > 0 ? Commons.Color.popups.text : Qt.darker(Commons.Color.popups.text, 1.55)
        text: root.value.length > 0 ? root.basenameOf(root.value) : root.placeholderText
      }

      MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.browseRequested()
      }
    }

    PanelActionButton {
      id: clearBtn
      anchors.verticalCenter: parent.verticalCenter
      visible: root.value.length > 0
      iconText: "󰅖"
      tooltipText: root.clearTooltip
      fontFamily: Style.font.family
      foreground: Commons.Color.popups.text
      onClicked: root.clearRequested()
    }

    Button {
      id: browseBtn
      anchors.verticalCenter: parent.verticalCenter
      iconText: "󰉋"
      text: root.browseText
      bordered: true
      fontFamily: Style.font.family
      fontSize: Style.font.bodySmall
      foreground: Commons.Color.popups.text
      onClicked: root.browseRequested()
    }
  }
}
