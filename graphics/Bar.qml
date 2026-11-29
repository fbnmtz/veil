import QtQuick
import qs.Commons
import qs.Commons as Commons

Item {
  id: root
  property real value: 0
  property color accent: Commons.Color.accent
  property int barHeight: 7

  implicitWidth: 120
  implicitHeight: root.barHeight

  Rectangle {
    anchors.fill: parent
    radius: height / 2
    color: Qt.rgba(1, 1, 1, 0.18)
  }

  Rectangle {
    anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
    width: parent.width * Math.max(0, Math.min(1, root.value / 100))
    radius: height / 2
    color: root.accent
  }
}
