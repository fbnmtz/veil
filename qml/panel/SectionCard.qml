import QtQuick
import qs.Commons
import qs.Commons as Commons

// Subtle grouped card container used across Veil's settings tabs.
Rectangle {
  id: root

  default property alias content: inner.data
  property real padding: Style.space(10)
  property real spacing: Style.space(8)

  width: parent ? parent.width : 0
  radius: Style.cornerRadius
  color: Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.04)
  border.width: Math.max(1, Style.space(1))
  border.color: Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.12)
  implicitHeight: inner.implicitHeight + root.padding * 2

  Column {
    id: inner
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.margins: root.padding
    spacing: root.spacing
  }
}
