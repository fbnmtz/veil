import QtQuick
import qs.Commons
import qs.Commons as Commons

Item {
  id: root
  property real value: 0
  property color accent: Commons.Color.accent
  property int size: 52

  implicitWidth: root.size
  implicitHeight: root.size

  Canvas {
    id: canvas
    anchors.fill: parent
    onPaint: {
      var ctx = getContext("2d")
      var cx = width / 2
      var cy = height / 2
      var radius = Math.min(width, height) / 2 - 4
      var fraction = Math.max(0, Math.min(1, root.value / 100))

      ctx.clearRect(0, 0, width, height)
      ctx.lineWidth = 5
      ctx.lineCap = "round"
      ctx.strokeStyle = Qt.rgba(1, 1, 1, 0.2)
      ctx.beginPath()
      ctx.arc(cx, cy, radius, 0, Math.PI * 2)
      ctx.stroke()

      if (fraction > 0) {
        ctx.strokeStyle = root.accent
        ctx.beginPath()
        ctx.arc(cx, cy, radius, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * fraction)
        ctx.stroke()
      }
    }
  }

  onValueChanged: canvas.requestPaint()
  onAccentChanged: canvas.requestPaint()
  onSizeChanged: canvas.requestPaint()

  Text {
    anchors.centerIn: parent
    text: Math.round(root.value) + "%"
    textFormat: Text.PlainText
    font.family: Style.font.family
    font.pixelSize: Math.round(root.size * 0.26)
    color: "#ffffff"
  }
}
