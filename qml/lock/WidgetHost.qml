import QtQuick
import qs.Commons
import "../../js/Widgets.js" as Widgets

Item {
  id: root

  property var config: ({})
  property var stats: null
  property var strings: null
  property var lockConfig: null
  property real unit: 1
  property string align: "center"

  readonly property string effectiveStyle: Widgets.effectiveStyle(
    String(root.config && root.config.type || ""),
    String(root.config && root.config.style || "text")
  )
  readonly property bool card: root.effectiveStyle !== "text"
  readonly property int padH: root.card ? Style.space(12) : 0
  readonly property int padV: root.card ? Style.space(8) : 0

  implicitWidth: (loader.item ? loader.item.implicitWidth : 0) + root.padH * 2
  implicitHeight: (loader.item ? loader.item.implicitHeight : 0) + root.padV * 2
  visible: !loader.item || loader.item.visibleValue

  Rectangle {
    anchors.fill: parent
    visible: root.card
    radius: Style.cornerRadius
    color: Qt.rgba(0, 0, 0, 0.44)
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, 0.14)
  }

  Loader {
    id: loader
    anchors.centerIn: parent
    source: "ValueWidget.qml"

    onLoaded: {
      loader.item.config = Qt.binding(function () {
        return root.config;
      });
      loader.item.stats = Qt.binding(function () {
        return root.stats;
      });
      loader.item.strings = Qt.binding(function () {
        return root.strings;
      });
      loader.item.lockConfig = Qt.binding(function () {
        return root.lockConfig;
      });
      loader.item.unit = Qt.binding(function () {
        return root.unit;
      });
      loader.item.align = Qt.binding(function () {
        return root.align;
      });
    }
  }
}
