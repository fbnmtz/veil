import QtQuick
import qs.Commons
import qs.Commons as Commons

Item {
  id: root
  property var values: []
  property color accent: Commons.Color.accent
  property int chartWidth: 112
  property int chartHeight: 34
  property bool fixedPercentScale: false

  implicitWidth: root.chartWidth
  implicitHeight: root.chartHeight

  Canvas {
    id: canvas
    anchors.fill: parent
    onPaint: {
      var ctx = getContext("2d");
      var samples = Array.isArray(root.values) ? root.values : [];
      ctx.clearRect(0, 0, width, height);
      if (samples.length < 2)
        return;

      var min = root.fixedPercentScale ? 0 : Number(samples[0]) || 0;
      var max = root.fixedPercentScale ? 100 : min;
      var i;
      if (!root.fixedPercentScale) {
        for (i = 0; i < samples.length; i++) {
          var v = Number(samples[i]) || 0;
          min = Math.min(min, v);
          max = Math.max(max, v);
        }
      }
      var span = Math.max(1, max - min);
      var pad = 3;
      var usableH = Math.max(4, height - pad * 2);

      // Area fill under curve
      ctx.fillStyle = Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.24);
      ctx.beginPath();
      for (i = 0; i < samples.length; i++) {
        var ax = pad + (width - pad * 2) * i / (samples.length - 1);
        var ay = height - pad - ((Number(samples[i]) || 0) - min) / span * usableH;
        if (i === 0) ctx.moveTo(ax, ay);
        else ctx.lineTo(ax, ay);
      }
      ctx.lineTo(width - pad, height - pad);
      ctx.lineTo(pad, height - pad);
      ctx.closePath();
      ctx.fill();

      // Line stroke
      ctx.strokeStyle = root.accent;
      ctx.lineWidth = 2;
      ctx.lineJoin = "round";
      ctx.lineCap = "round";
      ctx.beginPath();
      var lastX = pad;
      var lastY = height - pad;
      for (i = 0; i < samples.length; i++) {
        var x = pad + (width - pad * 2) * i / (samples.length - 1);
        var y = height - pad - ((Number(samples[i]) || 0) - min) / span * usableH;
        if (i === 0) ctx.moveTo(x, y);
        else ctx.lineTo(x, y);
        lastX = x;
        lastY = y;
      }
      ctx.stroke();

      // Active sample dot
      ctx.fillStyle = root.accent;
      ctx.beginPath();
      ctx.arc(lastX, lastY, 2.8, 0, Math.PI * 2);
      ctx.fill();
    }
    Component.onCompleted: requestPaint()
  }

  onValuesChanged: canvas.requestPaint()
  onAccentChanged: canvas.requestPaint()
  onChartWidthChanged: canvas.requestPaint()
  onChartHeightChanged: canvas.requestPaint()
  onWidthChanged: canvas.requestPaint()
  onHeightChanged: canvas.requestPaint()
}
