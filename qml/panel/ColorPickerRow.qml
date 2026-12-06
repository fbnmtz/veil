import QtQuick
import QtQuick.Controls
import qs.Commons
import qs.Commons as Commons

// Color field with clickable quick swatches and hex text input.
Column {
  id: root

  property string label: ""
  property string value: ""
  property string placeholderText: ""
  readonly property bool inputFocused: field.activeFocus

  signal edited(string nextValue)

  spacing: Style.space(4)

  Row {
    width: parent.width
    spacing: Style.space(6)

    PlainText {
      anchors.verticalCenter: parent.verticalCenter
      width: Math.max(0, parent.width - swatchRow.width - Style.space(6))
      elide: Text.ElideRight
      text: root.label
    }

    Row {
      id: swatchRow
      anchors.verticalCenter: parent.verticalCenter
      spacing: Style.space(4)

      Repeater {
        model: [
          { value: "", preview: "transparent", reset: true },
          { value: "#ffffff", preview: "#ffffff", reset: false },
          { value: "#11131a", preview: "#11131a", reset: false },
          { value: String(Commons.Color.accent), preview: String(Commons.Color.accent), reset: false }
        ]

        delegate: Rectangle {
          required property var modelData
          width: Style.space(14)
          height: width
          radius: width / 2
          color: modelData.reset ? "transparent" : modelData.preview
          border.width: root.value.toLowerCase() === modelData.value.toLowerCase() ? 2 : 1
          border.color: root.value.toLowerCase() === modelData.value.toLowerCase() ? Commons.Color.accent : Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.35)

          PlainText {
            anchors.centerIn: parent
            visible: modelData.reset
            text: "×"
            font.pixelSize: Style.space(10)
          }

          MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
              if (modelData.value !== root.value)
                root.edited(modelData.value);
            }
          }
        }
      }
    }
  }

  TextField {
    id: field
    width: parent.width
    text: root.value
    placeholderText: root.placeholderText
    onEditingFinished: {
      if (text !== root.value)
        root.edited(text);
    }
  }
}
