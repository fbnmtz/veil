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
  property string subTab: "password"

  readonly property bool inputFocused: pwBgColor.inputFocused || pwBorderColor.inputFocused || pwTextColor.inputFocused || pwPlaceholderColor.inputFocused || customNameField.activeFocus || userBgColor.inputFocused || userBorderColor.inputFocused || userTextColor.inputFocused

  readonly property string pwStyle: root.panelRoot ? root.panelRoot.passwordStyle : "outline"
  readonly property int pwWidth: root.panelRoot ? root.panelRoot.passwordWidth : 381
  readonly property int pwHeight: root.panelRoot ? root.panelRoot.passwordHeight : 67
  readonly property int pwBorderWidth: {
    var w = root.panelRoot ? root.panelRoot.passwordBorderWidth : 3;
    if (w >= 0)
      return w;
    switch (root.pwStyle) {
    case "minimal": return 0;
    case "underline": return 2;
    case "filled": return 0;
    case "glass": return 1;
    default: return 3;
    }
  }
  readonly property real pwRadius: {
    var r = root.panelRoot ? root.panelRoot.passwordRadius : -1;
    if (r >= 0)
      return r;
    if (root.pwStyle === "pill")
      return Math.min(root.pwHeight, 54) / 2;
    return Style.cornerRadius;
  }
  readonly property color pwBg: {
    var c = root.panelRoot ? root.panelRoot.passwordBackgroundColor : "";
    if (c.length > 0)
      return c;
    switch (root.pwStyle) {
    case "glass": return Qt.rgba(Commons.Color.lock.background.r, Commons.Color.lock.background.g, Commons.Color.lock.background.b, Math.max(0.0, Commons.Color.lock.background.a * 0.6));
    case "minimal":
    case "underline": return "transparent";
    default: return Commons.Color.lock.background;
    }
  }
  readonly property color pwBorder: {
    var c = root.panelRoot ? root.panelRoot.passwordBorderColorValue : "";
    return c.length > 0 ? c : Commons.Color.lock.borderActive;
  }
  readonly property color pwPlaceholder: {
    var c = root.panelRoot ? root.panelRoot.passwordPlaceholderColorValue : "";
    return c.length > 0 ? c : Commons.Color.lock.placeholder;
  }
  readonly property var pwBorderSpec: {
    switch (root.pwStyle) {
    case "minimal": return Border.none();
    case "underline": return Border.flat(root.pwBorder, [0, 0, root.pwBorderWidth > 0 ? root.pwBorderWidth : 2, 0]);
    case "filled": return root.pwBorderWidth > 0 ? Border.flat(root.pwBorder, root.pwBorderWidth) : Border.none();
    default: return Border.flat(root.pwBorder, root.pwBorderWidth);
    }
  }

  spacing: Style.space(8)

  // Shared live centerpiece preview (UserBadge + Password box)
  Rectangle {
    id: previewStage
    width: parent.width
    radius: Style.cornerRadius
    clip: true
    color: Commons.Color.lock.background
    border.width: Math.max(1, Style.space(1))
    border.color: Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.16)
    implicitHeight: previewCol.implicitHeight + Style.space(26)

    Image {
      anchors.fill: parent
      fillMode: Image.PreserveAspectCrop
      opacity: 0.42
      asynchronous: true
      source: {
        if (!root.panelRoot)
          return "";
        if (root.panelRoot.vendorEnabled && root.panelRoot.vendorPreviewImagePath.length > 0)
          return Commons.Util.fileUrl(root.panelRoot.vendorPreviewImagePath);
        if (root.panelRoot.backgroundImagePath.length > 0)
          return Commons.Util.fileUrl(root.panelRoot.backgroundImagePath);
        return Commons.Util.fileUrl(root.panelRoot.stateHome + "/omarchy/current/background");
      }
    }

    Column {
      id: previewCol
      anchors.centerIn: parent
      spacing: root.panelRoot ? Math.min(28, Math.max(4, root.panelRoot.userSpacing)) : 12

      Lock.UserBadge {
        anchors.horizontalCenter: parent.horizontalCenter
        config: root.panelRoot ? root.panelRoot.cfg : null
        username: root.panelRoot ? root.panelRoot.detectedUsername : ""
        fullName: root.panelRoot ? root.panelRoot.detectedFullName : ""
        autoAvatarPath: root.panelRoot ? root.panelRoot.detectedAvatarPath : ""
      }

      BorderSurface {
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(root.pwWidth, previewStage.width - Style.space(32))
        height: Math.min(root.pwHeight, Style.space(58))
        color: root.pwBg
        borderSpec: root.pwBorderSpec
        radius: root.pwRadius
        clip: true

        Text {
          anchors.centerIn: parent
          textFormat: Text.PlainText
          text: Commons.I18n.t("lock.enterPassword")
          color: root.pwPlaceholder
          font.family: Style.font.family
          font.pixelSize: Math.round(Style.font.body * (root.panelRoot ? root.panelRoot.passwordFontScale : 1.0))
        }
      }
    }
  }

  ButtonGroup {
    width: parent.width
    options: [
      { value: "password", label: root.strings ? root.strings.t("tab.password") : "", icon: "󰌾" },
      { value: "user", label: root.strings ? root.strings.t("tab.user") : "", icon: "󰀄" }
    ]
    value: root.subTab
    onChanged: function (next) {
      root.subTab = next;
    }
  }

  // Sub-tab: Password Box
  Column {
    width: parent.width
    visible: root.subTab === "password"
    spacing: Style.space(8)

    SectionCard {
      width: parent.width

      PanelSectionHeader {
        width: parent.width
        text: root.strings ? root.strings.t("login.shapeSection") : ""
      }

      Dropdown {
        width: parent.width
        showLabel: false
        label: root.strings ? root.strings.t("password.style") : ""
        value: root.pwStyle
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
          width: (parent.width - Style.space(8)) / 2
          fieldWidth: (parent.width - Style.space(8)) / 2
          label: root.strings ? root.strings.t("password.width") : ""
          value: root.pwWidth
          from: 200
          to: 1200
          stepSize: 10
          onModified: function (next) {
            if (root.panelRoot && next !== root.pwWidth)
              root.panelRoot.setValue("password.width", next);
          }
        }
        NumberField {
          width: (parent.width - Style.space(8)) / 2
          fieldWidth: (parent.width - Style.space(8)) / 2
          label: root.strings ? root.strings.t("password.height") : ""
          value: root.pwHeight
          from: 32
          to: 200
          stepSize: 4
          onModified: function (next) {
            if (root.panelRoot && next !== root.pwHeight)
              root.panelRoot.setValue("password.height", next);
          }
        }
      }

      Row {
        width: parent.width
        spacing: Style.space(8)
        NumberField {
          width: (parent.width - Style.space(8)) / 2
          fieldWidth: (parent.width - Style.space(8)) / 2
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
          width: (parent.width - Style.space(8)) / 2
          fieldWidth: (parent.width - Style.space(8)) / 2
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
          width: (parent.width - Style.space(8)) / 2
          fieldWidth: (parent.width - Style.space(8)) / 2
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
          width: (parent.width - Style.space(8)) / 2
          spacing: Style.space(2)
          PlainText {
            text: root.strings ? root.strings.t("password.fontScale") + " · " + Commons.I18n.formatNumber(pwFontSlider.liveValue, 2) + "×" : ""
          }
          PanelSlider {
            id: pwFontSlider
            width: parent.width
            bar: root.panelRoot ? root.panelRoot.bar : null
            value: root.panelRoot ? root.panelRoot.passwordFontScale : 1.0
            minimum: 0.5
            maximum: 2.0
            step: 0.05
            onReleased: function (next) {
              if (root.panelRoot)
                root.panelRoot.setValue("password.fontScale", Math.round(next * 100) / 100);
            }
          }
        }
      }
    }

    SectionCard {
      width: parent.width

      PanelSectionHeader {
        width: parent.width
        text: root.strings ? root.strings.t("password.colors") : ""
      }

      Row {
        width: parent.width
        spacing: Style.space(8)
        ColorPickerRow {
          id: pwBgColor
          width: (parent.width - Style.space(8)) / 2
          label: root.strings ? root.strings.t("password.background") : ""
          value: root.panelRoot ? root.panelRoot.passwordBackgroundColor : ""
          placeholderText: root.strings ? root.strings.t("password.themeColor") : ""
          onEdited: function (next) { if (root.panelRoot) root.panelRoot.setValue("password.background", next); }
        }
        ColorPickerRow {
          id: pwBorderColor
          width: (parent.width - Style.space(8)) / 2
          label: root.strings ? root.strings.t("password.borderColor") : ""
          value: root.panelRoot ? root.panelRoot.passwordBorderColorValue : ""
          placeholderText: root.strings ? root.strings.t("password.themeColor") : ""
          onEdited: function (next) { if (root.panelRoot) root.panelRoot.setValue("password.borderColor", next); }
        }
      }

      Row {
        width: parent.width
        spacing: Style.space(8)
        ColorPickerRow {
          id: pwTextColor
          width: (parent.width - Style.space(8)) / 2
          label: root.strings ? root.strings.t("password.textColor") : ""
          value: root.panelRoot ? root.panelRoot.passwordTextColorValue : ""
          placeholderText: root.strings ? root.strings.t("password.themeColor") : ""
          onEdited: function (next) { if (root.panelRoot) root.panelRoot.setValue("password.textColor", next); }
        }
        ColorPickerRow {
          id: pwPlaceholderColor
          width: (parent.width - Style.space(8)) / 2
          label: root.strings ? root.strings.t("password.placeholderColor") : ""
          value: root.panelRoot ? root.panelRoot.passwordPlaceholderColorValue : ""
          placeholderText: root.strings ? root.strings.t("password.themeColor") : ""
          onEdited: function (next) { if (root.panelRoot) root.panelRoot.setValue("password.placeholderColor", next); }
        }
      }
    }
  }

  // Sub-tab: User Badge
  Column {
    width: parent.width
    visible: root.subTab === "user"
    spacing: Style.space(8)

    SectionCard {
      width: parent.width

      PanelSectionHeader {
        width: parent.width
        text: root.strings ? root.strings.t("user.styleSection") : ""
      }

      Row {
        width: parent.width
        spacing: Style.space(12)

        Row {
          spacing: Style.space(6)
          ToggleSwitch {
            anchors.verticalCenter: parent.verticalCenter
            checked: root.panelRoot ? root.panelRoot.userEnabled : false
            interactive: true
            trackHeight: 18
            foreground: Commons.Color.popups.text
            accent: Commons.Color.accent
            onToggled: if (root.panelRoot) root.panelRoot.setValue("user.enabled", !root.panelRoot.userEnabled)
          }
          PlainText {
            anchors.verticalCenter: parent.verticalCenter
            color: Commons.Color.popups.text
            text: root.strings ? root.strings.t("user.chipEnable") : ""
          }
        }

        Row {
          spacing: Style.space(6)
          ToggleSwitch {
            anchors.verticalCenter: parent.verticalCenter
            checked: root.panelRoot ? root.panelRoot.userShowAvatar : true
            interactive: true
            trackHeight: 18
            foreground: Commons.Color.popups.text
            accent: Commons.Color.accent
            onToggled: if (root.panelRoot) root.panelRoot.setValue("user.showAvatar", !root.panelRoot.userShowAvatar)
          }
          PlainText {
            anchors.verticalCenter: parent.verticalCenter
            color: Commons.Color.popups.text
            text: root.strings ? root.strings.t("user.chipAvatar") : ""
          }
        }

        Row {
          spacing: Style.space(6)
          ToggleSwitch {
            anchors.verticalCenter: parent.verticalCenter
            checked: root.panelRoot ? root.panelRoot.userShowName : true
            interactive: true
            trackHeight: 18
            foreground: Commons.Color.popups.text
            accent: Commons.Color.accent
            onToggled: if (root.panelRoot) root.panelRoot.setValue("user.showName", !root.panelRoot.userShowName)
          }
          PlainText {
            anchors.verticalCenter: parent.verticalCenter
            color: Commons.Color.popups.text
            text: root.strings ? root.strings.t("user.chipName") : ""
          }
        }
      }

      Row {
        width: parent.width
        spacing: Style.space(8)

        Column {
          width: (parent.width - Style.space(8)) / 2
          spacing: Style.space(4)
          PlainText { text: root.strings ? root.strings.t("user.layout") : "" }
          ButtonGroup {
            width: parent.width
            options: [
              { value: "above", label: root.strings ? root.strings.t("user.layout.above") : "" },
              { value: "card", label: root.strings ? root.strings.t("user.layout.card") : "" },
              { value: "compact", label: root.strings ? root.strings.t("user.layout.compact") : "" }
            ]
            value: root.panelRoot ? root.panelRoot.userLayout : "above"
            onChanged: function (next) { if (root.panelRoot) root.panelRoot.setValue("user.layout", next); }
          }
        }

        Column {
          width: (parent.width - Style.space(8)) / 2
          spacing: Style.space(4)
          PlainText { text: root.strings ? root.strings.t("user.avatarShape") : "" }
          ButtonGroup {
            width: parent.width
            options: [
              { value: "circle", label: root.strings ? root.strings.t("user.shape.circle") : "" },
              { value: "rounded", label: root.strings ? root.strings.t("user.shape.rounded") : "" },
              { value: "square", label: root.strings ? root.strings.t("user.shape.square") : "" }
            ]
            value: root.panelRoot ? root.panelRoot.userAvatarShape : "circle"
            onChanged: function (next) { if (root.panelRoot) root.panelRoot.setValue("user.avatarShape", next); }
          }
        }
      }

      Row {
        width: parent.width
        spacing: Style.space(8)
        NumberField {
          width: (parent.width - Style.space(8)) / 2
          fieldWidth: (parent.width - Style.space(8)) / 2
          label: root.strings ? root.strings.t("user.avatarSize") : ""
          value: root.panelRoot ? root.panelRoot.userAvatarSize : 88
          from: 40
          to: 180
          stepSize: 4
          onModified: function (next) { if (root.panelRoot && next !== root.panelRoot.userAvatarSize) root.panelRoot.setValue("user.avatarSize", next); }
        }
        NumberField {
          width: (parent.width - Style.space(8)) / 2
          fieldWidth: (parent.width - Style.space(8)) / 2
          label: root.strings ? root.strings.t("user.borderWidth") : ""
          value: root.panelRoot ? root.panelRoot.userBorderWidth : 2
          from: 0
          to: 8
          stepSize: 1
          onModified: function (next) { if (root.panelRoot && next !== root.panelRoot.userBorderWidth) root.panelRoot.setValue("user.borderWidth", next); }
        }
      }

      Row {
        width: parent.width
        spacing: Style.space(8)
        NumberField {
          width: (parent.width - Style.space(8)) / 2
          fieldWidth: (parent.width - Style.space(8)) / 2
          label: root.strings ? root.strings.t("user.spacing") : ""
          value: root.panelRoot ? root.panelRoot.userSpacing : 16
          from: 4
          to: 64
          stepSize: 2
          onModified: function (next) { if (root.panelRoot && next !== root.panelRoot.userSpacing) root.panelRoot.setValue("user.spacing", next); }
        }
        Column {
          width: (parent.width - Style.space(8)) / 2
          spacing: Style.space(2)
          PlainText {
            text: root.strings ? root.strings.t("user.fontScale") + " · " + Commons.I18n.formatNumber(userFontSlider.liveValue, 2) + "×" : ""
          }
          PanelSlider {
            id: userFontSlider
            width: parent.width
            bar: root.panelRoot ? root.panelRoot.bar : null
            value: root.panelRoot ? root.panelRoot.userFontScale : 1.0
            minimum: 0.6
            maximum: 2.0
            step: 0.05
            onReleased: function (next) { if (root.panelRoot) root.panelRoot.setValue("user.fontScale", Math.round(next * 100) / 100); }
          }
        }
      }
    }

    SectionCard {
      width: parent.width

      PanelSectionHeader {
        width: parent.width
        text: root.strings ? root.strings.t("user.identitySection") : ""
      }

      ButtonGroup {
        width: parent.width
        options: [
          { value: "auto", label: root.strings ? root.strings.t("user.nameMode.auto") : "", icon: "󰀄" },
          { value: "username", label: root.strings ? root.strings.t("user.nameMode.username") : "", icon: "󰀉" },
          { value: "custom", label: root.strings ? root.strings.t("user.nameMode.custom") : "", icon: "󰏫" }
        ]
        value: root.panelRoot ? root.panelRoot.userNameMode : "auto"
        onChanged: function (next) { if (root.panelRoot) root.panelRoot.setValue("user.nameMode", next); }
      }

      TextField {
        id: customNameField
        visible: root.panelRoot ? root.panelRoot.userNameMode === "custom" : false
        width: parent.width
        text: root.panelRoot ? root.panelRoot.userCustomName : ""
        placeholderText: root.panelRoot ? root.panelRoot.detectedUsername : ""
        onEditingFinished: { if (root.panelRoot && text !== root.panelRoot.userCustomName) root.panelRoot.setValue("user.customName", text); }
      }

      FilePickerRow {
        width: parent.width
        label: root.strings ? root.strings.t("user.avatarPath") : ""
        value: root.panelRoot ? root.panelRoot.userAvatarPath : ""
        placeholderText: root.strings ? root.strings.t("fileChooser.avatarPlaceholder") : ""
        browseText: root.strings ? root.strings.t("fileChooser.browse") : ""
        clearTooltip: root.strings ? root.strings.t("fileChooser.clear") : ""
        onBrowseRequested: {
          if (root.panelRoot && root.strings) {
            root.panelRoot.openFileChooser("image", root.strings.t("fileChooser.pickAvatar"), root.panelRoot.userAvatarPath, function (picked) {
              root.panelRoot.setValue("user.avatarPath", picked);
            });
          }
        }
        onClearRequested: {
          if (root.panelRoot)
            root.panelRoot.setValue("user.avatarPath", "");
        }
      }

      PlainText {
        width: parent.width
        wrapMode: Text.WordWrap
        text: root.strings ? root.strings.t("user.avatarPathHint") : ""
      }

      Row {
        width: parent.width
        spacing: Style.space(8)
        ColorPickerRow {
          id: userBgColor
          width: (parent.width - Style.space(16)) / 3
          label: root.strings ? root.strings.t("user.background") : ""
          value: root.panelRoot ? root.panelRoot.userBackgroundColor : ""
          placeholderText: root.strings ? root.strings.t("password.themeColor") : ""
          onEdited: function (next) { if (root.panelRoot) root.panelRoot.setValue("user.background", next); }
        }
        ColorPickerRow {
          id: userBorderColor
          width: (parent.width - Style.space(16)) / 3
          label: root.strings ? root.strings.t("user.borderColor") : ""
          value: root.panelRoot ? root.panelRoot.userBorderColor : ""
          placeholderText: root.strings ? root.strings.t("password.themeColor") : ""
          onEdited: function (next) { if (root.panelRoot) root.panelRoot.setValue("user.borderColor", next); }
        }
        ColorPickerRow {
          id: userTextColor
          width: (parent.width - Style.space(16)) / 3
          label: root.strings ? root.strings.t("user.textColor") : ""
          value: root.panelRoot ? root.panelRoot.userTextColor : ""
          placeholderText: root.strings ? root.strings.t("password.themeColor") : ""
          onEdited: function (next) { if (root.panelRoot) root.panelRoot.setValue("user.textColor", next); }
        }
      }
    }
  }
}
