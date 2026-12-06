import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "../../js/LoginStyles.js" as LoginStyles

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
  property bool animationsPaused: false
  property string passwordText: ""
  property bool syncingPasswordText: false

  // Injected by Service.qml: user config, stats, and resolved user profile.
  property var config: null
  property var stats: null
  property var strings: null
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

  readonly property bool veilEnabled: !root.config || root.config.enabled !== false
  readonly property string uiFontFamily: root.veilEnabled && root.config && root.config.fontFamily && String(root.config.fontFamily).length > 0
    ? String(root.config.fontFamily)
    : Style.font.family
  readonly property string placeholderText: Commons.I18n.t("lock.enterPassword")
  readonly property var passwordConfig: root.config && root.config.password ? root.config.password : ({})
  readonly property var pwSpec: LoginStyles.resolvePasswordSpec(
    root.passwordConfig,
    Commons.Color.lock,
    Style.cornerRadius,
    root.errorState,
    0
  )
  readonly property string passwordStyle: root.veilEnabled ? root.pwSpec.style : "outline"
  readonly property int fieldWidth: root.veilEnabled ? root.pwSpec.width : 381
  readonly property int fieldHeight: root.veilEnabled ? root.pwSpec.height : 67
  readonly property int outlineThickness: root.veilEnabled ? root.pwSpec.borderWidth : 3
  readonly property real passwordRadius: root.veilEnabled ? root.pwSpec.radius : Style.cornerRadius
  readonly property int passwordPadding: root.veilEnabled ? root.pwSpec.padding : 0
  readonly property real passwordFontScale: root.veilEnabled ? root.pwSpec.fontScale : 1.0
  readonly property color passwordBackground: root.veilEnabled ? root.pwSpec.background : Commons.Color.lock.background
  readonly property color passwordBorderColor: root.veilEnabled ? root.pwSpec.borderColor : (root.errorState ? Commons.Color.lock.borderError : Commons.Color.lock.borderActive)
  readonly property color passwordTextColor: root.veilEnabled ? root.pwSpec.textColor : Commons.Color.lock.text
  readonly property color passwordPlaceholderColor: root.veilEnabled ? root.pwSpec.placeholderColor : Commons.Color.lock.placeholder
  readonly property color passwordTextErrorColor: root.veilEnabled ? root.pwSpec.textColor : Commons.Color.lock.textError

  readonly property int fieldFontSize: Math.round(Style.font.heading * 1.125 * root.passwordFontScale)
  readonly property int passwordDotFontSize: Math.round(Style.font.heading * 1.33 * root.passwordFontScale)
  readonly property int passwordDotLetterSpacing: Math.round(Style.font.heading * 0.19)
  readonly property bool arrowVisible: root.veilEnabled && root.pwSpec.showArrow && !root.fingerprintConfigured
  readonly property real arrowReserve: root.arrowVisible ? Math.round(arrowHint.implicitWidth + 12) : 0
  readonly property bool leftAlignedInput: root.veilEnabled && root.pwSpec.inputAlign === "left"
  // Space to keep clear on each side of the field for the fingerprint or OS submit icon
  // so centered dots never run under it.
  readonly property real fingerprintReserve: fingerprintConfigured ? Math.round(fingerprintIcon.implicitWidth + 12) : (!root.leftAlignedInput ? root.arrowReserve : 0)
  readonly property real passwordDotScale: dotMetrics.advanceWidth > 0 ? Math.min(1, (passwordInput.width - 4) / dotMetrics.advanceWidth) : 1
  readonly property bool showPasswordCursor: inputEnabled && !authenticatingPassword && failureMessage.length === 0
  readonly property bool errorState: failureMessage.length > 0
  readonly property var inputBorderSpec: {
    if (!root.veilEnabled) {
      return root.errorState
        ? Border.surfaceSpec("lock", "border-error", Commons.Color.lock.borderError, root.outlineThickness, "border-alpha")
        : Border.surfaceSpec("lock", "border-active", Commons.Color.lock.borderActive, root.outlineThickness, "border-alpha");
    }
    var e = root.pwSpec.borderEdges;
    if (e[0] === 0 && e[1] === 0 && e[2] === 0 && e[3] === 0)
      return Border.none();
    return Border.flat(root.passwordBorderColor, e);
  }

  readonly property real scrimDim: {
    var value = root.config ? Number(root.config.background.dim) : 0.35;
    return isFinite(value) ? Math.max(0, Math.min(1, value)) : 0.35;
  }
  readonly property bool scrimVisible: root.veilEnabled && (!root.config || root.config.background.scrim !== false)
  readonly property bool glintVisible: root.veilEnabled && root.loadBackground && !root.animationsPaused && !Style.reduceMotion && (!root.config || (root.config.animations.enabled !== false && root.config.animations.glint !== false && root.config.background.animation === "glint"))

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
      strings: root.strings
      lockConfig: root.config
      active: root.loadBackground
    }
    Zone {
      name: "top-center"
      geometry: root.zoneGeometry("top-center")
      config: root.config
      stats: root.stats
      strings: root.strings
      lockConfig: root.config
      active: root.loadBackground
    }
    Zone {
      name: "top-right"
      geometry: root.zoneGeometry("top-right")
      config: root.config
      stats: root.stats
      strings: root.strings
      lockConfig: root.config
      active: root.loadBackground
    }
    Zone {
      name: "left"
      geometry: root.zoneGeometry("left")
      config: root.config
      stats: root.stats
      strings: root.strings
      lockConfig: root.config
      active: root.loadBackground
    }
    Zone {
      name: "right"
      geometry: root.zoneGeometry("right")
      config: root.config
      stats: root.stats
      strings: root.strings
      lockConfig: root.config
      active: root.loadBackground
    }
    Zone {
      name: "belly"
      geometry: root.zoneGeometry("belly")
      config: root.config
      stats: root.stats
      strings: root.strings
      lockConfig: root.config
      active: root.loadBackground
    }
    Zone {
      name: "bottom-left"
      geometry: root.zoneGeometry("bottom-left")
      config: root.config
      stats: root.stats
      strings: root.strings
      lockConfig: root.config
      active: root.loadBackground
    }
    Zone {
      name: "bottom-center"
      geometry: root.zoneGeometry("bottom-center")
      config: root.config
      stats: root.stats
      strings: root.strings
      lockConfig: root.config
      active: root.loadBackground
    }
    Zone {
      name: "bottom-right"
      geometry: root.zoneGeometry("bottom-right")
      config: root.config
      stats: root.stats
      strings: root.strings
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
      anchors.verticalCenterOffset: root.veilEnabled ? Math.round(parent.height * Number(root.pwSpec.verticalBias || 0)) : 0
      color: root.passwordBackground
      borderSpec: root.inputBorderSpec
      radius: root.passwordRadius
      clip: true

      TextInput {
        id: passwordInput
        anchors.fill: parent
        anchors.topMargin: inputField.borderTop + (root.leftAlignedInput ? Math.min(root.passwordPadding, 6) : root.passwordPadding)
        anchors.rightMargin: inputField.borderRight + (root.veilEnabled ? root.passwordPadding : 18) + (root.leftAlignedInput ? root.arrowReserve : root.fingerprintReserve)
        anchors.bottomMargin: inputField.borderBottom + (root.leftAlignedInput ? Math.min(root.passwordPadding, 6) : root.passwordPadding)
        anchors.leftMargin: inputField.borderLeft + (root.veilEnabled ? root.passwordPadding : 18) + root.fingerprintReserve
        verticalAlignment: TextInput.AlignVCenter
        horizontalAlignment: root.leftAlignedInput ? TextInput.AlignLeft : TextInput.AlignHCenter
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
        font.family: root.uiFontFamily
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
        font.family: root.uiFontFamily
        font.pixelSize: root.fieldFontSize
        font.italic: !root.authenticatingPassword && root.failureMessage.length > 0
        horizontalAlignment: root.leftAlignedInput ? Text.AlignLeft : Text.AlignHCenter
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

      Text {
        id: arrowHint
        textFormat: Text.PlainText
        anchors.right: parent.right
        anchors.rightMargin: inputField.borderRight + 14
        anchors.verticalCenter: parent.verticalCenter
        visible: root.arrowVisible
        text: "󰁔"
        color: passwordInput.text.length > 0 ? root.passwordTextColor : root.passwordPlaceholderColor
        font.family: Style.font.family
        font.pixelSize: Math.round(root.fieldFontSize * 1.05)
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter

        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          onClicked: {
            var submitted = root.passwordText;
            root.passwordTextEdited("");
            if (submitted.length > 0)
              root.submitPassword(submitted);
          }
        }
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
      font.family: root.uiFontFamily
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
