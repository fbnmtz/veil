import QtQuick
import qs.Commons
import qs.Commons as Commons

Item {
  id: root
  property var values: []
  property color accent: Commons.Color.accent
  property int chartHeight: 28

  implicitWidth: 120
  implicitHeight: root.chartHeight

  Canvas {
    id: canvas
    anchors.fill: parent
    onPaint: {
      var ctx = getContext("2d")
      var samples = root.values || []
      ctx.clearRect(0, 0, width, height)
      if (samples.length < 2) return

      var min = 100
      var max = 0
      var i
      for (i = 0; i < samples.length; i++) {
        min = Math.min(min, Number(samples[i]) || 0)
        max = Math.max(max, Number(samples[i]) || 0)
      }
      var span = Math.max(1, max - min)

      ctx.strokeStyle = root.accent
      ctx.lineWidth = 2
      ctx.lineJoin = "round"
      ctx.beginPath()
      for (i = 0; i < samples.length; i++) {
        var x = width * i / (samples.length - 1)
        var y = height - ((Number(samples[i]) || 0) - min) / span * (height - 4) - 2
        if (i === 0) ctx.moveTo(x, y)
        else ctx.lineTo(x, y)
      }
      ctx.stroke()
    }
  }

  onValuesChanged: canvas.requestPaint()
  onAccentChanged: canvas.requestPaint()
  onChartHeightChanged: canvas.requestPaint()
}
