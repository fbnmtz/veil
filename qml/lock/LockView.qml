import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

Item {
  id: root

  property string backgroundPath: ""
  property string videoPosterPath: ""
  property int backgroundVersion: 0
  property size wallpaperDecodeSize: Qt.size(0, 0)
  property bool fingerprintConfigured: false
  property bool fingerprintUnavailable: false
  property bool authenticatingPassword: false
  property string failureMessage: ""
  property int failedAttempts: 0
  property bool inputEnabled: true
  property bool loadBackground: true
  property string passwordText: ""
  property bool syncingPasswordText: false

  // Injected by Service.qml: user config, stats, and resolved user profile.
  property var config: null
  property var stats: null
  property string userUsername: ""
  property string userFullName: ""
  property string userAutoAvatarPath: ""
  readonly property int userSpacing: {
    var raw = root.config && root.config.user ? Number(root.config.user.spacing) : 16;
    return isFinite(raw) ? Math.max(4, Math.min(64, Math.round(raw))) : 16;
  }

  // No pre-configured models; zones use the default layout.
  function zoneGeometry(name) {
    return null;
  }

  onLoadBackgroundChanged: {
    if (stats)
      stats.active = root.loadBackground;
    if (root.loadBackground && stats)
      stats.refreshAll();
  }

  readonly property string placeholderText: Commons.I18n.t("lock.enterPassword")
  readonly property var passwordConfig: root.config && root.config.password ? root.config.password : ({})
  readonly property string passwordStyle: String(root.passwordConfig.style || "outline")
  readonly property int fieldWidth: root.clampInt(root.passwordConfig.width, 381, 200, 1200)
  readonly property int fieldHeight: root.clampInt(root.passwordConfig.height, 67, 32, 200)
  readonly property int outlineThickness: {
    var w = root.passwordConfig.borderWidth;
    if (w === undefined || w === null || !isFinite(Number(w)) || Number(w) < 0)
      return root.passwordDefaultBorderWidth;
    return Math.max(0, Math.round(Number(w)));
  }
  readonly property int passwordDefaultBorderWidth: {
    switch (root.passwordStyle) {
    case "minimal": return 0;
    case "underline": return 2;
    case "filled": return 0;
    case "glass": return 1;
    default: return 3;
    }
  }
  readonly property real passwordRadius: {
    var r = root.passwordConfig.radius;
    if (r !== undefined && r !== null && isFinite(Number(r)) && Number(r) >= 0)
      return Number(r);
    // -1 = follow theme; "pill" => fully rounded
    if (root.passwordStyle === "pill")
      return root.fieldHeight / 2;
    return Style.cornerRadius;
  }
  readonly property int passwordPadding: root.clampInt(root.passwordConfig.padding, 18, 0, 60)
  readonly property real passwordFontScale: {
    var v = Number(root.passwordConfig.fontScale);
    return isFinite(v) ? Math.max(0.5, Math.min(2.0, v)) : 1.0;
  }
  readonly property color passwordBackground: {
    var c = String(root.passwordConfig.background || "");
    if (c.length > 0)
      return c;
    // style-specific default fill
    switch (root.passwordStyle) {
    case "filled": return Commons.Color.lock.background;
    case "glass": return Qt.rgba(Commons.Color.lock.background.r, Commons.Color.lock.background.g, Commons.Color.lock.background.b, Math.max(0.0, Commons.Color.lock.background.a * 0.6));
    case "minimal":
    case "underline": return "transparent";
    default: return Commons.Color.lock.background;
    }
  }
  readonly property color passwordBorderColor: {
    var c = String(root.passwordConfig.borderColor || "");
    if (c.length > 0)
      return c;
    return root.errorState ? Commons.Color.lock.borderError : Commons.Color.lock.borderActive;
  }
  readonly property color passwordTextColor: {
    var c = String(root.passwordConfig.textColor || "");
    return c.length > 0 ? c : Commons.Color.lock.text;
  }
  readonly property color passwordPlaceholderColor: {
    var c = String(root.passwordConfig.placeholderColor || "");
    return c.length > 0 ? c : Commons.Color.lock.placeholder;
  }
  readonly property color passwordTextErrorColor: {
    var c = String(root.passwordConfig.textColor || "");
    return c.length > 0 ? c : Commons.Color.lock.textError;
  }

  function clampInt(value, fallback, lo, hi) {
    var n = Number(value);
    if (!isFinite(n))
      return fallback;
    return Math.max(lo, Math.min(hi, Math.round(n)));
  }

  readonly property int fieldFontSize: Math.round(Style.font.heading * 1.125 * root.passwordFontScale)
  readonly property int passwordDotFontSize: Math.round(Style.font.heading * 1.33 * root.passwordFontScale)
  readonly property int passwordDotLetterSpacing: Math.round(Style.font.heading * 0.19)
  // Space to keep clear on each side of the field for the fingerprint icon
  // (icon width plus a gap) so the centered dots never run under it.
  readonly property real fingerprintReserve: fingerprintConfigured ? Math.round(fingerprintIcon.implicitWidth + 12) : 0
  readonly property real passwordDotScale: dotMetrics.advanceWidth > 0 ? Math.min(1, (passwordInput.width - 4) / dotMetrics.advanceWidth) : 1
  readonly property bool showPasswordCursor: inputEnabled && !authenticatingPassword && failureMessage.length === 0
  readonly property bool errorState: failureMessage.length > 0
  readonly property var inputBorderSpec: {
    var color = root.passwordBorderColor;
    var w = root.outlineThickness;
    // explicit custom border color overrides theme tokens; error still wins
    if (root.errorState)
      color = (root.passwordConfig.borderColor && String(root.passwordConfig.borderColor).length > 0) ? root.passwordBorderColor : Commons.Color.lock.borderError;
    switch (root.passwordStyle) {
    case "minimal":
      return Border.none();
    case "underline":
      return Border.flat(color, [0, 0, w > 0 ? w : 2, 0]);
    case "filled":
      return w > 0 ? Border.flat(color, w) : Border.none();
    default:
      return Border.flat(color, w);
    }
  }

  readonly property real scrimDim: {
    var value = root.config ? Number(root.config.background.dim) : 0.35;
    return isFinite(value) ? Math.max(0, Math.min(1, value)) : 0.35;
  }
  readonly property bool scrimVisible: !root.config || root.config.background.scrim !== false
  readonly property bool glintVisible: root.loadBackground && !Style.reduceMotion && (!root.config || (root.config.animations.enabled !== false && root.config.animations.glint !== false && root.config.background.animation === "glint"))

  signal submitPassword(string password)
  signal passwordTextEdited(string password)
  signal clearFailureRequested
  signal wakeRequested

  function forcePasswordFocus() {
    passwordInput.forceActiveFocus();
  }

  function clearPassword() {
    passwordTextEdited("");
  }

  function dropsAutoRepeat(key) {
    return key !== Qt.Key_Backspace && key !== Qt.Key_Delete;
  }

  function syncPasswordText() {
    if (passwordInput.text === passwordText)
      return;
    syncingPasswordText = true;
    passwordInput.text = passwordText;
    syncingPasswordText = false;
  }

  function restorePasswordFocus() {
    if (inputEnabled && passwordInput.enabled && !passwordInput.activeFocus)
      forcePasswordFocus();
  }

  onPasswordTextChanged: syncPasswordText()
  onInputEnabledChanged: {
    if (inputEnabled)
      Qt.callLater(forcePasswordFocus);
  }

  Window.onActiveFocusItemChanged: Qt.callLater(restorePasswordFocus)
  Component.onCompleted: {
    syncPasswordText();
    if (inputEnabled)
      Qt.callLater(forcePasswordFocus);
  }

  TextMetrics {
    id: dotMetrics
    font.family: Style.font.family
    font.pixelSize: root.passwordDotFontSize
    font.letterSpacing: root.passwordDotLetterSpacing
    text: "●".repeat(passwordInput.text.length)
  }

  Rectangle {
    anchors.fill: parent
    color: Commons.Color.background

    VideoLayer {
      id: backgroundLayer
      anchors.fill: parent
      active: root.loadBackground
      config: root.config
      imagePath: root.backgroundPath
      posterPath: root.videoPosterPath
      imageVersion: root.backgroundVersion
      decodeSize: root.wallpaperDecodeSize
    }

    Rectangle {
      anchors.fill: parent
      visible: root.scrimVisible
      gradient: Gradient {
        GradientStop {
          position: 0.0
          color: "transparent"
        }
        GradientStop {
          position: 0.55
          color: Qt.rgba(0, 0, 0, root.scrimDim * 0.18)
        }
        GradientStop {
          position: 1.0
          color: Qt.rgba(0, 0, 0, root.scrimDim)
        }
      }
    }

    Rectangle {
      id: glint
      anchors.top: parent.top
      anchors.bottom: parent.bottom
      width: Math.max(1, Math.round(parent.width * 0.35))
      visible: root.glintVisible
      onVisibleChanged: {
        if (visible)
          glintStart.restart();
        else {
          glintStart.stop();
          glintAnimation.stop();
        }
      }
      gradient: Gradient {
        GradientStop {
          position: 0.0
          color: Qt.rgba(1, 1, 1, 0)
        }
        GradientStop {
          position: 0.5
          color: Qt.rgba(1, 1, 1, 0.05)
        }
        GradientStop {
          position: 1.0
          color: Qt.rgba(1, 1, 1, 0)
        }
      }
    }

    MouseArea {
      anchors.fill: parent
      hoverEnabled: true
      onClicked: {
        root.wakeRequested();
        root.forcePasswordFocus();
      }
      onPositionChanged: root.wakeRequested()
    }

    Zone {
      name: "top-left"
      geometry: root.zoneGeometry("top-left")
      config: root.config
      stats: root.stats
      lockConfig: root.config
      active: root.loadBackground
    }
    Zone {
      name: "top-center"
      geometry: root.zoneGeometry("top-center")
      config: root.config
      stats: root.stats
      lockConfig: root.config
      active: root.loadBackground
    }
    Zone {
      name: "top-right"
      geometry: root.zoneGeometry("top-right")
      config: root.config
      stats: root.stats
      lockConfig: root.config
      active: root.loadBackground
    }
    Zone {
      name: "left"
      geometry: root.zoneGeometry("left")
      config: root.config
      stats: root.stats
      lockConfig: root.config
      active: root.loadBackground
    }
    Zone {
      name: "right"
      geometry: root.zoneGeometry("right")
      config: root.config
      stats: root.stats
      lockConfig: root.config
      active: root.loadBackground
    }
    Zone {
      name: "belly"
      geometry: root.zoneGeometry("belly")
      config: root.config
      stats: root.stats
      lockConfig: root.config
      active: root.loadBackground
    }
    Zone {
      name: "bottom-left"
      geometry: root.zoneGeometry("bottom-left")
      config: root.config
      stats: root.stats
      lockConfig: root.config
      active: root.loadBackground
    }
    Zone {
      name: "bottom-center"
      geometry: root.zoneGeometry("bottom-center")
      config: root.config
      stats: root.stats
      lockConfig: root.config
      active: root.loadBackground
    }
    Zone {
      name: "bottom-right"
      geometry: root.zoneGeometry("bottom-right")
      config: root.config
      stats: root.stats
      lockConfig: root.config
      active: root.loadBackground
    }

    UserBadge {
      id: userBadge
      anchors.bottom: inputField.top
      anchors.bottomMargin: root.userSpacing
      anchors.horizontalCenter: inputField.horizontalCenter
      config: root.config
      username: root.userUsername
      fullName: root.userFullName
      autoAvatarPath: root.userAutoAvatarPath
    }

    BorderSurface {
      id: inputField
      width: root.fieldWidth
      height: root.fieldHeight
      anchors.centerIn: parent
      color: root.passwordBackground
      borderSpec: root.inputBorderSpec
      radius: root.passwordRadius
      clip: true

      TextInput {
        id: passwordInput
        anchors.fill: parent
        anchors.topMargin: inputField.borderTop + root.passwordPadding
        anchors.rightMargin: inputField.borderRight + root.passwordPadding + root.fingerprintReserve
        anchors.bottomMargin: inputField.borderBottom + root.passwordPadding
        anchors.leftMargin: inputField.borderLeft + root.passwordPadding + root.fingerprintReserve
        verticalAlignment: TextInput.AlignVCenter
        horizontalAlignment: TextInput.AlignHCenter
        activeFocusOnPress: true
        clip: true
        enabled: root.inputEnabled && !root.authenticatingPassword
        readOnly: root.authenticatingPassword
        echoMode: TextInput.Password
        passwordCharacter: "\u25CF"
        passwordMaskDelay: 0
        color: root.passwordTextColor
        selectionColor: Commons.Color.lock.selection
        selectedTextColor: root.passwordTextColor
        font.family: Style.font.family
        font.pixelSize: text.length > 0 ? Math.max(1, Math.floor(root.passwordDotFontSize * root.passwordDotScale)) : root.fieldFontSize
        font.letterSpacing: text.length > 0 ? root.passwordDotLetterSpacing * root.passwordDotScale : 0
        cursorVisible: activeFocus && root.showPasswordCursor && text.length > 0
        cursorDelegate: Rectangle {
          width: 2
          color: root.passwordTextColor
          visible: passwordInput.cursorVisible
        }

        onTextChanged: {
          if (!root.syncingPasswordText)
            root.passwordTextEdited(text);
          if (text.length > 0)
            root.wakeRequested();
          if (text.length > 0 && root.failureMessage.length > 0)
            root.clearFailureRequested();
        }

        onAccepted: {
          var submitted = root.passwordText;
          root.passwordTextEdited("");
          if (submitted.length > 0)
            root.submitPassword(submitted);
        }

        Keys.onPressed: function (event) {
          root.wakeRequested();
          if (event.isAutoRepeat && root.dropsAutoRepeat(event.key)) {
            event.accepted = true;
            return;
          }
          if (event.key === Qt.Key_Escape || (event.modifiers & Qt.ControlModifier && event.key === Qt.Key_U)) {
            root.passwordTextEdited("");
            event.accepted = true;
          }
        }
      }

      Text {
        textFormat: Text.PlainText
        anchors.fill: passwordInput
        text: root.authenticatingPassword ? Commons.I18n.t("lock.checking") : (root.failureMessage.length > 0 ? root.failureMessage : root.placeholderText)
        visible: passwordInput.text.length === 0
        color: root.authenticatingPassword ? root.passwordTextColor : (root.failureMessage.length > 0 ? root.passwordTextErrorColor : root.passwordPlaceholderColor)
        font.family: Style.font.family
        font.pixelSize: root.fieldFontSize
        font.italic: !root.authenticatingPassword && root.failureMessage.length > 0
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
      }

      Text {
        id: fingerprintIcon
        objectName: "fingerprintIndicator"
        textFormat: Text.PlainText
        anchors.right: parent.right
        anchors.rightMargin: inputField.borderRight + 18
        anchors.verticalCenter: parent.verticalCenter
        visible: root.fingerprintConfigured
        text: root.fingerprintUnavailable ? "󰺱" : "󰈷"
        color: root.fingerprintUnavailable ? Commons.Color.lock.textError : Commons.Color.lock.placeholder
        font.family: Style.font.family
        font.pixelSize: Math.round(root.fieldFontSize * 1.1)
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
      }
    }

    Text {
      objectName: "fingerprintUnavailableNotice"
      textFormat: Text.PlainText
      anchors.top: inputField.bottom
      anchors.topMargin: 18
      anchors.horizontalCenter: inputField.horizontalCenter
      visible: root.fingerprintConfigured && root.fingerprintUnavailable
      text: Commons.I18n.t("lock.fingerprintUnavailable")
      color: Commons.Color.lock.textError
      font.family: Style.font.family
      font.pixelSize: Style.font.heading
      font.italic: true
      horizontalAlignment: Text.AlignHCenter
    }
  }

  Timer {
    id: glintStart
    interval: 300
    repeat: false
    onTriggered: {
      glintAnimation.from = -glint.width;
      glintAnimation.to = root.width;
      glintAnimation.start();
    }
  }

  NumberAnimation {
    id: glintAnimation
    target: glint
    property: "x"
    duration: Style.duration(9000)
    loops: Animation.Infinite
  }
}
