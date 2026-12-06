import QtQuick
import qs.Commons

// A named screen region. Layout presets only choose widget ids, types and
// zones; this component turns a zone name into real anchors.
Item {
  id: root

  property string name: "bottom-center"
  property var config: null
  property var stats: null
  property var lockConfig: null
  property bool active: true
  property real margin: Style.space(18)
  property real zoneWidth: 460

  // qy-* models can supply the upstream anchor point (in 768p units). When
  // present it overrides the generic zone geometry; all other models keep the
  // original fixed-zone behaviour.
  property var geometry: null

  readonly property real unit: parent ? parent.height / 768 : 1
  readonly property bool onLeft: root.name === "left" || root.name.indexOf("-left") >= 0
  readonly property bool onRight: root.name === "right" || root.name.indexOf("-right") >= 0
  readonly property bool onTop: root.name === "top" || root.name.indexOf("top-") === 0
  readonly property bool onBottom: root.name === "bottom" || root.name.indexOf("bottom-") === 0
  readonly property string align: root.onLeft ? "left" : (root.onRight ? "right" : "center")

  width: {
    if (root.geometry && root.geometry.w)
      return Math.round(Number(root.geometry.w) * root.unit);
    return Math.min(root.zoneWidth, parent.width - root.margin * 2);
  }
  height: column.implicitHeight

  x: {
    if (!parent)
      return 0;
    if (root.geometry) {
      var ax = String(root.geometry.ax || "left");
      var ox = Number(root.geometry.x || 0);
      if (ax === "percent")
        return Math.round(parent.width * ox - width / 2);
      if (ax === "center")
        return Math.round((parent.width - width) / 2 + ox * root.unit);
      if (ax === "right")
        return Math.round(parent.width - width - ox * root.unit);
      return Math.round(ox * root.unit);
    }
    if (root.onLeft)
      return root.margin;
    if (root.onRight)
      return parent.width - width - root.margin;
    return Math.round((parent.width - width) / 2);
  }

  y: {
    if (!parent)
      return 0;
    if (root.geometry) {
      var ay = String(root.geometry.ay || "top");
      var oy = Number(root.geometry.y || 0);
      if (ay === "percent")
        return Math.round(parent.height * oy - height / 2);
      if (ay === "center")
        return Math.round((parent.height - height) / 2 + oy * root.unit);
      if (ay === "bottom")
        return Math.round(parent.height - height - oy * root.unit);
      return Math.round(oy * root.unit);
    }
    if (root.onTop)
      return root.margin;
    if (root.onBottom)
      return parent.height - height - root.margin;
    return Math.round((parent.height - height) / 2);
  }

  opacity: root.active ? 1 : 0

  Behavior on opacity {
    NumberAnimation {
      duration: root.lockConfig ? Style.duration(root.lockConfig.animations.fade || 220) : 0
      easing.type: Easing.Bezier
      easing.bezierCurve: Style.easeOut
    }
  }

  Column {
    id: column
    width: parent.width
    spacing: Style.space(1)

    Repeater {
      model: root.config ? root.config.widgetsFor(root.name) : []

      delegate: WidgetHost {
        anchors.left: root.align === "left" ? parent.left : undefined
        anchors.right: root.align === "right" ? parent.right : undefined
        anchors.horizontalCenter: root.align === "center" ? parent.horizontalCenter : undefined
        width: Math.min(implicitWidth, column.width)
        align: root.align
        config: modelData
        stats: root.stats
        lockConfig: root.lockConfig
        unit: root.unit
      }
    }
  }
}
