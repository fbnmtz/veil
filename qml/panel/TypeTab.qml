import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

Column {
  id: root

  property var panelRoot: null
  property var strings: null
  readonly property bool inputFocused: pathField.activeFocus

  spacing: Style.space(6)

  Rectangle {
    width: parent.width
    visible: root.panelRoot ? root.panelRoot.vendorEnabled : false
    radius: Style.cornerRadius
    color: Style.selectedFillFor(Commons.Color.accent, Commons.Color.accent)
    border.width: Math.max(1, Style.space(1))
    border.color: Style.selectedBorderFor(Commons.Color.accent, Commons.Color.accent)
    implicitHeight: vendorBannerCol.implicitHeight + Style.space(12)

    Column {
      id: vendorBannerCol
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      anchors.margins: Style.space(8)
      spacing: Style.space(6)

      PlainText {
        width: parent.width
        wrapMode: Text.WordWrap
        color: Commons.Color.popups.text
        text: {
          if (!root.panelRoot || !root.strings)
            return "";
          var vendorObj = root.panelRoot.activeVendorObj();
          var styleObj = root.panelRoot.activeVendorStyleObj();
          var vName = vendorObj ? vendorObj.name : root.panelRoot.vendorId;
          var sName = styleObj ? styleObj.label : root.panelRoot.vendorStyle;
          return root.strings.t("vendors.activeBanner").arg(vName + " · " + sName);
        }
      }

      Button {
        text: root.strings ? root.strings.t("vendors.disableOverride") : ""
        fontFamily: Style.font.family
        fontSize: Style.font.bodySmall
        foreground: Commons.Color.popups.text
        bordered: true
        onClicked: if (root.panelRoot) root.panelRoot.setValue("vendor.enabled", false)
      }
    }
  }

  Column {
    width: parent.width
    spacing: Style.space(8)

    PanelSectionHeader {
      width: parent.width
      text: root.strings ? root.strings.t("section.background") : ""
    }

    Column {
      width: parent.width
      spacing: Style.space(8)

      ButtonGroup {
        width: parent.width
        options: [
          {
            value: "theme",
            label: root.strings ? root.strings.t("background.theme") : "",
            icon: "󰋩"
          },
          {
            value: "video",
            label: root.strings ? root.strings.t("background.video") : "",
            icon: "󰎁"
          }
        ]
        value: root.panelRoot ? root.panelRoot.backgroundSource : "theme"
        onChanged: function (next) {
          if (root.panelRoot)
            root.panelRoot.setValue("background.source", next);
        }
      }

      Column {
        width: parent.width
        visible: root.panelRoot ? root.panelRoot.backgroundSource === "theme" : false
        spacing: Style.space(8)

        PanelSectionHeader {
          width: parent.width
          text: root.strings ? root.strings.t("background.image") : ""
        }

        Dropdown {
          width: parent.width
          showLabel: false
          label: root.strings ? root.strings.t("background.image") : ""
          value: root.panelRoot ? root.panelRoot.backgroundImagePath : ""
          options: root.panelRoot ? root.panelRoot.themeImageOptions : []
          fontFamily: Style.font.family
          onChanged: function (next) {
            if (root.panelRoot)
              root.panelRoot.setValue("background.imagePath", next);
          }
        }

        Image {
          width: parent.width
          height: Style.space(120)
          fillMode: Image.PreserveAspectCrop
          source: {
            if (!root.panelRoot)
              return "";
            if (root.panelRoot.backgroundImagePath.length > 0)
              return Commons.Util.fileUrl(root.panelRoot.backgroundImagePath);
            return Commons.Util.fileUrl(root.panelRoot.stateHome + "/omarchy/current/background");
          }
          visible: source !== ""
        }

        Column {
          width: parent.width
          spacing: Style.spacing.xs

          PlainText {
            width: parent.width
            text: root.strings ? root.strings.t("motion.blur") + " · " + Commons.I18n.formatNumber(Math.round(blurSlider.liveValue * 100)) + "%" : ""
          }

          PanelSlider {
            id: blurSlider
            width: parent.width
            bar: root.panelRoot ? root.panelRoot.bar : null
            value: root.panelRoot ? root.panelRoot.blur : 0
            minimum: 0
            maximum: 1
            step: 0.05
            onReleased: function (next) {
              if (root.panelRoot)
                root.panelRoot.setValue("background.blur", Math.round(next * 100) / 100);
            }
          }
        }
      }

      Column {
        width: parent.width
        visible: root.panelRoot ? root.panelRoot.backgroundSource === "video" : false
        spacing: Style.space(8)

        PanelSectionHeader {
          width: parent.width
          text: root.strings ? root.strings.t("video.kind") : ""
        }

        ButtonGroup {
          width: parent.width
          options: [
            {
              value: "intro",
              label: root.strings ? root.strings.t("video.intro") : "",
              icon: "󰐊"
            },
            {
              value: "loop",
              label: root.strings ? root.strings.t("video.loop") : "",
              icon: "󰑖"
            },
            {
              value: "file",
              label: root.strings ? root.strings.t("video.file") : "",
              icon: "󰈔"
            }
          ]
          value: root.panelRoot ? root.panelRoot.videoKind : "intro"
          onChanged: function (next) {
            if (root.panelRoot)
              root.panelRoot.setValue("background.videoKind", next);
          }
        }

        Dropdown {
          width: parent.width
          visible: root.panelRoot ? (root.panelRoot.videoKind === "intro" && root.panelRoot.introVideoOptions.length > 0) : false
          showLabel: false
          label: root.strings ? root.strings.t("video.file") : ""
          value: root.panelRoot ? String(root.panelRoot.videoIndex) : "0"
          options: root.panelRoot ? root.panelRoot.introVideoOptions : []
          fontFamily: Style.font.family
          onChanged: function (next) {
            if (root.panelRoot)
              root.panelRoot.setValue("background.videoIndex", Number(next));
          }
        }

        PlainText {
          width: parent.width
          visible: root.panelRoot ? (root.panelRoot.backgroundSource === "video" && root.panelRoot.selectedVideoName.length > 0) : false
          text: root.strings && root.panelRoot ? root.strings.t("video.selected") + ": " + root.panelRoot.selectedVideoName : ""
          elide: Text.ElideMiddle
        }

        NumberField {
          id: indexField
          visible: root.panelRoot ? root.panelRoot.videoKind !== "file" : false
          width: parent.width
          fieldWidth: parent.width
          label: root.strings ? root.strings.t("video.index") : ""
          value: root.panelRoot ? root.panelRoot.videoIndex : 0
          from: 0
          to: 99
          stepSize: 1
          onModified: function (next) {
            if (root.panelRoot && next !== root.panelRoot.videoIndex)
              root.panelRoot.setValue("background.videoIndex", next);
          }
        }

        PlainText {
          visible: root.panelRoot ? root.panelRoot.videoKind !== "file" : false
          width: parent.width
          wrapMode: Text.WordWrap
          text: root.strings ? root.strings.t("video.indexHint") : ""
        }

        Column {
          width: parent.width
          visible: root.panelRoot ? root.panelRoot.videoKind === "file" : false
          spacing: Style.space(4)

          PlainText {
            width: parent.width
            text: root.strings ? root.strings.t("video.path") : ""
          }

          TextField {
            id: pathField
            width: parent.width
            text: root.panelRoot ? root.panelRoot.videoPath : ""
            placeholderText: root.strings ? root.strings.t("video.pathPlaceholder") : ""
            onEditingFinished: {
              if (root.panelRoot && text !== root.panelRoot.videoPath)
                root.panelRoot.setValue("background.videoPath", text);
            }
          }

          PlainText {
            width: parent.width
            wrapMode: Text.WordWrap
            text: root.strings ? root.strings.t("video.pathHint") : ""
          }
        }
      }
    }
  }
}
