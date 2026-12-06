import QtQuick
import qs.Commons
import qs.Commons as Commons

// PlainText ensures all plugin-rendered labels use Text.PlainText so dynamic
// strings can never be parsed as QML rich-text markup.
Text {
  textFormat: Text.PlainText
  color: Qt.darker(Commons.Color.popups.text, 1.35)
  font.family: Style.font.family
  font.pixelSize: Style.font.bodySmall
}
