import QtQuick
import QtQuick.Effects
import qs.Commons
import qs.Commons as Commons

// Optional user avatar and display name block shown above the password field.
Item {
  id: root

  property var config: null
  property string username: ""
  property string fullName: ""
  property string autoAvatarPath: ""

  readonly property var userCfg: root.config && root.config.user ? root.config.user : ({})
  readonly property bool enabled: root.userCfg.enabled === true
  readonly property bool showAvatar: root.userCfg.showAvatar !== false
  readonly property bool showName: root.userCfg.showName !== false
  readonly property string nameMode: String(root.userCfg.nameMode || "auto")
  readonly property string customName: String(root.userCfg.customName || "").split(/\r\n|\r|\n/)[0].trim()
  readonly property string layout: String(root.userCfg.layout || "above")
  readonly property string avatarShape: String(root.userCfg.avatarShape || "circle")

  function clampInt(value, fallback, lo, hi) {
    var n = Number(value);
    if (!isFinite(n))
      return fallback;
    return Math.max(lo, Math.min(hi, Math.round(n)));
  }

  readonly property int avatarSize: root.clampInt(root.userCfg.avatarSize, 88, 40, 180)
  readonly property int borderWidth: root.clampInt(root.userCfg.borderWidth, 2, 0, 8)
  readonly property real fontScale: {
    var v = Number(root.userCfg.fontScale);
    return isFinite(v) ? Math.max(0.6, Math.min(2.0, v)) : 1.0;
  }

  readonly property real avatarRadius: {
    switch (root.avatarShape) {
    case "square":
      return 0;
    case "rounded":
      return Math.max(Style.cornerRadius, Math.round(root.avatarSize * 0.22));
    default:
      return root.avatarSize / 2;
    }
  }

  readonly property color borderColor: {
    var c = String(root.userCfg.borderColor || "");
    return c.length > 0 ? c : Commons.Color.lock.borderActive;
  }
  readonly property color textColor: {
    var c = String(root.userCfg.textColor || "");
    return c.length > 0 ? c : Commons.Color.lock.text;
  }
  readonly property color containerBackground: {
    var c = String(root.userCfg.background || "");
    if (c.length > 0)
      return c;
    return Qt.rgba(Commons.Color.lock.background.r, Commons.Color.lock.background.g, Commons.Color.lock.background.b, Math.max(0.25, Commons.Color.lock.background.a * 0.72));
  }
  readonly property color avatarFallbackBackground: {
    var c = String(root.userCfg.background || "");
    if (c.length > 0)
      return c;
    return Qt.rgba(Commons.Color.lock.background.r, Commons.Color.lock.background.g, Commons.Color.lock.background.b, 0.82);
  }

  readonly property string displayName: {
    if (root.nameMode === "custom" && root.customName.length > 0)
      return root.customName;
    if (root.nameMode === "username")
      return root.username;
    return root.fullName.length > 0 ? root.fullName : root.username;
  }

  readonly property string avatarInitial: {
    var s = root.displayName.trim();
    return s.length > 0 ? s.charAt(0).toUpperCase() : "󰀄";
  }

  readonly property string resolvedAvatarPath: {
    var raw = String(root.userCfg.avatarPath || "");
    var first = raw.split(/\r\n|\r|\n/)[0].trim();
    if (first.length > 0 && first.charAt(0) === "/")
      return first;
    return String(root.autoAvatarPath || "").trim();
  }
  readonly property string resolvedAvatarUrl: root.resolvedAvatarPath.length > 0 ? Commons.Util.fileUrl(root.resolvedAvatarPath) : ""
  readonly property bool hasAvatarImage: root.resolvedAvatarUrl.length > 0 && avatarImage.status === Image.Ready
  readonly property bool isBoxedLayout: root.layout === "card" || root.layout === "compact"
  readonly property bool isCompact: root.layout === "compact"
  readonly property int containerPadding: root.isBoxedLayout ? Style.space(14) : 0

  visible: root.enabled && (root.showAvatar || (root.showName && root.displayName.length > 0))
  implicitWidth: frame.implicitWidth
  implicitHeight: frame.implicitHeight

  Rectangle {
    id: frame
    implicitWidth: contentRow.implicitWidth + root.containerPadding * 2
    implicitHeight: contentRow.implicitHeight + root.containerPadding * 2
    color: root.isBoxedLayout ? root.containerBackground : "transparent"
    radius: root.isCompact ? Math.round(implicitHeight / 2) : Style.cornerRadius
    border.width: root.isBoxedLayout ? root.borderWidth : 0
    border.color: root.isBoxedLayout ? root.borderColor : "transparent"

    Item {
      id: contentRow
      anchors.centerIn: parent
      implicitWidth: root.isCompact ? compactRow.implicitWidth : stackedCol.implicitWidth
      implicitHeight: root.isCompact ? compactRow.implicitHeight : stackedCol.implicitHeight

      Column {
        id: stackedCol
        visible: !root.isCompact
        spacing: Style.space(10)

        Item {
          id: stackedAvatarSlot
          visible: root.showAvatar
          width: root.avatarSize
          height: root.avatarSize
          anchors.horizontalCenter: parent.horizontalCenter
        }

        Text {
          id: stackedName
          visible: root.showName && root.displayName.length > 0
          anchors.horizontalCenter: parent.horizontalCenter
          textFormat: Text.PlainText
          text: root.displayName
          color: root.textColor
          font.family: Style.font.family
          font.pixelSize: Math.round(Style.font.heading * root.fontScale)
          font.bold: true
          horizontalAlignment: Text.AlignHCenter
          elide: Text.ElideRight
          maximumLineCount: 1
        }
      }

      Row {
        id: compactRow
        visible: root.isCompact
        spacing: Style.space(12)

        Item {
          id: compactAvatarSlot
          visible: root.showAvatar
          width: root.avatarSize
          height: root.avatarSize
          anchors.verticalCenter: parent.verticalCenter
        }

        Text {
          id: compactName
          visible: root.showName && root.displayName.length > 0
          anchors.verticalCenter: parent.verticalCenter
          textFormat: Text.PlainText
          text: root.displayName
          color: root.textColor
          font.family: Style.font.family
          font.pixelSize: Math.round(Style.font.heading * root.fontScale)
          font.bold: true
          elide: Text.ElideRight
          maximumLineCount: 1
        }
      }

      Item {
        id: avatarBox
        parent: root.isCompact ? compactAvatarSlot : stackedAvatarSlot
        anchors.fill: parent
        visible: root.showAvatar

        Image {
          id: avatarImage
          anchors.fill: parent
          source: root.resolvedAvatarUrl
          fillMode: Image.PreserveAspectCrop
          asynchronous: true
          smooth: true
          visible: false
        }

        Item {
          id: avatarMask
          anchors.fill: parent
          layer.enabled: true
          visible: false
          Rectangle {
            anchors.fill: parent
            radius: root.avatarRadius
            color: "#ffffff"
          }
        }

        MultiEffect {
          anchors.fill: parent
          source: avatarImage
          maskEnabled: true
          maskSource: avatarMask
          maskThresholdMin: 0.5
          maskSpreadAtMin: 1.0
          visible: root.hasAvatarImage
        }

        Rectangle {
          anchors.fill: parent
          radius: root.avatarRadius
          color: root.avatarFallbackBackground
          visible: !root.hasAvatarImage

          Text {
            anchors.centerIn: parent
            textFormat: Text.PlainText
            text: root.avatarInitial
            color: root.textColor
            font.family: Style.font.family
            font.pixelSize: Math.round(root.avatarSize * 0.42)
            font.bold: true
          }
        }

        Rectangle {
          anchors.fill: parent
          radius: root.avatarRadius
          color: "transparent"
          border.width: root.isBoxedLayout ? Math.min(root.borderWidth, 2) : root.borderWidth
          border.color: root.borderColor
        }
      }
    }
  }
}
