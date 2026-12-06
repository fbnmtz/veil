import QtQuick
import QtQuick.Controls
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "../lock" as Lock

Column {
  id: root

  property var panelRoot: null
  property var strings: null
  readonly property bool inputFocused: customNameField.activeFocus || avatarPathField.activeFocus || bgField.activeFocus || borderField.activeFocus || textField.activeFocus

  spacing: Style.space(8)

  PanelSectionHeader {
    width: parent.width
    text: root.strings ? root.strings.t("section.user") : ""
  }

  PlainText {
    width: parent.width
    wrapMode: Text.WordWrap
    text: root.strings ? root.strings.t("user.hint") : ""
  }

  Toggle {
    width: parent.width
    label: root.strings ? root.strings.t("user.enable") : ""
    description: root.strings ? root.strings.t("user.enableHint") : ""
    checked: root.panelRoot ? root.panelRoot.userEnabled : false
    foreground: Commons.Color.popups.text
    accent: Commons.Color.accent
    onClicked: if (root.panelRoot) root.panelRoot.setValue("user.enabled", !root.panelRoot.userEnabled)
  }

  Toggle {
    width: parent.width
    label: root.strings ? root.strings.t("user.showAvatar") : ""
    checked: root.panelRoot ? root.panelRoot.userShowAvatar : true
    foreground: Commons.Color.popups.text
    accent: Commons.Color.accent
    onClicked: if (root.panelRoot) root.panelRoot.setValue("user.showAvatar", !root.panelRoot.userShowAvatar)
  }

  Toggle {
    width: parent.width
    label: root.strings ? root.strings.t("user.showName") : ""
    checked: root.panelRoot ? root.panelRoot.userShowName : true
    foreground: Commons.Color.popups.text
    accent: Commons.Color.accent
    onClicked: if (root.panelRoot) root.panelRoot.setValue("user.showName", !root.panelRoot.userShowName)
  }

  PanelSectionHeader {
    width: parent.width
    text: root.strings ? root.strings.t("user.styleSection") : ""
  }

  PlainText {
    width: parent.width
    text: root.strings ? root.strings.t("user.layout") : ""
  }

  ButtonGroup {
    width: parent.width
    options: [
      { value: "above", label: root.strings ? root.strings.t("user.layout.above") : "", icon: "󰘖" },
      { value: "card", label: root.strings ? root.strings.t("user.layout.card") : "", icon: "󰋫" },
      { value: "compact", label: root.strings ? root.strings.t("user.layout.compact") : "", icon: "󰕮" }
    ]
    value: root.panelRoot ? root.panelRoot.userLayout : "above"
    onChanged: function (next) {
      if (root.panelRoot)
        root.panelRoot.setValue("user.layout", next);
    }
  }

  PlainText {
    width: parent.width
    text: root.strings ? root.strings.t("user.avatarShape") : ""
  }

  ButtonGroup {
    width: parent.width
    options: [
      { value: "circle", label: root.strings ? root.strings.t("user.shape.circle") : "", icon: "󰝥" },
      { value: "rounded", label: root.strings ? root.strings.t("user.shape.rounded") : "", icon: "󰝣" },
      { value: "square", label: root.strings ? root.strings.t("user.shape.square") : "", icon: "󰝤" }
    ]
    value: root.panelRoot ? root.panelRoot.userAvatarShape : "circle"
    onChanged: function (next) {
      if (root.panelRoot)
        root.panelRoot.setValue("user.avatarShape", next);
    }
  }

  Row {
    width: parent.width
    spacing: Style.space(8)
    NumberField {
      width: parent.width / 2 - Style.space(4)
      fieldWidth: parent.width / 2 - Style.space(4)
      label: root.strings ? root.strings.t("user.avatarSize") : ""
      value: root.panelRoot ? root.panelRoot.userAvatarSize : 88
      from: 40
      to: 180
      stepSize: 4
      onModified: function (next) {
        if (root.panelRoot && next !== root.panelRoot.userAvatarSize)
          root.panelRoot.setValue("user.avatarSize", next);
      }
    }
    NumberField {
      width: parent.width / 2 - Style.space(4)
      fieldWidth: parent.width / 2 - Style.space(4)
      label: root.strings ? root.strings.t("user.borderWidth") : ""
      value: root.panelRoot ? root.panelRoot.userBorderWidth : 2
      from: 0
      to: 8
      stepSize: 1
      onModified: function (next) {
        if (root.panelRoot && next !== root.panelRoot.userBorderWidth)
          root.panelRoot.setValue("user.borderWidth", next);
      }
    }
  }

  Row {
    width: parent.width
    spacing: Style.space(8)
    NumberField {
      width: parent.width / 2 - Style.space(4)
      fieldWidth: parent.width / 2 - Style.space(4)
      label: root.strings ? root.strings.t("user.spacing") : ""
      value: root.panelRoot ? root.panelRoot.userSpacing : 16
      from: 4
      to: 64
      stepSize: 2
      onModified: function (next) {
        if (root.panelRoot && next !== root.panelRoot.userSpacing)
          root.panelRoot.setValue("user.spacing", next);
      }
    }
    Column {
      width: parent.width / 2 - Style.space(4)
      spacing: Style.space(2)
      PlainText {
        text: root.strings ? root.strings.t("user.fontScale") : ""
      }
      PanelSlider {
        width: parent.width
        bar: root.panelRoot ? root.panelRoot.bar : null
        value: root.panelRoot ? root.panelRoot.userFontScale : 1.0
        minimum: 0.6
        maximum: 2.0
        step: 0.05
        onReleased: function (next) {
          if (root.panelRoot)
            root.panelRoot.setValue("user.fontScale", Math.round(next * 100) / 100);
        }
      }
    }
  }

  PanelSectionHeader {
    width: parent.width
    text: root.strings ? root.strings.t("user.identitySection") : ""
  }

  PlainText {
    width: parent.width
    text: root.strings ? root.strings.t("user.nameMode") : ""
  }

  ButtonGroup {
    width: parent.width
    options: [
      { value: "auto", label: root.strings ? root.strings.t("user.nameMode.auto") : "", icon: "󰀄" },
      { value: "username", label: root.strings ? root.strings.t("user.nameMode.username") : "", icon: "󰀉" },
      { value: "custom", label: root.strings ? root.strings.t("user.nameMode.custom") : "", icon: "󰏫" }
    ]
    value: root.panelRoot ? root.panelRoot.userNameMode : "auto"
    onChanged: function (next) {
      if (root.panelRoot)
        root.panelRoot.setValue("user.nameMode", next);
    }
  }

  Column {
    width: parent.width
    visible: root.panelRoot ? root.panelRoot.userNameMode === "custom" : false
    spacing: Style.space(4)
    PlainText {
      width: parent.width
      text: root.strings ? root.strings.t("user.customName") : ""
    }
    TextField {
      id: customNameField
      width: parent.width
      text: root.panelRoot ? root.panelRoot.userCustomName : ""
      placeholderText: root.panelRoot ? root.panelRoot.detectedUsername : ""
      onEditingFinished: {
        if (root.panelRoot && text !== root.panelRoot.userCustomName)
          root.panelRoot.setValue("user.customName", text);
      }
    }
  }

  Column {
    width: parent.width
    spacing: Style.space(4)
    PlainText {
      width: parent.width
      text: root.strings ? root.strings.t("user.avatarPath") : ""
    }
    TextField {
      id: avatarPathField
      width: parent.width
      text: root.panelRoot ? root.panelRoot.userAvatarPath : ""
      placeholderText: root.strings ? root.strings.t("user.avatarPathPlaceholder") : ""
      onEditingFinished: {
        if (root.panelRoot && text !== root.panelRoot.userAvatarPath)
          root.panelRoot.setValue("user.avatarPath", text);
      }
    }
    PlainText {
      width: parent.width
      wrapMode: Text.WordWrap
      text: root.strings ? root.strings.t("user.avatarPathHint") : ""
    }
  }

  PanelSectionHeader {
    width: parent.width
    text: root.strings ? root.strings.t("user.colors") : ""
  }

  Row {
    width: parent.width
    spacing: Style.space(8)
    Column {
      width: parent.width / 2 - Style.space(4)
      spacing: Style.space(2)
      PlainText {
        text: root.strings ? root.strings.t("user.background") : ""
      }
      TextField {
        id: bgField
        width: parent.width
        text: root.panelRoot ? root.panelRoot.userBackgroundColor : ""
        placeholderText: root.strings ? root.strings.t("password.themeColor") : ""
        onEditingFinished: {
          if (root.panelRoot && text !== root.panelRoot.userBackgroundColor)
            root.panelRoot.setValue("user.background", text);
        }
      }
    }
    Column {
      width: parent.width / 2 - Style.space(4)
      spacing: Style.space(2)
      PlainText {
        text: root.strings ? root.strings.t("user.borderColor") : ""
      }
      TextField {
        id: borderField
        width: parent.width
        text: root.panelRoot ? root.panelRoot.userBorderColor : ""
        placeholderText: root.strings ? root.strings.t("password.themeColor") : ""
        onEditingFinished: {
          if (root.panelRoot && text !== root.panelRoot.userBorderColor)
            root.panelRoot.setValue("user.borderColor", text);
        }
      }
    }
  }

  Column {
    width: parent.width
    spacing: Style.space(2)
    PlainText {
      text: root.strings ? root.strings.t("user.textColor") : ""
    }
    TextField {
      id: textField
      width: parent.width
      text: root.panelRoot ? root.panelRoot.userTextColor : ""
      placeholderText: root.strings ? root.strings.t("password.themeColor") : ""
      onEditingFinished: {
        if (root.panelRoot && text !== root.panelRoot.userTextColor)
          root.panelRoot.setValue("user.textColor", text);
      }
    }
  }

  PanelSectionHeader {
    width: parent.width
    visible: root.panelRoot ? root.panelRoot.userEnabled : false
    text: root.strings ? root.strings.t("user.preview") : ""
  }

  Rectangle {
    width: parent.width
    visible: root.panelRoot ? root.panelRoot.userEnabled : false
    radius: Style.cornerRadius
    color: Commons.Color.lock.background
    border.width: Math.max(1, Style.space(1))
    border.color: Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.16)
    implicitHeight: badgePreview.implicitHeight + Style.space(24)

    Lock.UserBadge {
      id: badgePreview
      anchors.centerIn: parent
      config: root.panelRoot ? root.panelRoot.cfg : null
      username: root.panelRoot ? root.panelRoot.detectedUsername : ""
      fullName: root.panelRoot ? root.panelRoot.detectedFullName : ""
      autoAvatarPath: root.panelRoot ? root.panelRoot.detectedAvatarPath : ""
    }
  }
}
