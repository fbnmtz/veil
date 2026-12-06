import QtQuick
import QtQuick.Controls
import qs.Commons
import qs.Commons as Commons
import qs.Ui

Column {
  id: root

  property var panelRoot: null
  property var strings: null
  readonly property bool inputFocused: bgField.activeFocus || borderField.activeFocus || textField.activeFocus || placeholderField.activeFocus

  spacing: Style.space(8)

  PanelSectionHeader {
    width: parent.width
    text: root.strings ? root.strings.t("section.password") : ""
  }

  PlainText {
    width: parent.width
    wrapMode: Text.WordWrap
    text: root.strings ? root.strings.t("password.hint") : ""
  }

  Dropdown {
    width: parent.width
    showLabel: false
    label: root.strings ? root.strings.t("password.style") : ""
    value: root.panelRoot ? root.panelRoot.passwordStyle : "outline"
    options: root.panelRoot ? root.panelRoot.passwordStyleOptions : []
    fontFamily: Style.font.family
    onChanged: function (next) {
      if (root.panelRoot)
        root.panelRoot.setValue("password.style", next);
    }
  }

  Row {
    width: parent.width
    spacing: Style.space(8)
    NumberField {
      width: parent.width / 2 - Style.space(4)
      fieldWidth: parent.width / 2 - Style.space(4)
      label: root.strings ? root.strings.t("password.width") : ""
      value: root.panelRoot ? root.panelRoot.passwordWidth : 381
      from: 200
      to: 1200
      stepSize: 10
      onModified: function (next) {
        if (root.panelRoot && next !== root.panelRoot.passwordWidth)
          root.panelRoot.setValue("password.width", next);
      }
    }
    NumberField {
      width: parent.width / 2 - Style.space(4)
      fieldWidth: parent.width / 2 - Style.space(4)
      label: root.strings ? root.strings.t("password.height") : ""
      value: root.panelRoot ? root.panelRoot.passwordHeight : 67
      from: 32
      to: 200
      stepSize: 4
      onModified: function (next) {
        if (root.panelRoot && next !== root.panelRoot.passwordHeight)
          root.panelRoot.setValue("password.height", next);
      }
    }
  }

  Row {
    width: parent.width
    spacing: Style.space(8)
    NumberField {
      width: parent.width / 2 - Style.space(4)
      fieldWidth: parent.width / 2 - Style.space(4)
      label: root.strings ? root.strings.t("password.radius") : ""
      value: root.panelRoot ? root.panelRoot.passwordRadius : -1
      from: -1
      to: 200
      stepSize: 1
      onModified: function (next) {
        if (root.panelRoot && next !== root.panelRoot.passwordRadius)
          root.panelRoot.setValue("password.radius", next);
      }
    }
    NumberField {
      width: parent.width / 2 - Style.space(4)
      fieldWidth: parent.width / 2 - Style.space(4)
      label: root.strings ? root.strings.t("password.borderWidth") : ""
      value: root.panelRoot ? root.panelRoot.passwordBorderWidth : 3
      from: -1
      to: 12
      stepSize: 1
      onModified: function (next) {
        if (root.panelRoot && next !== root.panelRoot.passwordBorderWidth)
          root.panelRoot.setValue("password.borderWidth", next);
      }
    }
  }

  Row {
    width: parent.width
    spacing: Style.space(8)
    NumberField {
      width: parent.width / 2 - Style.space(4)
      fieldWidth: parent.width / 2 - Style.space(4)
      label: root.strings ? root.strings.t("password.padding") : ""
      value: root.panelRoot ? root.panelRoot.passwordPadding : 18
      from: 0
      to: 60
      stepSize: 1
      onModified: function (next) {
        if (root.panelRoot && next !== root.panelRoot.passwordPadding)
          root.panelRoot.setValue("password.padding", next);
      }
    }
    Column {
      width: parent.width / 2 - Style.space(4)
      spacing: Style.space(2)
      PlainText {
        text: root.strings ? root.strings.t("password.fontScale") : ""
      }
      PanelSlider {
        width: parent.width
        bar: root.panelRoot ? root.panelRoot.bar : null
        value: root.panelRoot ? root.panelRoot.passwordFontScale : 1.0
        minimum: 0.5
        maximum: 2
        step: 0.05
        onReleased: function (next) {
          if (root.panelRoot)
            root.panelRoot.setValue("password.fontScale", Math.round(next * 100) / 100);
        }
      }
    }
  }

  Column {
    width: parent.width
    spacing: Style.space(6)
    PanelSectionHeader {
      width: parent.width
      text: root.strings ? root.strings.t("password.colors") : ""
    }

    Row {
      width: parent.width
      spacing: Style.space(8)
      Column {
        width: parent.width / 2 - Style.space(4)
        spacing: Style.space(2)
        PlainText {
          text: root.strings ? root.strings.t("password.background") : ""
        }
        TextField {
          id: bgField
          width: parent.width
          text: root.panelRoot ? root.panelRoot.passwordBackgroundColor : ""
          placeholderText: root.strings ? root.strings.t("password.themeColor") : ""
          onEditingFinished: {
            if (root.panelRoot && text !== root.panelRoot.passwordBackgroundColor)
              root.panelRoot.setValue("password.background", text);
          }
        }
      }
      Column {
        width: parent.width / 2 - Style.space(4)
        spacing: Style.space(2)
        PlainText {
          text: root.strings ? root.strings.t("password.borderColor") : ""
        }
        TextField {
          id: borderField
          width: parent.width
          text: root.panelRoot ? root.panelRoot.passwordBorderColorValue : ""
          placeholderText: root.strings ? root.strings.t("password.themeColor") : ""
          onEditingFinished: {
            if (root.panelRoot && text !== root.panelRoot.passwordBorderColorValue)
              root.panelRoot.setValue("password.borderColor", text);
          }
        }
      }
    }

    Row {
      width: parent.width
      spacing: Style.space(8)
      Column {
        width: parent.width / 2 - Style.space(4)
        spacing: Style.space(2)
        PlainText {
          text: root.strings ? root.strings.t("password.textColor") : ""
        }
        TextField {
          id: textField
          width: parent.width
          text: root.panelRoot ? root.panelRoot.passwordTextColorValue : ""
          placeholderText: root.strings ? root.strings.t("password.themeColor") : ""
          onEditingFinished: {
            if (root.panelRoot && text !== root.panelRoot.passwordTextColorValue)
              root.panelRoot.setValue("password.textColor", text);
          }
        }
      }
      Column {
        width: parent.width / 2 - Style.space(4)
        spacing: Style.space(2)
        PlainText {
          text: root.strings ? root.strings.t("password.placeholderColor") : ""
        }
        TextField {
          id: placeholderField
          width: parent.width
          text: root.panelRoot ? root.panelRoot.passwordPlaceholderColorValue : ""
          placeholderText: root.strings ? root.strings.t("password.themeColor") : ""
          onEditingFinished: {
            if (root.panelRoot && text !== root.panelRoot.passwordPlaceholderColorValue)
              root.panelRoot.setValue("password.placeholderColor", text);
          }
        }
      }
    }
  }
}
