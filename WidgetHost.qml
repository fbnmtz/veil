import QtQuick
import qs.Commons

Item {
  id: root

  property var config: ({})
  property var stats: null
  property var lockConfig: null
  property real unit: 1

  readonly property bool card: String(root.config && root.config.style || "text") !== "text"
  readonly property int padding: root.card ? Style.space(1) : 0

  implicitWidth: (loader.item ? loader.item.implicitWidth : 0) + root.padding * 2
  implicitHeight: (loader.item ? loader.item.implicitHeight : 0) + root.padding * 2
  visible: !loader.item || loader.item.visibleValue

  Rectangle {
    anchors.fill: parent
    visible: root.card
    radius: Style.cornerRadius
    color: Qt.rgba(0, 0, 0, 0.34)
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, 0.10)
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
      loader.item.lockConfig = Qt.binding(function () {
        return root.lockConfig;
      });
      loader.item.unit = Qt.binding(function () {
        return root.unit;
      });
    }
  }
}
