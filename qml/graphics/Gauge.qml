import QtQuick
import qs.Commons
import qs.Commons as Commons

Item {
  id: root
  property real value: 0
  property string centerText: ""
  property color accent: Commons.Color.accent
  property color textColor: "#ffffff"
  property string fontFamily: Style.font.family
  property int size: 54

  implicitWidth: root.size
  implicitHeight: root.size

  Canvas {
    id: canvas
    anchors.fill: parent
    onPaint: {
      var ctx = getContext("2d");
      var cx = width / 2;
      var cy = height / 2;
      var stroke = Math.max(4, Math.round(root.size * 0.1));
      var radius = Math.max(4, Math.min(width, height) / 2 - stroke / 2 - 2);
      var fraction = Math.max(0, Math.min(1, root.value / 100));

      ctx.clearRect(0, 0, width, height);
      ctx.lineWidth = stroke;
      ctx.lineCap = "round";
      ctx.strokeStyle = Qt.rgba(1, 1, 1, 0.16);
      ctx.beginPath();
      ctx.arc(cx, cy, radius, 0, Math.PI * 2);
      ctx.stroke();

      if (fraction > 0) {
        ctx.strokeStyle = root.accent;
        ctx.beginPath();
        ctx.arc(cx, cy, radius, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * fraction);
        ctx.stroke();
      }
    }
    Component.onCompleted: requestPaint()
  }

  onValueChanged: canvas.requestPaint()
  onAccentChanged: canvas.requestPaint()
  onSizeChanged: canvas.requestPaint()
  onWidthChanged: canvas.requestPaint()
  onHeightChanged: canvas.requestPaint()

  Text {
    anchors.centerIn: parent
    text: root.centerText.length > 0 ? root.centerText : (Math.round(root.value) + "%")
    textFormat: Text.PlainText
    font.family: root.fontFamily
    font.pixelSize: Math.max(9, Math.round(root.size * 0.25))
    font.bold: true
    color: root.textColor
  }
}
