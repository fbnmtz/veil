import QtQuick
import qs.Commons
import qs.Commons as Commons

Item {
  id: root
  property real value: 0
  property color accent: Commons.Color.accent
  property int barWidth: 148
  property int barHeight: 8

  implicitWidth: root.barWidth
  implicitHeight: root.barHeight

  Rectangle {
    anchors.fill: parent
    radius: height / 2
    color: Qt.rgba(1, 1, 1, 0.16)
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, 0.10)
  }

  Rectangle {
    anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
    width: Math.max(value > 0 ? height : 0, parent.width * Math.max(0, Math.min(1, root.value / 100)))
    radius: height / 2
    color: root.accent
  }
}
