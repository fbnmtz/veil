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
  readonly property bool veilEnabled: !root.config || root.config.enabled !== false
  readonly property string uiFontFamily: root.veilEnabled && root.config && root.config.fontFamily && String(root.config.fontFamily).length > 0
    ? String(root.config.fontFamily)
    : Style.font.family
  readonly property bool enabled: root.veilEnabled && root.userCfg.enabled === true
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

  readonly property int avatarSize: root.clampInt(root.userCfg.avatarSize, 88, 24, 180)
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
    if (c.length > 0)
      return c;
    switch (root.layout) {
    case "gnome": return "#3584e4";
    case "kde": return "#3daee9";
    case "cinnamon": return "#87cf3e";
    case "unity": return "#e95420";
    case "xfce": return "#4a90d9";
    case "win7": return "#99d4f5";
    case "win98": return "#000080";
    case "windows":
    case "win10":
    case "macos":
    case "deepin":
      return "#59ffffff";
    default:
      return Commons.Color.lock.borderActive;
    }
  }
  readonly property color textColor: {
    var c = String(root.userCfg.textColor || "");
    if (c.length > 0)
      return c;
    if (root.layout === "win98")
      return "#000000";
    if (root.layout === "xfce")
      return "#2e3436";
    if (root.layout === "windows" || root.layout === "win10" || root.layout === "win7" || root.layout === "macos" || root.layout === "gnome" || root.layout === "kde" || root.layout === "cinnamon" || root.layout === "unity" || root.layout === "deepin")
      return "#ffffff";
    return Commons.Color.lock.text;
  }
  readonly property color containerBackground: {
    var c = String(root.userCfg.background || "");
    if (c.length > 0)
      return c;
    switch (root.layout) {
    case "win98": return "#c0c0c0";
    case "cinnamon": return "#a61f2228";
    case "unity": return "#b82c001e";
    case "xfce": return "#f6f6f7";
    default:
      return Qt.rgba(Commons.Color.lock.background.r, Commons.Color.lock.background.g, Commons.Color.lock.background.b, Math.max(0.25, Commons.Color.lock.background.a * 0.72));
    }
  }
  readonly property color avatarFallbackBackground: {
    var c = String(root.userCfg.background || "");
    if (c.length > 0)
      return c;
    switch (root.layout) {
    case "win98": return "#000080";
    case "win7": return "#883a6ea5";
    case "gnome": return "#44464b";
    case "kde": return "#31363b";
    case "xfce": return "#dfe4ea";
    case "windows":
    case "win10": return "#55ffffff";
    case "macos":
    case "deepin": return "#55ffffff";
    default:
      return Qt.rgba(Commons.Color.lock.background.r, Commons.Color.lock.background.g, Commons.Color.lock.background.b, 0.82);
    }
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
  readonly property bool isWin98: root.layout === "win98"
  readonly property bool isBoxedLayout: ["card", "compact", "win98", "cinnamon", "unity", "xfce"].indexOf(root.layout) >= 0
  readonly property bool isCompact: ["compact", "win98", "cinnamon", "unity", "xfce"].indexOf(root.layout) >= 0
  readonly property bool showSubtitle: root.layout === "card" && root.showName && root.username.length > 0 && root.displayName !== root.username
  readonly property bool useTextOutline: ["windows", "win7"].indexOf(root.layout) >= 0
  readonly property int nameFontWeight: {
    if (root.layout === "win10") return Font.Light;
    if (root.layout === "windows" || root.layout === "macos" || root.layout === "win98") return Font.DemiBold;
    if (root.layout === "above" || root.layout === "card" || root.layout === "compact") return Font.Bold;
    return Font.Normal;
  }
  readonly property int containerPadding: root.isBoxedLayout ? Style.space(root.isWin98 ? 10 : 14) : 0
  readonly property int win98BarHeight: root.isWin98 ? Style.space(26) : 0

  visible: root.enabled && (root.showAvatar || (root.showName && root.displayName.length > 0))
  implicitWidth: frame.implicitWidth
  implicitHeight: frame.implicitHeight

  Rectangle {
    id: frame
    implicitWidth: Math.max(root.isWin98 ? 240 : 0, contentRow.implicitWidth + root.containerPadding * 2)
    implicitHeight: contentRow.implicitHeight + root.containerPadding * 2 + root.win98BarHeight
    color: root.isBoxedLayout ? root.containerBackground : "transparent"
    radius: {
      if (root.layout === "compact") return Math.round(implicitHeight / 2);
      if (root.layout === "win98") return 0;
      if (root.layout === "kde" || root.layout === "xfce" || root.layout === "unity" || root.layout === "cinnamon") return 6;
      return Style.cornerRadius;
    }
    border.width: root.isBoxedLayout ? root.borderWidth : 0
    border.color: root.isBoxedLayout ? root.borderColor : "transparent"

    // Classic Windows 98 titlebar & 4-color banner strip inside win98 dialog
    Rectangle {
      id: win98TitleBar
      visible: root.isWin98
      anchors.top: parent.top
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.margins: 3
      height: Style.space(22)
      color: "#000080"

      Text {
        anchors.left: parent.left
        anchors.leftMargin: Style.space(6)
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: "Enter Password"
        color: "#ffffff"
        font.family: root.uiFontFamily
        font.pixelSize: Math.max(10, Style.font.caption)
        font.bold: true
      }

      Rectangle {
        anchors.right: parent.right
        anchors.rightMargin: 3
        anchors.verticalCenter: parent.verticalCenter
        width: parent.height - 6
        height: parent.height - 6
        color: "#c0c0c0"
        border.width: 1
        border.color: "#404040"

        Text {
          anchors.centerIn: parent
          textFormat: Text.PlainText
          text: "×"
          color: "#000000"
          font.pixelSize: Math.max(10, Style.font.caption)
          font.bold: true
        }
      }
    }

    Item {
      id: contentRow
      anchors.horizontalCenter: parent.horizontalCenter
      anchors.top: parent.top
      anchors.topMargin: root.containerPadding + root.win98BarHeight
      implicitWidth: root.isCompact ? compactRow.implicitWidth : stackedCol.implicitWidth
      implicitHeight: root.isCompact ? compactRow.implicitHeight : stackedCol.implicitHeight

      Column {
        id: stackedCol
        visible: !root.isCompact
        spacing: Style.space(8)

        Item {
          id: stackedAvatarSlot
          visible: root.showAvatar
          width: root.avatarSize
          height: root.avatarSize
          anchors.horizontalCenter: parent.horizontalCenter
        }

        Column {
          visible: root.showName && root.displayName.length > 0
          anchors.horizontalCenter: parent.horizontalCenter
          spacing: 2

          Text {
            id: stackedName
            anchors.horizontalCenter: parent.horizontalCenter
            textFormat: Text.PlainText
            text: root.displayName
            color: root.textColor
            font.family: root.uiFontFamily
            font.pixelSize: Math.round(Style.font.heading * root.fontScale)
            font.weight: root.nameFontWeight
            style: root.useTextOutline ? Text.Outline : Text.Normal
            styleColor: Qt.rgba(0, 0, 0, 0.45)
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            maximumLineCount: 1
          }

          Text {
            visible: root.showSubtitle
            anchors.horizontalCenter: parent.horizontalCenter
            textFormat: Text.PlainText
            text: "@" + root.username
            color: Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, 0.72)
            font.family: root.uiFontFamily
            font.pixelSize: Math.round(Style.font.bodySmall * root.fontScale)
            style: root.useTextOutline ? Text.Outline : Text.Normal
            styleColor: Qt.rgba(0, 0, 0, 0.4)
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            maximumLineCount: 1
          }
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

        Column {
          visible: root.showName && root.displayName.length > 0
          anchors.verticalCenter: parent.verticalCenter
          spacing: 1

          Text {
            id: compactName
            textFormat: Text.PlainText
            text: root.displayName
            color: root.textColor
            font.family: root.uiFontFamily
            font.pixelSize: Math.round(Style.font.heading * root.fontScale)
            font.weight: root.nameFontWeight
            elide: Text.ElideRight
            maximumLineCount: 1
          }

          Text {
            visible: root.showSubtitle
            textFormat: Text.PlainText
            text: "@" + root.username
            color: Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, 0.68)
            font.family: root.uiFontFamily
            font.pixelSize: Math.round(Style.font.bodySmall * root.fontScale)
            elide: Text.ElideRight
            maximumLineCount: 1
          }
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
