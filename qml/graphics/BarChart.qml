import QtQuick
import qs.Commons
import qs.Commons as Commons

Item {
  id: root
  property var values: []
  property color accent: Commons.Color.accent
  property int chartWidth: 112
  property int chartHeight: 34
  property bool fixedPercentScale: true

  implicitWidth: root.chartWidth
  implicitHeight: root.chartHeight

  Canvas {
    id: canvas
    anchors.fill: parent
    onPaint: {
      var ctx = getContext("2d");
      var samples = Array.isArray(root.values) ? root.values : [];
      ctx.clearRect(0, 0, width, height);
      if (samples.length === 0)
        return;

      var count = Math.min(14, samples.length);
      var slice = samples.slice(samples.length - count);
      var maxVal = root.fixedPercentScale ? 100 : 1;
      var i;
      if (!root.fixedPercentScale) {
        for (i = 0; i < slice.length; i++)
          maxVal = Math.max(maxVal, Number(slice[i]) || 0);
      }

      var gap = 3;
      var barW = Math.max(3, Math.floor((width - gap * (count - 1)) / count));
      var totalW = barW * count + gap * (count - 1);
      var startX = Math.max(0, Math.floor((width - totalW) / 2));

      for (i = 0; i < count; i++) {
        var x = startX + i * (barW + gap);
        var val = Math.max(0, Number(slice[i]) || 0);
        var ratio = Math.max(0, Math.min(1, val / maxVal));
        var barH = Math.max(3, Math.round((height - 2) * ratio));

        // Subtle track rail
        ctx.fillStyle = Qt.rgba(1, 1, 1, 0.09);
        ctx.fillRect(x, 1, barW, height - 2);

        // Value bar (highlight latest bar)
        ctx.fillStyle = i === count - 1
          ? root.accent
          : Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.58);
        ctx.fillRect(x, height - 1 - barH, barW, barH);
      }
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
