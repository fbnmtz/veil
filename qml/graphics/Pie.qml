import QtQuick
import qs.Commons
import qs.Commons as Commons

Item {
  id: root
  property real value: 0
  property color accent: Commons.Color.accent
  property int size: 50

  implicitWidth: root.size
  implicitHeight: root.size

  Canvas {
    id: canvas
    anchors.fill: parent
    onPaint: {
      var ctx = getContext("2d");
      var cx = width / 2;
      var cy = height / 2;
      var radius = Math.max(4, Math.min(width, height) / 2 - 2);
      var fraction = Math.max(0, Math.min(1, root.value / 100));
      var start = -Math.PI / 2;
      var end = start + Math.PI * 2 * fraction;

      ctx.clearRect(0, 0, width, height);

      // Remainder slice
      ctx.fillStyle = Qt.rgba(1, 1, 1, 0.16);
      ctx.beginPath();
      ctx.arc(cx, cy, radius, 0, Math.PI * 2);
      ctx.fill();

      // Active proportion slice
      if (fraction > 0) {
        ctx.fillStyle = root.accent;
        ctx.beginPath();
        ctx.moveTo(cx, cy);
        ctx.arc(cx, cy, radius, start, end);
        ctx.closePath();
        ctx.fill();
      }

      // Subtle slice edge and outer ring for contrast on bright/dark themes
      ctx.strokeStyle = Qt.rgba(0, 0, 0, 0.45);
      ctx.lineWidth = 1.5;
      ctx.beginPath();
      ctx.arc(cx, cy, radius, 0, Math.PI * 2);
      ctx.stroke();

      if (fraction > 0 && fraction < 1) {
        ctx.beginPath();
        ctx.moveTo(cx, cy);
        ctx.lineTo(cx + Math.cos(start) * radius, cy + Math.sin(start) * radius);
        ctx.moveTo(cx, cy);
        ctx.lineTo(cx + Math.cos(end) * radius, cy + Math.sin(end) * radius);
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
}
