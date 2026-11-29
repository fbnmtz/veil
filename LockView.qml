import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "QylockAssets.js" as QylockAssets
import "QylockGeometry.js" as QylockGeometry

Item {
  id: root

  property string backgroundPath: ""
  property string videoPosterPath: ""
  property int backgroundVersion: 0
  property string backgroundVersionPrefix: "v"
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

  // Injected by Service.qml: user config and the shared data provider.
  property var config: null
  property var stats: null

  readonly property bool qylockModel: root.config && String(root.config.model || "").indexOf("qy-") === 0

  function zoneGeometry(name) {
    return root.qylockModel ? QylockGeometry.zoneFor(root.config.model, name) : null;
  }

  // A qy-* model uses its original artwork by default. Turning the switch off
  // is an explicit opt-out that falls back to the active theme image/video;
  // the auth surface is untouched either way.
  readonly property bool qylockBackgroundActive: {
    var bg = root.config && root.config.background ? root.config.background : null;
    var model = root.config ? String(root.config.model || "") : "";
    return !!bg && model.indexOf("qy-") === 0 && bg.qylockArt !== false;
  }

  readonly property string qylockImagePath: {
    if (!root.qylockBackgroundActive)
      return "";
    var file = QylockAssets.fileFor(String(root.config.model || ""));
    return file.length > 0 ? Qt.resolvedUrl("backgrounds/qylock/" + file).toString().replace(/^file:\/\//, "") : "";
  }

  onLoadBackgroundChanged: {
    if (stats)
      stats.active = root.loadBackground;
    if (root.loadBackground && stats)
      stats.refreshAll();
  }

  readonly property string placeholderText: Commons.I18n.t("lock.enterPassword")
  readonly property int fieldWidth: 381
  readonly property int fieldHeight: 67
  readonly property int outlineThickness: 3
  readonly property int fieldFontSize: Math.round(Style.font.heading * 1.125)
  readonly property int passwordDotFontSize: Math.round(Style.font.heading * 1.33)
  readonly property int passwordDotLetterSpacing: Math.round(Style.font.heading * 0.19)
  // Space to keep clear on each side of the field for the fingerprint icon
  // (icon width plus a gap) so the centered dots never run under it.
  readonly property real fingerprintReserve: fingerprintConfigured ? Math.round(fingerprintIcon.implicitWidth + 12) : 0
  readonly property real passwordDotScale: dotMetrics.advanceWidth > 0 ? Math.min(1, (passwordInput.width - 4) / dotMetrics.advanceWidth) : 1
  readonly property bool showPasswordCursor: inputEnabled && !authenticatingPassword && failureMessage.length === 0
  readonly property bool errorState: failureMessage.length > 0
  readonly property var inputBorderSpec: errorState ? Border.surfaceSpec("lock", "border-error", Commons.Color.lock.borderError, root.outlineThickness, "border-alpha") : Border.surfaceSpec("lock", "border-active", Commons.Color.lock.borderActive, root.outlineThickness, "border-alpha")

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
      qylockActive: root.qylockBackgroundActive
      imagePath: root.qylockImagePath.length > 0 ? root.qylockImagePath : root.backgroundPath
      posterPath: root.videoPosterPath
      imageVersion: root.qylockImagePath.length > 0 ? 0 : root.backgroundVersion
      versionPrefix: root.backgroundVersionPrefix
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

    BorderSurface {
      id: inputField
      width: root.fieldWidth
      height: root.fieldHeight
      anchors.centerIn: parent
      color: Commons.Color.lock.background
      borderSpec: root.inputBorderSpec
      radius: Style.cornerRadius
      clip: true

      TextInput {
        id: passwordInput
        anchors.fill: parent
        anchors.topMargin: inputField.borderTop
        anchors.rightMargin: inputField.borderRight + 18 + root.fingerprintReserve
        anchors.bottomMargin: inputField.borderBottom
        anchors.leftMargin: inputField.borderLeft + 18 + root.fingerprintReserve
        verticalAlignment: TextInput.AlignVCenter
        horizontalAlignment: TextInput.AlignHCenter
        activeFocusOnPress: true
        clip: true
        enabled: root.inputEnabled && !root.authenticatingPassword
        readOnly: root.authenticatingPassword
        echoMode: TextInput.Password
        passwordCharacter: "\u25CF"
        passwordMaskDelay: 0
        color: Commons.Color.lock.text
        selectionColor: Commons.Color.lock.selection
        selectedTextColor: Commons.Color.lock.text
        font.family: Style.font.family
        font.pixelSize: text.length > 0 ? Math.max(1, Math.floor(root.passwordDotFontSize * root.passwordDotScale)) : root.fieldFontSize
        font.letterSpacing: text.length > 0 ? root.passwordDotLetterSpacing * root.passwordDotScale : 0
        cursorVisible: activeFocus && root.showPasswordCursor && text.length > 0
        cursorDelegate: Rectangle {
          width: 2
          color: Commons.Color.lock.text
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
        color: root.authenticatingPassword ? Commons.Color.lock.text : (root.failureMessage.length > 0 ? Commons.Color.lock.textError : Commons.Color.lock.placeholder)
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
